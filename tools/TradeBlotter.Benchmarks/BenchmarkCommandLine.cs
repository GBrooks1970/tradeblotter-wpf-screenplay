namespace TradeBlotter.Benchmarks;

/// <summary>A validated benchmark command line. Nothing has been created or launched yet.</summary>
public sealed record BenchmarkCommand(
    string[] Drivers, Engine[] Engines, string Sut, BenchmarkOptions Options, bool AllowUnavailable, string Output, string Revision);

/// <summary>
/// Argument and path checks for the benchmark CLI (TB-CAND-02), separated from Program.cs so that
/// each guard can be unit-tested. Every guard throws before any evidence is written.
/// </summary>
public static class BenchmarkCommandLine
{
    private static readonly string[] Known =
        ["--drivers", "--sut", "--output", "--repetitions", "--lookups", "--warmups", "--revision", "--allow-unavailable"];

    public static BenchmarkCommand Parse(IEnumerable<string> args)
    {
        var values = new Dictionary<string, string>(StringComparer.Ordinal);
        foreach (var arg in args)
        {
            var parts = arg.Split('=', 2);
            if (parts.Length != 2 || !Known.Contains(parts[0]) || !values.TryAdd(parts[0], parts[1]))
                throw new ArgumentException($"Unknown, duplicate or malformed argument: {arg}");
        }
        string Get(string key, string fallback) => values.GetValueOrDefault(key, fallback);
        var names = Get("--drivers", "flaui,winappdriver,ranorex").Split(',');
        if (names.Distinct().Count() != names.Length) throw new ArgumentException("Duplicate drivers are not allowed.");
        var engines = names.Select(EngineCatalog.Resolve).ToArray();
        var sut = Path.GetFullPath(Get("--sut", "src/TradeBlotter.Sut/bin/Release/net9.0-windows/TradeBlotter.Sut.exe"));
        if (!File.Exists(sut)) throw new FileNotFoundException("Build the SUT before benchmarking.", sut);
        var options = new BenchmarkOptions(int.Parse(Get("--repetitions", "3")), int.Parse(Get("--lookups", "20")), int.Parse(Get("--warmups", "1")));
        options.Validate();
        var allowUnavailable = bool.Parse(Get("--allow-unavailable", "false"));
        var output = Path.GetFullPath(Get("--output", $"TestResults/benchmarks/{Guid.NewGuid():N}"));
        if (Directory.Exists(output)) throw new IOException("Output directory already exists; refusing to overwrite benchmark evidence.");
        return new BenchmarkCommand(names, engines, sut, options, allowUnavailable, output, Get("--revision", "UNKNOWN"));
    }
}
