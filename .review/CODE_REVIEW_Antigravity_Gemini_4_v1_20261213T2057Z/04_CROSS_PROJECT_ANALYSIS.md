# Cross-Project Analysis (Single-Repository Cross-Cutting Analysis)

[<- Back to Index](00_CODE_REVIEW_Antigravity_Gemini_4_v1_20261213T2057Z.md) | [Next: Recommendations ->](05_RECOMMENDATIONS.md)

**Reviewer:** AI assistant (Antigravity Gemini 4)
**Date:** 2026-12-13T20:57Z
**Scope Note:** Per single-repository customisation rules, this file analyses cross-cutting alignment across the repository's internal subsystems: SUT, driver framework, WinAppDriver adapter, Screenplay core, BDD specs, benchmark harness, PowerShell scripts, CI workflow, and documentation.

---

## 1. Tool-Agnostic Tests

- **Genuine two-driver interchangeability proven:** All 10 Reqnroll scenarios in `tests/TradeBlotter.Specs/Features/` execute unchanged across `FlaUiDriverAdapter` (native UIA3 COM) and `WinAppDriverAdapter` (Appium W3C -> WinAppDriver 1.2.1), switched solely by `TRADEBLOTTER_DRIVER` in [DesktopSession.cs](tests/TradeBlotter.Specs/Support/DesktopSession.cs) (lines 23-28).
- **Clean source-level separation in specs and Screenplay:** Step definitions (`OrderPlacementSteps.cs`, `OrderCancellationSteps.cs`, `PriceTickerSteps.cs`) contain zero FlaUI, Appium, or Selenium imports, depending strictly on Screenplay tasks/questions.
- **Assembly-level vendor leakage undermines full decoupling:** Because [TradeBlotter.Framework.csproj](src/TradeBlotter.Framework/TradeBlotter.Framework.csproj) (line 8) bundles `FlaUI.UIA3` inside the contract project, switching drivers does not remove `FlaUI.UIA3` from the build dependency graph of `TradeBlotter.Screenplay` or `TradeBlotter.Framework.WinAppDriver`.
- **Adapter behavioural parity gaps:** `WinAppDriverAdapter` omits `DriverOptions` and `SwitchToWindow` null checks, and requires custom `RuntimeId` XPath anchoring ([WinAppDriverAdapter.cs](src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs) lines 142-149) because XPath dialects differ subtly across Windows UIA engines; adding a third driver (`TB-08B` Ranorex) will need an explicit driver conformance test suite.

---

## 2. Code-Agnostic Tests

- **Stakeholder-readable Gherkin specifications:** The three feature files ([OrderPlacement.feature](tests/TradeBlotter.Specs/Features/OrderPlacement.feature), [OrderCancellation.feature](tests/TradeBlotter.Specs/Features/OrderCancellation.feature), [PriceTicker.feature](tests/TradeBlotter.Specs/Features/PriceTicker.feature)) express trading intent cleanly in domain terms (`TommyTrader`, `AdamAuditor`, `LIMIT`, `MARKET`, `PENDING`, `PARTIAL`, `FILLED`, `CANCELLED`).
- **One minor implementation leak in Gherkin:** [OrderPlacement.feature](tests/TradeBlotter.Specs/Features/OrderPlacement.feature) (line 14) writes `with quantity "100000" and limit price "unused"` for a MARKET order to fit a single C# step method signature rather than using a dedicated MARKET step.
- **No Gherkin tagging taxonomy:** None of the three feature files declare tags (`@smoke`, `@validation`, `@ticker`, etc.), forcing execution scripts to rely on C# namespace/class filters (`FullyQualifiedName~TradeBlotter.Specs.Features`) rather than language-agnostic Gherkin tag expressions.
- **Explicit SUT contract coupling is well documented:** Automation IDs (`BtnNewOrder`, `GridBlotterOrders`, `TxtPriceTicker`, `ORD-2026-*`) act as the cross-boundary UI contract and are transparently tabulated in [src/TradeBlotter.Sut/README.md](src/TradeBlotter.Sut/README.md) (lines 190-200).

---

## 3. Single Source of Truth

- **Backlog authority is respected but has doc drift:** [docs/backlog.md](docs/backlog.md) (v13) is clearly designated as status authority, yet [README.md](README.md) (line 16) still cites v12, and historical gate totals remain unqualified in [price-ticker-bdd.md](docs/price-ticker-bdd.md) (line 56) and [winappdriver-parity.md](docs/winappdriver-parity.md) (line 92).
- **Gate definitions split across three places:** [docs/project-contract.md](docs/project-contract.md) (6 non-UI gates + 86-test CI gate), [scripts/verify-ci.ps1](scripts/verify-ci.ps1) (10 projects + 5 hard-coded suite counts), and the portfolio `registry.yml` row (only 2 legacy Phase 0 build gates) duplicate gate metadata, with `registry.yml` stale behind the contract.
- **UI locators and package versions are duplicated:** UIA identifiers (`GridBlotterOrders`, `DlgOrderEntry`, `BtnNewOrder`, `TxtPriceTicker`, `BtnCancelOrder`) are repeated across `PlaceOrder.cs`, `CancelOrder.cs`, `BlotterOrders.cs`, `TickerPrice.cs`, `DesktopSmokeTests.cs`, `BenchmarkRunner.cs`, and `MockBenchmarkDriver.cs`; NUnit/SDK versions are repeated across four `.csproj` files without `Directory.Packages.props`.
- **Single Gherkin source for both drivers:** Both FlaUI and WinAppDriver execute the exact same `.feature` files -- zero duplicated feature files exist.

