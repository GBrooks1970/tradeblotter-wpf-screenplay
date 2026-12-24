using System.ComponentModel;
using System.Diagnostics;
using System.Globalization;
using System.Runtime.InteropServices;
using OpenQA.Selenium;
using OpenQA.Selenium.Appium;
using OpenQA.Selenium.Appium.Windows;
using TradeBlotter.Framework.Abstractions;
using Locator = TradeBlotter.Framework.Abstractions.By;
using WebBy = OpenQA.Selenium.By;

namespace TradeBlotter.Framework.WinCore;

/// <summary>Owns a SUT process and a W3C Appium session backed by the WinCore driver.</summary>
public sealed class WinCoreDriverAdapter : IWindowsAutomationDriver
{
    private readonly Uri server;
    private WindowsDriver? session;
    private IWebElement? window;
    private Process? process;
    private bool disposed;
    public int? ProcessId => process?.Id;

    public WinCoreDriverAdapter(string serverUrl = "http://127.0.0.1:4723")
    {
        server = LocalEndpoint(serverUrl);
    }

    private static Uri LocalEndpoint(string value)
    {
        if (!Uri.TryCreate(value, UriKind.Absolute, out var uri) || uri.Scheme != "http" ||
            uri.Host != "127.0.0.1" || !string.IsNullOrEmpty(uri.UserInfo))
            throw new ArgumentException("Desktop automation endpoints must use http://127.0.0.1 with no credentials.", nameof(value));
        return uri;
    }

    public void Launch(string executablePath, string arguments = "")
    {
        ObjectDisposedException.ThrowIf(disposed, this);
        if (process is not null) throw new InvalidOperationException("Close the current application before launching another.");
        ArgumentException.ThrowIfNullOrWhiteSpace(executablePath);
        ArgumentNullException.ThrowIfNull(arguments);
        if (!File.Exists(executablePath)) throw new FileNotFoundException("Application executable not found.", executablePath);
        var fullPath = Path.GetFullPath(executablePath);
        if (FindApplication(fullPath) is { } existing)
        {
            existing.Dispose();
            throw new InvalidOperationException("Close the existing application before launching an owned session.");
        }
        try
        {
            session = new WindowsDriver(server, SessionOptions(fullPath, arguments), TimeSpan.FromSeconds(30));
            process = FindApplication(fullPath)
                ?? throw new InvalidOperationException("WinCore did not launch the requested executable.");
            session.Manage().Timeouts().ImplicitWait = TimeSpan.Zero;
            window = session.FindElement(WebBy.XPath("/*"));
            if (window.GetAttribute("ProcessId") != process.Id.ToString())
                throw new InvalidOperationException("WinCore attached to an unexpected application process.");
        }
        catch
        {
            // Desktop suites are serial; reject existing instances above and
            // recover only the uniquely launched exact-path process on failure.
            process ??= FindApplication(fullPath);
            Close();
            throw;
        }
    }

    internal static AppiumOptions SessionOptions(string executablePath, string arguments)
    {
        var options = new AppiumOptions { PlatformName = "Windows", AutomationName = "Wincore", App = executablePath };
        options.AddAdditionalAppiumOption("appArguments", arguments);
        options.AddAdditionalAppiumOption("newCommandTimeout", 60);
        return options;
    }

    internal const int ErrorPartialCopy = 299;

    internal interface IProcessCandidate : IDisposable
    {
        bool HasExited { get; }
        string? MainModuleFileName { get; }
    }

    private sealed class ProcessCandidate(Process process) : IProcessCandidate
    {
        public Process Process => process;
        public bool HasExited => process.HasExited;
        public string? MainModuleFileName => process.MainModule?.FileName;
        public void Dispose() => process.Dispose();
    }

    private static Process? FindApplication(string executable)
    {
        var match = FindMatchingProcess(
            executable,
            () => Process.GetProcessesByName(Path.GetFileNameWithoutExtension(executable))
                .Select(p => new ProcessCandidate(p)).ToArray(),
            TimeSpan.FromSeconds(2),
            TimeSpan.FromMilliseconds(50));
        return match?.Process;
    }

