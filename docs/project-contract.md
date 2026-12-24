# Project Contract — TradeBlotter WPF

## Gates

Run from this repository root on Windows with the .NET 9 SDK:

```powershell
dotnet build src/TradeBlotter.Sut/TradeBlotter.Sut.csproj --configuration Release
dotnet build probes/TradeBlotter.Probe/TradeBlotter.Probe.csproj --configuration Release
dotnet build src/TradeBlotter.Framework/TradeBlotter.Framework.csproj --configuration Release
dotnet test tests/TradeBlotter.Framework.Tests/TradeBlotter.Framework.Tests.csproj --configuration Release --filter TestCategory=Unit
dotnet build src/TradeBlotter.Screenplay/TradeBlotter.Screenplay.csproj --configuration Release
dotnet test tests/TradeBlotter.Screenplay.Tests/TradeBlotter.Screenplay.Tests.csproj --configuration Release --filter TestCategory=Unit
```

All six non-UI commands must succeed. The framework unit tests (`DriverTests` and
`WinCoreDriverTests`, both decorated with `[Category("Unit")]` and still matched
by legacy `--filter FullyQualifiedName~DriverTests`) use in-memory desktop
elements and include a reflection check that exported signatures contain no FlaUI
types. The application and probe builds do not run desktop automation.

## Complete Windows CI gate

Run `./scripts/verify-ci.ps1` from PowerShell 7 with an available Windows desktop.
It first runs `scripts/tests/Test-TrxEvidence.ps1` (18 negative controls for
`scripts/TrxEvidence.psm1`) and `scripts/tests/Test-DependencyAudit.ps1` (16
negative controls for `scripts/DependencyAudit.psm1`). It then includes the six
non-UI gates above, builds all ten projects and executes 33 framework unit tests
(`TestCategory=Unit`), 34 Screenplay unit tests (`TestCategory=Unit`), 10 BDD
scenarios (`FullyQualifiedName~TradeBlotter.Specs.Features.`), 1 explicit native
smoke test (`TestCategory=NativeSmoke`) and 20 benchmark tests
(`TestCategory=Benchmarks`) sequentially (98 tests total). It requires exact
executed/passed counts, writes five TRX reports and rejects remaining SUT
processes. The gate then executes native FlaUI benchmark observations and
explicit mock/unavailable reporting, verifying via `Assert-BenchmarkSamples` that
`flaui` records three measured `PASS` samples. Update its expected counts when
adding tests. The workflow runs this gate on pushes and pull requests; see
[Windows CI](windows-ci.md) for permissions, timeouts and hosted evidence.

## Weekly dependency audit

Run `pwsh -NoProfile -File scripts/invoke-dependency-audit.ps1 -Stack npm` and
`pwsh -NoProfile -File scripts/invoke-dependency-audit.ps1 -Stack nuget` to
reproduce the read-only weekly [dependency-audit workflow](../.github/workflows/dependency-audit.yml)
against `.github/dependency-audit-policy.json` (`blockAtOrAbove: "high"`,
`maximumExceptionDays: 14`).

## Desktop BDD acceptance gate

Changes to placement/cancellation tasks, ticker questions, driver interactions or the SUT additionally
require a Windows desktop and this real-application suite:

```powershell
dotnet test tests/TradeBlotter.Specs/TradeBlotter.Specs.csproj --configuration Release --logger "console;verbosity=normal"
```

The project builds and copies its own SUT. Run desktop suites sequentially. See
[order-placement BDD](order-placement-bdd.md) and [order-cancellation BDD](order-cancellation-bdd.md) and [price-ticker BDD](price-ticker-bdd.md) for isolation, assertions and fixture boundaries.

## Native smoke test

The optional native integration test requires a Windows desktop and a built SUT:

```powershell
$env:TRADEBLOTTER_SUT = Join-Path (Get-Location) 'src/TradeBlotter.Sut/bin/Release/net9.0-windows/TradeBlotter.Sut.exe'
dotnet test tests/TradeBlotter.Framework.Tests/TradeBlotter.Framework.Tests.csproj --configuration Release --filter TestCategory=NativeSmoke
```

This explicitly selected test launches and closes its own application. Run it when
changing the native adapter; it is excluded from the default unit gate. Subsequent
items must exercise their own acceptance criteria and extend these gates as needed.

For documentation changes, run `git diff --check`, verify newly added relative
links, and scan live documents for unresolved template placeholders. Reusable
`*.template.md` files intentionally retain their placeholders.

The Phase 0 UI probe is historical feasibility evidence. Running desktop automation
requires a suitable Windows desktop session; hosted support is established only
by the executions recorded in [Windows CI](windows-ci.md). Do not start the SUT or run
the interactive probe as part of documentation-only validation.

## Working norms

- This folder is an independent Git repository. Stage only intended project paths;
  portfolio worklists and handovers belong to the portfolio support repository.
- Deliver changes through a branch and PR. The user controls each merge.
- Use en-GB spelling. Treat [the backlog](backlog.md) as the authority for status and
  priority; preserve completed implementation logs as immutable history.
- Keep future step definitions dependent on Screenplay tasks/questions and
  `IWindowsAutomationDriver`, without FlaUI, Ranorex or Appium types in public
  abstraction signatures.
- Use alliterative PascalCase actor names, including `TommyTrader` and `AdamAuditor`.
- Default automation is intended to use FlaUI.UIA3 without paid licences or an
  external driver daemon. Record empirical evidence before claiming CI support.
- Report actual test counts, commands and results. Never describe planned adapters,
  BDD scenarios or benchmarks as delivered functionality.

## WinCore parity gate (TB-07, TB-07B)

Driver changes also require "./scripts/run-bdd.ps1 --driver=wincore" on a prepared Windows desktop. The separate hosted parity job provisions its disposable runner and executes the same ten BDD scenarios. See [setup and evidence](wincore-parity.md). Local validation may use FlaUI when the desktop cannot be given over to a test run; hosted parity must still pass before accepting a driver change. Acceptance is recorded in the linked evidence.
