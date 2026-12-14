# Project Review: TradeBlotter WPF (PROJECT_001)

[<- Back to Index](../00_CODE_REVIEW_Antigravity_Gemini_4_v1_20261213T2057Z.md) | [Next: Cross-Project Analysis ->](../04_CROSS_PROJECT_ANALYSIS.md)

**Reviewer:** AI assistant (Antigravity Gemini 4)
**Date:** 2026-12-13T20:57Z
**Repository:** `tradeblotter-wpf-screenplay` (single-repository review; 10 `.csproj` projects, 1 optional Node/Appium proxy package)

---

## Core Review Summary

- **Architecture and design patterns:** The repository cleanly separates the WPF SUT (`TradeBlotter.Sut`), vendor-neutral driver contracts (`TradeBlotter.Framework.Abstractions`), two native UIA drivers (`FlaUiDriverAdapter` and `WinAppDriverAdapter`), a custom C# Screenplay layer (`TradeBlotter.Screenplay`), executable Reqnroll/NUnit specifications (`TradeBlotter.Specs`), and a benchmark harness (`TradeBlotter.Benchmarks`). The one structural packaging gap is that [TradeBlotter.Framework.csproj](src/TradeBlotter.Framework/TradeBlotter.Framework.csproj) (line 8) bundles `FlaUI.UIA3` inside the same assembly as `TradeBlotter.Framework.Abstractions`, causing transitive FlaUI coupling in `TradeBlotter.Screenplay` and `TradeBlotter.Framework.WinAppDriver`.
- **Code quality and maintainability:** C# code across all ten projects uses `.NET 9`, nullable reference types, concise records, explicit guard clauses, and compiles with zero warnings in Release configuration. Key defects are concentrated in edge-case process teardown (`Process.GetProcessById` called before `driver.Dispose()` in [DesktopSession.cs](tests/TradeBlotter.Specs/Support/DesktopSession.cs) line 38; TOCTOU exit race in [NativeSession.cs](src/TradeBlotter.Framework/FlaUI/NativeSession.cs) lines 65-67; potential handle leak in [WinAppDriverAdapter.cs](src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs) lines 76-89), adapter configuration asymmetry (`WinAppDriverAdapter` omits `DriverOptions`), and missing `.sln` / central package management tooling.
- **Test coverage and approach:** The full CI gate covers 86 tests across five suites (29 framework, 34 Screenplay, 10 desktop BDD, 1 native smoke, 12 benchmark) plus 10 unchanged BDD scenarios on WinAppDriver. Locally, all 63 non-UI unit tests in the contract gate passed (29 framework + 34 Screenplay); UI suites and benchmark tests were skipped per review policy. Notable coverage gaps remain: zero unit tests for `PlaceOrder`, `BlotterOrders`, `ValidationMessage`, or `WinAppDriverAdapter` XPath/selection translation; missing boundary tests for negative/empty quantity and zero/negative limit prices; no Gherkin tags; and no negative-control tests for PowerShell verdict scripts (`TB-CAND-01`) or benchmark CLI guards (`TB-CAND-02`).
- **Runtime lifecycle, isolation, waits, and stability:** Serial desktop execution (`[assembly: LevelOfParallelism(1)]` in [DesktopSession.cs](tests/TradeBlotter.Specs/Support/DesktopSession.cs) line 10) with fresh SUT processes per scenario provides strong state isolation and prevents shared-desktop focus interference. Condition-driven polling (`FlaUiDriverAdapter.WaitFor`, `WinAppDriverAdapter.WaitFor`, `Eventually<T>`, and NUnit `.After(5000, 100)`) eliminates fixed sleeps in the Screenplay/BDD layers, while `--blame-hang-timeout 90s` guards against UIA/COM hangs in CI. Remaining stability hazards are the early-exit teardown bug, inconsistent polling idioms across steps, and missing orphan SUT process verification in [run-bdd.ps1](scripts/run-bdd.ps1).
- **Data setup, protocol, and authentication assumptions:** The SUT seeds four deterministic in-memory orders (`ORD-2026-0901`..`0904`) on each startup with zero external services, credentials, or persistence, making desktop state completely reproducible. Actor role separation (`TommyTrader` vs `AdamAuditor`) is explicitly documented as a test-side API safeguard rather than SUT authentication. `WinAppDriverAdapter` properly enforces credential-free `http://127.0.0.1` loopback URLs, and [setup-winappdriver-ci.ps1](scripts/setup-winappdriver-ci.ps1) validates SHA-256 and Authenticode signatures on disposable GitHub-hosted runners only.
- **Documentation quality and backlog alignment:** Documentation depth is well above average -- [src/TradeBlotter.Sut/README.md](src/TradeBlotter.Sut/README.md), [ADR 0001](docs/adr/0001-driver-isolation-and-benchmark-evidence.md), and the TB-01..TB-08A guides explain technical trade-offs candidly. However, drift has crept in since parking: [README.md](README.md) (line 16) cites Backlog v12 instead of v13; [winappdriver-parity.md](docs/winappdriver-parity.md) (line 84) still asserts zero `npm audit` vulnerabilities despite 18 active advisories; [price-ticker-bdd.md](docs/price-ticker-bdd.md) (line 56) and [winappdriver-parity.md](docs/winappdriver-parity.md) (line 92) report stale gate counts (61 and 74 vs 86); and two historical walkthroughs contain 36+ broken `D:/` local file links.
- **Strengths and weaknesses (including deferred TB-08B):** Major strengths are verified zero-cost Windows CI on both FlaUI and WinAppDriver (`main` run `49120024386` green on 2026-12-13), zero secrets committed, and rigorous anti-fabrication discipline for deferred commercial Ranorex work (`TB-08B`). Primary weaknesses are unpatched critical/high vulnerabilities in npm and transitive NuGet dependencies, absence of a `LICENSE` file on a public repo, and the unresolved `.NET Framework`/`.NET 9` interop boundary awaiting TB-08B unparking.