    internal static T? FindMatchingProcess<T>(
        string executable,
        Func<IReadOnlyList<T>> getCandidates,
        TimeSpan retryBudget,
        TimeSpan retryInterval,
        Action<TimeSpan>? sleep = null) where T : class, IProcessCandidate
    {
        var watch = Stopwatch.StartNew();
        while (true)
        {
            var candidates = getCandidates();
            T? found = null;
            var keepFound = false;
            var retryTransient = false;
            Win32Exception? transientError = null;
            try
            {
                foreach (var candidate in candidates)
                {
                    if (IsExited(candidate)) continue;
                    string? fileName;
                    try
                    {
                        fileName = candidate.MainModuleFileName;
                    }
                    catch (InvalidOperationException)
                    {
                        continue;
                    }
                    catch (Win32Exception ex)
                    {
                        if (IsExited(candidate)) continue;
                        if (ex.NativeErrorCode == ErrorPartialCopy && watch.Elapsed < retryBudget)
                        {
                            retryTransient = true;
                            transientError = ex;
                            break;
                        }
                        throw;
                    }
                    if (!string.Equals(fileName, executable, StringComparison.OrdinalIgnoreCase)) continue;
                    if (found is not null)
                        throw new InvalidOperationException("Application ownership is ambiguous; run desktop suites serially.");
                    found = candidate;
                }
                if (!retryTransient)
                {
                    keepFound = true;
                    return found;
                }
            }
            finally
            {
                foreach (var candidate in candidates)
                {
                    if (!keepFound || !ReferenceEquals(candidate, found))
                        candidate.Dispose();
                }
            }

            var remaining = retryBudget - watch.Elapsed;
            if (remaining <= TimeSpan.Zero) throw transientError!;
            var delay = remaining < retryInterval ? remaining : retryInterval;
            if (delay > TimeSpan.Zero) (sleep ?? Thread.Sleep)(delay);
        }
    }

    private static bool IsExited(IProcessCandidate candidate)
    {
        try { return candidate.HasExited; }
        catch (InvalidOperationException) { return true; }
    }

    private WindowsDriver Live
    {
        get
        {
            ObjectDisposedException.ThrowIf(disposed, this);
            return session ?? throw new InvalidOperationException("Launch an application first.");
        }
    }

    private static WebBy Translate(Locator locator) => locator.Strategy switch
    {
        LocatorStrategy.AutomationId => MobileBy.AccessibilityId(locator.Value),
        LocatorStrategy.Name => ControlView($"//*[@Name={XPathLiteral(locator.Value)}]"),
        LocatorStrategy.XPath => ControlView(locator.Value),
        _ => throw new ArgumentOutOfRangeException(nameof(locator))
    };

    // WinCore evaluates XPath over the raw UIA tree, which includes parts such as
    // DataGrid row headers. The driver contract exposes the control view, as FlaUI does.
    private static WebBy ControlView(string expression) =>
        WebBy.XPath($"({expression})[lower-case(@IsControlElement)='true']");

    private static string XPathLiteral(string value)
    {
        if (!value.Contains('\'')) return $"'{value}'";
        if (!value.Contains('"')) return $"\"{value}\"";
        return "concat(" + string.Join(",\"'\",", value.Split('\'').Select(part => $"'{part}'")) + ")";
    }

    private static T WaitFor<T>(Func<T?> lookup, string description, TimeSpan? timeout = null) where T : class
    {
        var limit = timeout ?? TimeSpan.FromSeconds(5);
        var watch = Stopwatch.StartNew();
        do
        {
            var found = lookup();
            if (found is not null) return found;
            var remaining = limit - watch.Elapsed;
            if (remaining <= TimeSpan.Zero) break;
            Task.Delay(remaining < TimeSpan.FromMilliseconds(100) ? remaining : TimeSpan.FromMilliseconds(100)).GetAwaiter().GetResult();
        } while (watch.Elapsed < limit);
        throw new TimeoutException($"Timed out after {limit} waiting for {description}.");
    }

