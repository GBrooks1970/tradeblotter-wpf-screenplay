using System.ComponentModel;
using NUnit.Framework;
using TradeBlotter.Framework.Abstractions;
using TradeBlotter.Framework.WinAppDriver;

namespace TradeBlotter.Framework.Tests;

[TestFixture]
[NUnit.Framework.Category("Unit")]
public sealed class WinAppDriverTests
{
    [Test, Combinatorial]
    public void RejectsNonLocalEndpoints(
        [Values("https://127.0.0.1:4723", "http://example.com:4723", "http://user:secret@127.0.0.1:4723", "not-a-url")] string endpoint,
        [Values(true, false)] bool proxy)
    {
        Assert.Throws<ArgumentException>(() =>
        {
            using var driver = proxy ? new WinAppDriverAdapter(serverUrl: endpoint) : new WinAppDriverAdapter(wadUrl: endpoint);
        });
    }

    [Test]
    public void CloseAndDisposeAreIdempotentWithoutASession()
    {
        var driver = new WinAppDriverAdapter();
        driver.Close();
        driver.Close();
        driver.Dispose();
        driver.Dispose();
        Assert.That(driver.ProcessId, Is.Null);
    }

    [Test]
    public void FindBeforeLaunchFailsWithoutConnecting()
    {
        using var driver = new WinAppDriverAdapter();
        Assert.Throws<InvalidOperationException>(() => driver.Find(By.AutomationId("missing")));
    }

    [Test]
    public void MissingExecutableDoesNotCreateAProcess()
    {
        using var driver = new WinAppDriverAdapter();
        Assert.Throws<FileNotFoundException>(() => driver.Launch(Path.Combine(Path.GetTempPath(), Guid.NewGuid() + ".exe")));
        Assert.That(driver.ProcessId, Is.Null);
    }

    [Test]
    public void ExistingApplicationIsNeverAdoptedOrClosed()
    {
        using var current = System.Diagnostics.Process.GetCurrentProcess();
        var driver = new WinAppDriverAdapter();
        Assert.Throws<InvalidOperationException>(() => driver.Launch(Environment.ProcessPath!));
        driver.Dispose();
        Assert.Multiple(() =>
        {
            Assert.That(driver.ProcessId, Is.Null);
            Assert.That(current.HasExited, Is.False);
        });
    }

    [Test]
    public void DisposedAdapterRejectsLaunchBeforeTouchingTheFileSystem()
    {
        var driver = new WinAppDriverAdapter();
        driver.Dispose();
        Assert.Throws<ObjectDisposedException>(() => driver.Launch("unused.exe"));
    }

    [Test]
    public void FindApplicationSkipsAlreadyExitedCandidates()
    {
        var exited = new FakeProcessCandidate
        {
            HasExitedValue = true,
            ModuleError = () => new InvalidOperationException("Process has exited.")
        };
        var live = new FakeProcessCandidate { FileName = @"C:\app\TradeBlotter.Sut.exe" };
        var found = WinAppDriverAdapter.FindMatchingProcess<FakeProcessCandidate>(
            @"C:\app\TradeBlotter.Sut.exe",
            () => [exited, live],
            TimeSpan.FromMilliseconds(100),
            TimeSpan.FromMilliseconds(1),
            _ => { });
        Assert.Multiple(() =>
        {
            Assert.That(found, Is.SameAs(live));
            Assert.That(exited.Disposed, Is.True);
            Assert.That(live.Disposed, Is.False);
        });
        found?.Dispose();
    }