---

## Detailed Component Breakdown

### 1. System Under Test (`src/TradeBlotter.Sut/`)

- **Strengths:** Clean, minimal WPF fixture with explicit `AutomationProperties.AutomationId` bindings on all key controls and `DataGridRow` (`OrderId`, [MainWindow.xaml](src/TradeBlotter.Sut/MainWindow.xaml) lines 78-81). Zero external NuGet dependencies ([TradeBlotter.Sut.csproj](src/TradeBlotter.Sut/TradeBlotter.Sut.csproj)). Stops `_tickerTimer` cleanly in `OnClosed` ([MainWindow.xaml.cs](src/TradeBlotter.Sut/MainWindow.xaml.cs) lines 121-125).
- **Weaknesses:**
  - [OrderEntryDialog.xaml.cs](src/TradeBlotter.Sut/OrderEntryDialog.xaml.cs) (lines 43-51) validates LIMIT price parseability without checking `price <= 0`, and falls back to host machine culture after `InvariantCulture`.
  - [OrderEntryDialog.xaml.cs](src/TradeBlotter.Sut/OrderEntryDialog.xaml.cs) (lines 54, 60) hard-codes `price = 1.0842m` for MARKET orders across all pairs and `Side = "BUY"`.
  - [MainWindow.xaml](src/TradeBlotter.Sut/MainWindow.xaml) (lines 60-68) omits `IsReadOnly="True"` on `GridBlotterOrders`, allowing manual cell editing that bypasses dialog validation; `TxtTotalOrders` (line 97) omits an explicit `AutomationProperties.AutomationId` attribute (relying on `x:Name`).

### 2. Driver Abstraction and Adapters (`src/TradeBlotter.Framework/`, `src/TradeBlotter.Framework.WinAppDriver/`)