---

## 4. API Contract Compliance

N/A - TradeBlotter WPF is a standalone Windows Presentation Foundation desktop application with no HTTP REST API or OpenAPI specification; its only local HTTP traffic is W3C WebDriver/Appium loopback protocol communication (`127.0.0.1:4723` -> `127.0.0.1:4724`) owned by `WinAppDriverAdapter` and `scripts/run-bdd.ps1`.

---

## 5. Screenplay Parity

- **Consistent actor model across specs:** Every BDD feature consistently uses `TommyTrader` for mutations and `AdamAuditor` for read-only verification, proving role segregation end to end.
- **Dual-boundary guard is well-engineered:** Unlike simpler Screenplay demos that only check `Actor.AttemptsTo`, [BrowseTheDesktop.cs](src/TradeBlotter.Screenplay/Abilities/BrowseTheDesktop.cs) (lines 30-57) also prevents direct `.PerformAs(auditor)` calls and mutating Questions from reaching `IWindowsAutomationDriver`, and hides mutable elements behind `IDesktopObservation`.
- **Inconsistent task composition and synchronisation:** Atomic tasks in [DesktopTasks.cs](src/TradeBlotter.Screenplay/Tasks/DesktopTasks.cs) (`ClickElement`, `EnterText`, `SelectOption`, `SwitchWindow`) are unused by [PlaceOrder.cs](src/TradeBlotter.Screenplay/Tasks/PlaceOrder.cs) and [CancelOrder.cs](src/TradeBlotter.Screenplay/Tasks/CancelOrder.cs), which manipulate `BrowseTheDesktop` and call `.PerformAs(actor)` directly; [OrderCancellationSteps.cs](tests/TradeBlotter.Specs/Steps/OrderCancellationSteps.cs) (line 41) uses NUnit `.After()` instead of Screenplay's `Eventually<T>`.
- **Question design inconsistency:** `BlotterOrders` and `TickerPrice` return pure domain values (`IReadOnlyList<BlotterOrder>`, `decimal`) for clean test assertions, whereas `ValidationMessage(string Expected)` ([BlotterOrders.cs](src/TradeBlotter.Screenplay/Questions/BlotterOrders.cs) lines 27-30) mixes expected-value matching into element discovery.

---

## 6. Batch File Design (PowerShell Automation Scripts)

- **Strong operational discipline across all four scripts:** [verify-ci.ps1](scripts/verify-ci.ps1), [run-bdd.ps1](scripts/run-bdd.ps1), [run-benchmarks.ps1](scripts/run-benchmarks.ps1), and [setup-winappdriver-ci.ps1](scripts/setup-winappdriver-ci.ps1) all enable `$ErrorActionPreference = 'Stop'` and `Set-StrictMode -Version Latest`, enforce Windows-only guards, use unique GUID run directories to prevent stale-artefact false passes, and stop only process trees they started.
- **High-assurance CI provisioning:** [setup-winappdriver-ci.ps1](scripts/setup-winappdriver-ci.ps1) (lines 4-15) refuses to mutate personal workstations (`GITHUB_ACTIONS`/`RUNNER_ENVIRONMENT` check) and validates both SHA-256 and Authenticode signatures before silent MSI installation.
- **Unverified verdict guards and asymmetric checks:** Neither `verify-ci.ps1` nor `run-bdd.ps1` has automated negative-control tests (`TB-CAND-01`). Moreover, `verify-ci.ps1` (line 66) does not verify 3 measured `PASS` rows for `flaui` in `samples.csv` (unlike `run-bdd.ps1` lines 69-72), and `run-bdd.ps1` (lines 75-92) omits the orphan `TradeBlotter.Sut` process check enforced by `verify-ci.ps1` (lines 64-65).
- **Minor CLI and build inefficiencies:** `verify-ci.ps1` (lines 28-43) restores/builds 10 separate `.csproj` files sequentially instead of using a `.sln`; `run-benchmarks.ps1` (line 21) omits an `$LASTEXITCODE` check after `git status --porcelain`.

---

## 7. Documentation Alignment

