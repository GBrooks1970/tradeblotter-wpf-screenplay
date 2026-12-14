using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text.Json;
using TradeBlotter.Benchmarks;

try
{
    var command = BenchmarkCommandLine.Parse(args);
    var (names, engines, sut, options, allowUnavailable, output) =
        (command.Drivers, command.Engines, command.Sut, command.Options, command.AllowUnavailable, command.Output);
    Directory.CreateDirectory(output);
    var metadata = new
    {
        SchemaVersion = 1, StartedUtc = DateTimeOffset.UtcNow, Revision = command.Revision,
        OS = RuntimeInformation.OSDescription, Runtime = RuntimeInformation.FrameworkDescription,
        Architecture = RuntimeInformation.ProcessArchitecture.ToString(), Environment.ProcessorCount,
        Environment.UserInteractive, ImageVersion = Environment.GetEnvironmentVariable("ImageVersion"),
        CiRun = Environment.GetEnvironmentVariable("GITHUB_RUN_ID"), Drivers = names, Options = options,
        SutSha256 = Convert.ToHexString(SHA256.HashData(File.ReadAllBytes(sut))),
        Arguments = "", Ticker = "Normal SUT timer remains enabled", AllowUnavailable = allowUnavailable
    };
    File.WriteAllText(Path.Combine(output, "metadata.json"), JsonSerializer.Serialize(metadata, new JsonSerializerOptions { WriteIndented = true }));
    var samples = new List<Sample>();
    foreach (var engine in engines)
    {
        samples.AddRange(BenchmarkRunner.Run(engine, sut, options));
        // Persist after each engine so a later failure cannot erase earlier evidence.
        File.WriteAllText(Path.Combine(output, "samples.csv"), Reports.CsvText(samples));
        File.WriteAllText(Path.Combine(output, "report.md"), Reports.Markdown(samples));
    }
    Console.WriteLine(Reports.Markdown(samples));
    Console.WriteLine($"Evidence: {output}");
    return BenchmarkRunner.ExitCode(samples, allowUnavailable);
}
catch (Exception error)
{
    Console.Error.WriteLine(error.Message);
    return 1;
}
