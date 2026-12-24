using System.Net.Http;
using TradeBlotter.Framework.FlaUI;
using TradeBlotter.Framework.WinCore;

namespace TradeBlotter.Benchmarks;

public static class EngineCatalog
{
    public static Engine Resolve(string name) => name switch
    {
        "flaui" => new(name, ExecutionMode.Native, () => new FlaUiDriverAdapter()),
        "wincore" => WinCore(name),
        "ranorex" => new(name, ExecutionMode.Native, null, "Native Ranorex adapter, SDK and licensed execution are deferred to TB-08B. No mock substitution."),
        "ranorex-mock" => new(name, ExecutionMode.Mock, () => new MockBenchmarkDriver()),
        _ => throw new ArgumentException($"Unknown driver '{name}'. Use flaui, wincore, ranorex or ranorex-mock.")
    };
    private static Engine WinCore(string name)
    {
        using var client = new HttpClient { Timeout = TimeSpan.FromSeconds(2) };
        try
        {
            using var response = client.GetAsync("http://127.0.0.1:4723/status").GetAwaiter().GetResult();
            response.EnsureSuccessStatusCode();
            return new(name, ExecutionMode.Native, () => new WinCoreDriverAdapter());
        }
        catch (Exception error) when (error is HttpRequestException or TaskCanceledException)
        {
            return new(name, ExecutionMode.Native, null, "Appium status endpoint for WinCore unavailable. Use run-bdd.ps1 -Driver wincore -Benchmark on a prepared desktop.");
        }
    }
}