    private IAutomationElement Wrap(IWebElement element) => new Element(this, Live, element);
    private IReadOnlyList<IWebElement> FindWithin(IWebElement root, Locator locator)
    {
        ArgumentNullException.ThrowIfNull(locator);
        // Selenium's By.Name rewrites element-scoped searches as browser CSS.
        // Native Name is an XML attribute, anchored to the same parent scope.
        if (locator.Strategy == LocatorStrategy.Name)
            locator = Locator.XPath($".//*[@Name={XPathLiteral(locator.Value)}]");
        // Anchor relative XPath to the current element's native RuntimeId in the
        // session tree, so a query can never match outside its parent.
        if (locator.Strategy == LocatorStrategy.XPath && locator.Value.StartsWith("./", StringComparison.Ordinal))
        {
            var runtimeId = root.GetAttribute("RuntimeId");
            if (string.IsNullOrEmpty(runtimeId) || runtimeId.Any(c => !char.IsAsciiDigit(c) && c != '.' && c != '-'))
                throw new InvalidOperationException("WinCore returned an invalid element RuntimeId.");
            var found = Live.FindElements(ControlView($"//*[@RuntimeId='{runtimeId}']{locator.Value[1..]}"));
            return found;
        }
        return root.FindElements(Translate(locator));
    }
    public IAutomationElement Find(Locator locator)
    {
        _ = Live;
        return Wrap(WaitFor(() => FindWithin(window!, locator).FirstOrDefault(), $"element {locator}"));
    }
    public IReadOnlyList<IAutomationElement> FindAll(Locator locator)
    {
        _ = Live;
        return FindWithin(window!, locator).Select(Wrap).ToArray();
    }
    public void Click(Locator locator) => Find(locator).Click();
    public void Type(Locator locator, string text) => Find(locator).Type(text);
    public void Select(Locator locator, string text) => Find(locator).Select(text);

    public void SwitchToWindow(Locator locator)
    {
        var driver = Live;
        ArgumentNullException.ThrowIfNull(locator);
        var identity = WindowIdentity(locator);
        var previousHandle = CurrentHandle(driver);
        try
        {
            window = WaitFor(() => OwnedWindows(driver)
                .Select(handle => WindowMatching(driver, handle, identity))
                .FirstOrDefault(found => found is not null), $"window {locator}");
        }
        catch
        {
            if (previousHandle is not null && OwnedWindows(driver).Contains(previousHandle)) driver.SwitchTo().Window(previousHandle);
            throw;
        }
    }

    // A window is identified by its own properties, not by something inside it.
    // WinCore's accessibility-id search covers descendants only, so ask the root.
    private static WebBy WindowIdentity(Locator locator) => locator.Strategy switch
    {
        LocatorStrategy.AutomationId => WebBy.XPath($"/*[@AutomationId={XPathLiteral(locator.Value)}]"),
        LocatorStrategy.Name => WebBy.XPath($"/*[@Name={XPathLiteral(locator.Value)}]"),
        LocatorStrategy.XPath => WebBy.XPath(locator.Value),
        _ => throw new ArgumentOutOfRangeException(nameof(locator))
    };

    // The window that was current may have closed itself, for example a submitted dialog.
    private static string? CurrentHandle(WindowsDriver driver)
    {
        try { return driver.CurrentWindowHandle; }
        catch (WebDriverException) { return null; }
    }

    // WinCore lists every titled window on the desktop. Switching brings a window
    // to the foreground, so never touch one that the owned SUT does not own.
    private string[] OwnedWindows(WindowsDriver driver) =>
        driver.WindowHandles.Where(handle => OwnerOf(handle) == process?.Id).ToArray();

    private static int OwnerOf(string handle)
    {
        var digits = handle.StartsWith("0x", StringComparison.OrdinalIgnoreCase) ? handle[2..] : handle;
        if (!long.TryParse(digits, NumberStyles.HexNumber, CultureInfo.InvariantCulture, out var value)) return 0;
        _ = GetWindowThreadProcessId(new IntPtr(value), out var owner);
        return (int)owner;
    }

    [DllImport("user32.dll")]
    private static extern uint GetWindowThreadProcessId(IntPtr window, out uint processId);

    private static IWebElement? WindowMatching(WindowsDriver driver, string handle, WebBy identity)
    {
        try
        {
            driver.SwitchTo().Window(handle);
            return driver.FindElements(identity).FirstOrDefault();
        }
        // The window closed between listing and inspection; the bounded wait retries.
        catch (Exception error) when (error is NoSuchWindowException or StaleElementReferenceException) { return null; }
    }