- **Strengths:**
  - Vendor-neutral contract ([IWindowsAutomationDriver.cs](src/TradeBlotter.Framework/Abstractions/IWindowsAutomationDriver.cs)) exposes no FlaUI, Appium, or Ranorex types; verified by reflection in [DriverTests.cs](tests/TradeBlotter.Framework.Tests/DriverTests.cs) (lines 207-225).
  - [FlaUiDriverAdapter.cs](src/TradeBlotter.Framework/FlaUI/FlaUiDriverAdapter.cs) enforces session-scoped stale-element guards (lines 107-116), bounded polling, idempotent disposal, and clean internal seam (`IDesktopSession`) for fast in-memory testing.
  - [NativeSession.cs](src/TradeBlotter.Framework/FlaUI/NativeSession.cs) (lines 40-57) scopes AutomationId/Name window lookups to SUT top-level windows and descendants, preventing desktop-wide UIA hangs.
  - [WinAppDriverAdapter.cs](src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs) cleanly handles four subtle Appium/WinAppDriver quirks (`RuntimeId`-anchored relative XPath, escaped XPath Name queries, keyboard-driven WPF ComboBox selection with XML `Selection` read-back, and strict loopback endpoint validation).
- **Weaknesses:**
  - `TradeBlotter.Framework.csproj` packages `FlaUI.UIA3` alongside the abstractions (Risk 3).
  - `NativeSession.Dispose()` has a PID exit race (lines 65-67) and omits `IsSupported` checks in `SelectItem()`/`Type()` (lines 95, 106).
  - `WinAppDriverAdapter` omits `DriverOptions`, misses `ArgumentNullException.ThrowIfNull(locator)` in `SwitchToWindow` (line 166), risks leaking a `Process` handle on exception in `FindApplication` (lines 76-89), writes UTF-16 XML diagnostics unconditionally when `TRADEBLOTTER_DIAGNOSTICS_DIRECTORY` is set (line 201), and lacks unit tests for XPath/selection translation (Risk 6).

### 3. Screenplay Core (`src/TradeBlotter.Screenplay/`)

- **Strengths:** Compact, zero-boilerplate C# Screenplay implementation (`Actor`, `IAbility`, `ITask`, `IQuestion<out T>`), immutable ability registration with defensive array copy ([Actor.cs](src/TradeBlotter.Screenplay/Actor.cs) lines 22-29), dual-layer read-only protection for `AdamAuditor`, and clean `Eventually<T>` polling decorator ([Eventually.cs](src/TradeBlotter.Screenplay/Questions/Eventually.cs)) with culture-invariant `TickerPrice` regex validation ([TickerPrice.cs](src/TradeBlotter.Screenplay/Questions/TickerPrice.cs)).
- **Weaknesses:**
  - [BlotterOrders.cs](src/TradeBlotter.Screenplay/Questions/BlotterOrders.cs) (lines 27-30) implements `ValidationMessage(string Expected)` by searching `By.Name(Expected)`, turning mismatches into opaque 5-second timeouts.
  - Composite tasks (`PlaceOrder`, `CancelOrder`, `DismissInvalidOrder`) bypass atomic `DesktopTasks` and `actor.AttemptsTo(...)` and scatter raw UIA locator strings inline.
  - `PlaceOrder`, `BlotterOrders`, `ValidationMessage`, `ReturnToBlotter`, `InspectValidationError`, and `DismissInvalidOrder` have zero unit tests in `TradeBlotter.Screenplay.Tests`.

### 4. Executable Specifications (`tests/TradeBlotter.Specs/`)