    [Test]
    public void FindApplicationRetriesTransientPartialCopyAndFailsClosedWhenExhausted()
    {
        var attempt = 0;
        var firstAttemptCandidate = new FakeProcessCandidate
        {
            HasExitedValue = false,
            ModuleError = () => new Win32Exception(WinAppDriverAdapter.ErrorPartialCopy)
        };
        var recovered = new FakeProcessCandidate { FileName = @"C:\app\TradeBlotter.Sut.exe" };
        var sleeps = 0;
        var found = WinAppDriverAdapter.FindMatchingProcess<FakeProcessCandidate>(
            @"C:\app\TradeBlotter.Sut.exe",
            () => ++attempt == 1 ? [firstAttemptCandidate] : [recovered],
            TimeSpan.FromSeconds(2),
            TimeSpan.FromMilliseconds(10),
            _ => sleeps++);
        Assert.Multiple(() =>
        {
            Assert.That(found, Is.SameAs(recovered));
            Assert.That(attempt, Is.EqualTo(2));
            Assert.That(sleeps, Is.EqualTo(1));
            Assert.That(firstAttemptCandidate.Disposed, Is.True);
            Assert.That(recovered.Disposed, Is.False);
        });
        found?.Dispose();

        var persistent = new FakeProcessCandidate
        {
            HasExitedValue = false,
            ModuleError = () => new Win32Exception(WinAppDriverAdapter.ErrorPartialCopy)
        };
        var error = Assert.Throws<Win32Exception>(() => WinAppDriverAdapter.FindMatchingProcess<FakeProcessCandidate>(
            @"C:\app\TradeBlotter.Sut.exe",
            () => [persistent],
            TimeSpan.Zero,
            TimeSpan.FromMilliseconds(1),
            _ => { }));
        Assert.Multiple(() =>
        {
            Assert.That(error!.NativeErrorCode, Is.EqualTo(WinAppDriverAdapter.ErrorPartialCopy));
            Assert.That(persistent.Disposed, Is.True);
        });
    }

    [Test]
    public void FindApplicationDisposesPreviouslyMatchedAndRemainingCandidatesOnInspectionError()
    {
        var matched = new FakeProcessCandidate { FileName = @"C:\app\TradeBlotter.Sut.exe" };
        var denied = new FakeProcessCandidate
        {
            HasExitedValue = false,
            ModuleError = () => new Win32Exception(5)
        };
        var trailing = new FakeProcessCandidate { FileName = @"C:\other\Other.exe" };
        Assert.Throws<Win32Exception>(() => WinAppDriverAdapter.FindMatchingProcess<FakeProcessCandidate>(
            @"C:\app\TradeBlotter.Sut.exe",
            () => [matched, denied, trailing],
            TimeSpan.FromSeconds(1),
            TimeSpan.FromMilliseconds(1),
            _ => { }));
        Assert.Multiple(() =>
        {
            Assert.That(matched.Disposed, Is.True);
            Assert.That(denied.Disposed, Is.True);
            Assert.That(trailing.Disposed, Is.True);
        });
    }

    [Test]
    public void FindApplicationDisposesAllCandidatesWhenOwnershipIsAmbiguous()
    {
        var first = new FakeProcessCandidate { FileName = @"C:\app\TradeBlotter.Sut.exe" };
        var second = new FakeProcessCandidate { FileName = @"C:\app\TradeBlotter.Sut.exe" };
        var trailing = new FakeProcessCandidate { FileName = @"C:\other\Other.exe" };
        var error = Assert.Throws<InvalidOperationException>(() => WinAppDriverAdapter.FindMatchingProcess<FakeProcessCandidate>(
            @"C:\app\TradeBlotter.Sut.exe",
            () => [first, second, trailing],
            TimeSpan.FromSeconds(1),
            TimeSpan.FromMilliseconds(1),
            _ => { }));
        Assert.Multiple(() =>
        {
            Assert.That(error!.Message, Does.Contain("ambiguous"));
            Assert.That(first.Disposed, Is.True);
            Assert.That(second.Disposed, Is.True);
            Assert.That(trailing.Disposed, Is.True);
        });
    }

    private sealed class FakeProcessCandidate : WinAppDriverAdapter.IProcessCandidate
    {
        public bool HasExitedValue { get; init; }
        public string? FileName { get; init; }
        public Func<Exception>? ModuleError { get; init; }
        public bool Disposed { get; private set; }
        public bool HasExited => HasExitedValue;
        public string? MainModuleFileName => ModuleError is not null ? throw ModuleError() : FileName;
        public void Dispose() => Disposed = true;
    }
}