    public void Close()
    {
        var ownedSession = session;
        var ownedProcess = process;
        var diagnostics = Environment.GetEnvironmentVariable("TRADEBLOTTER_DIAGNOSTICS_DIRECTORY");
        if (ownedSession is not null && !string.IsNullOrWhiteSpace(diagnostics))
        {
            try
            {
                Directory.CreateDirectory(diagnostics);
                var prefix = Path.Combine(diagnostics, $"sut-{ownedProcess?.Id}-{Guid.NewGuid():N}");
                File.WriteAllText(prefix + ".xml", ownedSession.PageSource, System.Text.Encoding.Unicode);
                ownedSession.GetScreenshot().SaveAsFile(prefix + ".png");
            }
            catch (Exception error) { Console.Error.WriteLine($"Desktop diagnostics unavailable: {error.Message}"); }
        }
        session = null;
        process = null;
        window = null;
        try { ownedSession?.Quit(); }
        finally
        {
            try
            {
                if (ownedProcess is not null && !ownedProcess.HasExited)
                {
                    ownedProcess.CloseMainWindow();
                    if (!ownedProcess.WaitForExit(5000))
                    {
                        ownedProcess.Kill(entireProcessTree: true);
                        if (!ownedProcess.WaitForExit(5000)) throw new TimeoutException("Owned SUT did not exit.");
                    }
                }
            }
            finally { ownedProcess?.Dispose(); ownedSession?.Dispose(); }
        }
    }

    public void Dispose()
    {
        if (disposed) return;
        try { Close(); }
        finally { disposed = true; }
    }

    private sealed class Element(WinCoreDriverAdapter owner, WindowsDriver originalSession, IWebElement element) : IAutomationElement
    {
        private IWebElement LiveElement
        {
            get
            {
                if (!ReferenceEquals(owner.Live, originalSession)) throw new InvalidOperationException("Element belongs to a closed application session.");
                return element;
            }
        }
        public string AutomationId => LiveElement.GetAttribute("AutomationId") ?? "";
        public string Name => LiveElement.GetAttribute("Name") ?? "";
        public string Text => LiveElement.Text;
        public bool IsEnabled => LiveElement.Enabled;
        public bool IsSelected => LiveElement.Selected;
        private void RequireEnabled()
        {
            if (!IsEnabled) throw new InvalidOperationException("Cannot interact with a disabled element.");
        }
        public void Click() { RequireEnabled(); LiveElement.Click(); }
        public void SelectItem() { RequireEnabled(); LiveElement.Click(); }
        public void Type(string text)
        {
            ArgumentNullException.ThrowIfNull(text);
            RequireEnabled();
            LiveElement.Clear();
            LiveElement.SendKeys(text);
        }
        public void Select(string text)
        {
            ArgumentException.ThrowIfNullOrWhiteSpace(text);
            RequireEnabled();
            LiveElement.Click();
            var items = WaitFor(() =>
            {
                var found = owner.FindWithin(LiveElement, Locator.XPath("./ListItem"));
                return found.Count == 0 ? null : found;
            }, "expanded combo-box items");
            var index = items.ToList().FindIndex(item => item.GetAttribute("Name") == text);
            if (index < 0) throw new InvalidOperationException($"Combo-box option '{text}' was not found.");
            // WPF logical ListItem peers may acknowledge Click without selecting.
            // Navigate the actual option order and confirm the selection pattern.
            LiveElement.SendKeys(Keys.Home + string.Concat(Enumerable.Repeat(Keys.ArrowDown, (index + 1) % items.Count)) + Keys.Enter);
            // A combo box has no text pattern, so WinCore answers Text from its UIA
            // selection. That is the selected option, not the option we asked for.
            WaitFor(() => LiveElement.Text == text ? text : null, $"selected option {text}");
        }
        public IAutomationElement Find(Locator locator) => owner.Wrap(WaitFor(
            () => owner.FindWithin(LiveElement, locator).FirstOrDefault(), $"element {locator}"));
        public IReadOnlyList<IAutomationElement> FindAll(Locator locator) => owner.FindWithin(LiveElement, locator).Select(owner.Wrap).ToArray();
    }
}