- **Strengths:** Ten genuinely readable scenarios covering LIMIT/MARKET order submission, validation rejection, four-state cancellation transitions (with idempotency checks and full-blotter preservation), and repeating ticker cycles across two currency pairs. Zero vendor driver imports in step files.
- **Weaknesses:**
  - [DesktopSession.cs](tests/TradeBlotter.Specs/Support/DesktopSession.cs) (line 38) calls `Process.GetProcessById` prior to `driver.Dispose()`.
  - No Gherkin tags in any `.feature` file; `OrderPlacement.feature` (line 14) leaks `limit price "unused"`; limited boundary-value examples.
  - `[Then]` steps in [OrderPlacementSteps.cs](tests/TradeBlotter.Specs/Steps/OrderPlacementSteps.cs) (lines 31, 59) invoke mutating `TommyTrader` window switches; `OrderCancellationSteps` and `PriceTickerSteps` mix NUnit `.After()` polling with `Eventually<T>` and redundantly capture initial blotter snapshots.

### 5. Benchmark Harness, Probe, and Automation Scripts (`tools/`, `probes/`, `scripts/`)

- **Strengths:** [BenchmarkRunner.cs](tools/TradeBlotter.Benchmarks/BenchmarkRunner.cs) and [Reports.cs](tools/TradeBlotter.Benchmarks/Reports.cs) strictly exclude warmup, mock, unavailable, and errored samples from medians, prevent output overwrites, hash the SUT executable, and properly escape CSV/Markdown diagnostics. [setup-winappdriver-ci.ps1](scripts/setup-winappdriver-ci.ps1) validates runner provenance, SHA-256, and Authenticode signatures.
- **Weaknesses:**
  - [verify-ci.ps1](scripts/verify-ci.ps1) lacks negative-control tests (`TB-CAND-01`), omits a `samples.csv` native FlaUI row check on line 66, and relies on substring `--filter` matching.
  - [run-bdd.ps1](scripts/run-bdd.ps1) omits a post-run orphan `TradeBlotter.Sut` process check.
  - [Program.cs](tools/TradeBlotter.Benchmarks/Program.cs) has untested CLI guards (`TB-CAND-02`) and omits `CultureInfo.InvariantCulture` on `int.Parse`.
  - [tools/winappdriver/package-lock.json](tools/winappdriver/package-lock.json) contains 18 active npm vulnerabilities (2 critical, 9 high, 7 moderate).
  - [probes/TradeBlotter.Probe/Program.cs](probes/TradeBlotter.Probe/Program.cs) remains a non-portable Phase 0 artefact (appropriately flagged as historical in `README.md`).

### 6. Deferred, Blocked, and Candidate Coverage Assessment

| Item | Backlog State | Repo Reality | Assessment |
|---|---|---|---|
| `TB-01`..`TB-08A` | COMPLETE | All delivered and verified (hosted CI `49120024386` green on `b9bfbd7`) | Accurate, subject to Risk 1 (new CVEs) and Risk 3 (transitive FlaUI packaging). |
| `TB-08B` (Native Ranorex adapter + 3-driver comparison) | Open / BLOCKED (parked 2026-09-21) | `ranorex` returns `UNAVAILABLE` in [EngineCatalog.cs](tools/TradeBlotter.Benchmarks/EngineCatalog.cs) (line 13); zero fabricated metrics | Accurately reflected; `.NET Framework` vs `.NET 9` interop remains an open design risk. |
| `TB-CAND-01` (Verdict script negative controls) | Candidate (not authorised) | Neither [verify-ci.ps1](scripts/verify-ci.ps1) nor [run-bdd.ps1](scripts/run-bdd.ps1) has automated tests | Valid gap; also extend to check FlaUI `samples.csv` rows in `verify-ci.ps1`. |
| `TB-CAND-02` (Benchmark empty-sample & CLI guards) | Candidate (not authorised) | [BenchmarkTests.cs](tests/TradeBlotter.Benchmarks.Tests/BenchmarkTests.cs) omits empty-sample exit code and CLI argument/directory tests | Valid gap; straightforward to close with NUnit tests once authorised. |

---

[<- Previous: Risks and Issues](../02_RISKS_AND_ISSUES.md) | [Back to Index](../00_CODE_REVIEW_Antigravity_Gemini_4_v1_20261213T2057Z.md) | [Next: Cross-Project Analysis ->](../04_CROSS_PROJECT_ANALYSIS.md)