- **Strong retrospective transparency:** [ADR 0001](docs/adr/0001-driver-isolation-and-benchmark-evidence.md), [src/TradeBlotter.Sut/README.md](src/TradeBlotter.Sut/README.md), and [benchmark-harness.md](docs/benchmark-harness.md) clearly state limits of assurance claims (no cold-machine ranking, no virtualised off-screen row coverage, no SUT auth).
- **Version, count, and security claim drift:** [README.md](README.md) (line 16) cites Backlog v12 instead of v13; [price-ticker-bdd.md](docs/price-ticker-bdd.md) (line 56) states 61 CI tests and [winappdriver-parity.md](docs/winappdriver-parity.md) (line 92) states 74 tests (actual is 86); [winappdriver-parity.md](docs/winappdriver-parity.md) (line 84) still reports zero `npm audit` vulnerabilities (now 18); [order-placement-bdd.md](docs/order-placement-bdd.md) (line 23) still describes the scenario hook as FlaUI-only.
- **Broken non-portable links:** Two historical walkthroughs ([2026-09-19](docs/walkthroughs/2026-09-19_tb01-tb02-driver-and-screenplay-foundation.md) and [2026-09-20](docs/walkthroughs/2026-09-20_tb06-ticker-verification.md)) contain 36+ absolute `D:/_CLAUDE_COWORK/...` links, and [backlog.md](docs/backlog.md) (lines 13, 301) links outside the repo (`../../project-specs/...`, `../../portfolio-docs/...`).
- **Minor technical inaccuracies in backlog prose:** [backlog.md](docs/backlog.md) references `"WPF ViewModel"` (line 154; SUT uses code-behind) and `"Headless"` CI (line 170; actually unattended interactive desktop).

---

## 8. Logging Alignment

- **Diagnostic asymmetry across drivers:** [WinAppDriverAdapter.cs](src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs) (lines 194-205) captures full UI tree XML (`PageSource`) and PNG screenshots on every `Close()` when `TRADEBLOTTER_DIAGNOSTICS_DIRECTORY` is set, whereas [FlaUiDriverAdapter.cs](src/TradeBlotter.Framework/FlaUI/FlaUiDriverAdapter.cs) ignores `TRADEBLOTTER_DIAGNOSTICS_DIRECTORY` and captures no desktop failure diagnostics.
- **Encoding and noise trade-off in WinAppDriver diagnostics:** Writing XML in UTF-16 (`System.Text.Encoding.Unicode`, line 201) and capturing screenshots on *every* passing scenario (rather than on failure or opt-in verbose mode) inflates artefact size and makes XML inspection less tool-friendly than UTF-8.
- **Good structured CI and benchmark telemetry:** [verify-ci.ps1](scripts/verify-ci.ps1) (lines 14-21) writes structured `desktop.json` (OS, SessionId, UserInteractive, Screen, ImageVersion) plus 5 TRX reports, and [Program.cs](tools/TradeBlotter.Benchmarks/Program.cs) (lines 27-37) writes structured `metadata.json` with `SutSha256` and incremental CSV/Markdown outputs.
- **Ad-hoc console logging elsewhere:** `WinAppDriverAdapter` logs diagnostic errors directly to `Console.Error` (line 204), `TradeBlotter.Benchmarks` writes errors to `Console.Error` (line 52), and `TradeBlotter.Probe` uses coloured `Console.WriteLine` -- acceptable for a small repo, though a thin diagnostic sink interface would unify failure capture across both adapters.

---

## 9. Test Coverage Metrics

- **Complete suite inventory (86 default + 10 WinAppDriver parity):**
  - `TradeBlotter.Framework.Tests` (`DriverTests` + `WinAppDriverTests`): **29 unit tests** (executed locally: **29/29 PASSED**, 6.75 s).
  - `TradeBlotter.Screenplay.Tests` (`ScreenplayTests` + `TickerScreenplayTests`): **34 unit tests** (executed locally: **34/34 PASSED**, 4.76 s).
  - `TradeBlotter.Specs` (Reqnroll desktop BDD): **10 scenarios** (4 placement, 4 cancellation, 2 ticker) -- **skipped locally** (UI suite); latest hosted `main` CI run `49120024386` green on both FlaUI (10/10) and WinAppDriver (10/10).
  - `TradeBlotter.Framework.Tests` (`DesktopSmokeTests`): **1 explicit native smoke test** -- **skipped locally** (UI suite).
  - `TradeBlotter.Benchmarks.Tests` (`BenchmarkTests`): **12 unit tests** -- **skipped locally** (outside the 6 contract non-UI commands; passed in hosted CI `49120024386`).
- **Untested code surface:** Zero unit coverage exists for `TradeBlotter.Sut` (no code-behind/model unit tests; covered solely via E2E UI), `PlaceOrder` / `BlotterOrders` / `ValidationMessage` Screenplay classes, `WinAppDriverAdapter` internal XPath/selection logic, `TradeBlotter.Benchmarks` CLI argument/empty-sample guards (`TB-CAND-02`), and all PowerShell scripts (`TB-CAND-01`).
- **Code coverage tooling absent:** No `coverlet.collector` or coverage threshold reporting is configured in any test `.csproj` or CI job, so exact line/branch coverage percentages are unmeasured (inference: unit branch coverage is high in `Actor`/`Eventually`/`FlaUiDriverAdapter` and low in `WinAppDriverAdapter`/`PlaceOrder`).

---

[<- Previous: Project Review](03_PROJECT_REVIEWS/PROJECT_001_TradeBlotter_WPF.md) | [Back to Index](00_CODE_REVIEW_Antigravity_Gemini_4_v1_20261213T2057Z.md) | [Next: Recommendations ->](05_RECOMMENDATIONS.md)
