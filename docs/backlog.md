<!--
  AUDIENCE: Engineers, AI agents, and project leads maintaining work-in-progress tracking.
  PURPOSE:  Single source of truth for outstanding parity gaps, risks, migration plans,
            and sprint planning for TradeBlotter.WPF.
  LOCATION: tradeblotter-wpf-screenplay/docs/backlog.md
  TEMPLATE: templates/backlog.template.md
-->

# TradeBlotter.WPF — Backlog

**Version:** 20 — Implementation Kanban board added on 2026-12-25 under the owner-approved portfolio [P-13 stage 4 plan](https://github.com/GBrooks1970/test-automation-portfolio/blob/main/docs/implementation-plans/2026-12-23_p-13-stage-4-boards.md): headings and status lines only, plus a score for the accepted limit-price defect so that it has a card. No item changed meaning. Version 19: `TB-07B` merged on `main` on 2026-12-24 ([PR #25](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/pull/25), `852f5c1`, `Windows desktop CI` run `51661343412` green): the second driver lane runs on Appium WinCore and the audit has no exceptions. `TB-08B` and the project stay parked pending licensed Ranorex. Version 18: `TB-07B` is in progress ([PR #25](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/pull/25), owner-approved [plan](implementation-plans/2026-12-24_tb-07b-wincore-migration.md)): the second driver lane moves to Appium WinCore and both audit exceptions are removed. `TB-08B` stays parked. Version 17: `TB-MAINT-01` merged on `main` on 2026-12-21 ([PR #23](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/pull/23), `a528f4c`, `Windows desktop CI` run `50840724682` green); `TB-07B` stays open (`READY TO START`, 14-day bundled `appium-windows-driver@6.3.1` policy exceptions expire `2026-12-29`); `TB-08B` and the project stay parked pending licensed Ranorex. Version 16: `TB-MAINT-01` delivered on 2026-12-16 under the owner-approved [maintenance plan](implementation-plans/2026-12-15_tb-maint-01-licence-security-teardown-and-gates.md) (`XPS-01 v1` Tranche 1, with owner addendum A1 opening `TB-07B`). Version 15: TB-CAND-01 and TB-CAND-02 merged on 2026-12-14 (#20, `ebf50d0`). Version 14: both delivered on 2026-12-13 as a scoped exception under the owner-approved [negative-controls plan](implementation-plans/2026-12-13_tb-cand-01-02-negative-controls.md). Version 13: the two candidates added from the portfolio verdict-script survey (P-15). Version 12: session closure recorded.
**Last Updated:** 2026-12-25
**Based on:** [`project-specs/potential-project-outlines/tradeblotter-wpf-screenplay.md`](https://github.com/GBrooks1970/test-automation-portfolio/blob/main/project-specs/potential-project-outlines/tradeblotter-wpf-screenplay.md) and [`portfolio-docs/PORTFOLIO_TRADEBLOTTER_PROBE_2026-09-18.md`](https://github.com/GBrooks1970/test-automation-portfolio/blob/main/portfolio-docs/PORTFOLIO_TRADEBLOTTER_PROBE_2026-09-18.md)

This backlog tracks the architecture, test automation harness, Screenplay pattern implementation, multi-driver abstraction, and CI delivery for the TradeBlotter.WPF desktop automation project.

**Update (2026-09-28):** Session closure records the user's 2026-09-21 decision to
park this project until a licensed Ranorex SDK is installed. TB-01 through TB-08A
remain complete; TB-08B remains open and BLOCKED. No SDK installation, licence
activation or native Ranorex verification was performed during this documentation
wrap-up. Resume only when the SDK and licensed execution environment are available.

**Priority Scoring System:**
- **Score = Security Impact (0–10) + Breakage Probability (0–10) + Maintenance Burden (0–10)**
- **HIGH (20–30):** Critical — immediate action required
- **MEDIUM (10–19):** Important — schedule within current sprint cycle
- **LOW (0–9):** Desirable — schedule when capacity allows

**Kanban board:** The board is generated from this file. After an edit, run
`npx portfolio-kanban-generator@1.2.1 --project tradeblotter-wpf-screenplay --dialect risk-block`
from the repository root and commit the board. An open or parked item needs the heading
`#### Risk <ref>: <title> — Score: N` to get a card. Other headings can be skipped without a
warning, so check the ticket count.

---

## Outstanding Risks

Risks are ordered by priority score (highest first). Each risk includes a priority score breakdown.

**Status vocabulary:** `READY TO START`, `IN PROGRESS` and `BLOCKED` are stages of open work; `COMPLETE` is a delivery; `RECORDED` is the accepted-risk terminal state.

### HIGH Priority (Score: 20–30)

No open HIGH-priority risks.

### MEDIUM Priority (Score: 10–19)

#### Risk #8: Ranorex Studio Core API Adapter & Tri-Framework Benchmark Harness — Score: 12

**Priority Score:** Security Impact (3) + Breakage Probability (5) + Maintenance Burden (4) = **12 points**  
**Impact:** Commercial enterprise driver adapter and empirical benchmarking suite.  
**Effort:** 6–8 hrs  
**Status:** BLOCKED (TB-08B); TB-08A delivered
**Affected Stacks:** Driver Abstraction & Benchmarking  

**Problem:**
Commercial test automation capabilities must be demonstrated alongside open source, and an empirical performance comparison is required.

**Impact Analysis:**
- **Security (3/10):** Commercial license handling and API wrappers.
- **Breakage (5/10):** Ranorex Core API dependencies and mock mode fallbacks.
- **Maintenance (4/10):** Decoupled architecture isolates commercial dependencies.

**Refactor Strategy:**
User-approved split on 2026-09-21:

1. **TB-08A: Benchmark harness and explicit mock plumbing.** Measure available native adapters using fresh-process startup, repeated element lookup and SUT working-set snapshots. Publish CSV/Markdown with provenance. Explicit mock and unavailable rows carry no performance numbers; never silently substitute a mock for a native request.
2. **TB-08B: Native Ranorex adapter and three-driver comparison.** Supply the commercial SDK/licensed runner, verify runtime integration with the .NET 9 contract, implement the native adapter, pass unchanged BDD scenarios and publish genuine three-driver observations. BLOCKED: SDK/licensed execution is unavailable; mock operation cannot satisfy native acceptance.

The original 6–8 hour estimate predates this split and has not been re-estimated.

**Success Criteria:**
- [x] TB-08A: Runner produces native, explicit mock and unavailable CSV/Markdown reports; tests verify cleanup, error handling and exclusion of simulated metrics.
- [ ] TB-08B: Native Ranorex adapter executes unchanged BDD and the runner produces genuine three-driver CSV/Markdown measurements.

See [harness scope and commands](benchmark-harness.md). Risk #8 remains open until both stages are complete.

**Stage A resolution:** Implementation `9acd5b2` merged through PR #12 as `0f09e20`.
Post-merge hosted run 35581840286 passed 86 default tests and 10 unchanged
WinAppDriver BDD scenarios. Its benchmark report records three measured native
samples per adapter, explicit mock rows without metrics and native Ranorex
UNAVAILABLE. The [immutable report and raw evidence](benchmarks/2026-09-21_tb08a-main-35581840286/report.md)
establish Stage A acceptance only.

---

### Resolved Risks

#### Risk #7: Microsoft WinAppDriver Adapter & Appium Protocol Parity — Score: 14

**Priority Score:** Security Impact (3) + Breakage Probability (6) + Maintenance Burden (5) = **14 points**
**Impact:** Secondary driver implementation demonstrating W3C WebDriver / Appium protocol compliance.
**Effort:** 6–8 hrs
**Status:** COMPLETE
**Affected Stacks:** Driver Abstraction (`TradeBlotter.Framework.WinAppDriver`)

**Problem:**
To prove true driver interchangeability, a second driver implementing `IWindowsAutomationDriver` must execute the exact same BDD feature suite without test modifications.

**Impact Analysis:**
- **Security (3/10):** Local HTTP REST server communication (`127.0.0.1:4723`).
- **Breakage (6/10):** Protocol differences between Appium W3C and native UIA3.
- **Maintenance (5/10):** Reusable driver interface minimizes maintenance across drivers.

**Refactor Strategy:**
1. Implement `WinAppDriverAdapter` implementing `IWindowsAutomationDriver` using `Appium.WebDriver`.
2. Configure automated WinAppDriver process lifecycle management.
3. Execute feature suite using `--driver=winappdriver`.

**Success Criteria:**
- [x] `WinAppDriverAdapter` passes full BDD test suite with 0 scenario changes.

**Resolution (TB-07):** The Appium-backed adapter and owned server lifecycle pass all ten unchanged BDD scenarios on hosted Windows. Commit `154486b` passed both CI runs 35575448743 and 35575453754; the latter records 10/10 native parity plus 74/74 default tests. See [protocol parity and evidence](winappdriver-parity.md).

---

#### Risk #6: Real-time Asynchronous Pricing Ticker Feed Verification — Score: 16

**Priority Score:** Security Impact (4) + Breakage Probability (6) + Maintenance Burden (6) = **16 points**
**Impact:** Verification of asynchronous background updates without UI thread blocking.
**Effort:** 4–5 hrs
**Status:** COMPLETE
**Affected Stacks:** Screenplay & Specs

**Problem:**
Financial blotters feature real-time live pricing feeds. Automation must verify that asynchronous ticks update UI components without causing COM proxy deadlocks or race conditions.

**Impact Analysis:**
- **Security (4/10):** Stale price display risks mispriced order execution.
- **Breakage (6/10):** Background DispatcherTimer updates can cause intermittent test failures if assertions don't poll reactive state.
- **Maintenance (6/10):** Screenplay `Eventually` waiting pattern handles async updates cleanly.

**Refactor Strategy:**
1. Author `PriceTicker.feature` verifying live ticker feed changes.
2. Implement `TickerPrice` Question with polling tolerance.
3. Assert that ticker values fluctuate deterministically.

**Success Criteria:**
- [x] Gherkin scenarios verify dynamic ticker updates without arbitrary `Thread.Sleep`.
- [x] Verified green locally and in CI.

**Resolution (TB-06):** Two real-WPF examples observe repeating EUR/USD and GBP/USD price cycles through `TickerPrice` and bounded `Eventually<T>` polling. They preserve blotter data and verify continued selection. All 61 tests passed locally and in push/PR hosted runs 35480734919 and 35480747091; see [ticker verification](price-ticker-bdd.md).

---

#### Risk #5: Order Cancellation & State Transition Verification — Score: 18

**Priority Score:** Security Impact (5) + Breakage Probability (7) + Maintenance Burden (6) = **18 points**
**Impact:** Verification of trading blotter state lifecycle and order modification rules.
**Effort:** 4–6 hrs
**Status:** COMPLETE
**Affected Stacks:** Test Specifications (`TradeBlotter.Specs`)

**Problem:**
Orders in `PENDING` state must be cancellable by traders, transitioning to `CANCELLED`, while `FILLED` orders must reject cancellation.

**Impact Analysis:**
- **Security (5/10):** Unauthorized order cancellations risk trade desk reconciliation discrepancies.
- **Breakage (7/10):** State machine logic regressions in WPF code-behind.
- **Maintenance (6/10):** Clean Gherkin scenarios for state transitions.

**Refactor Strategy:**
1. Author `OrderCancellation.feature` covering pending cancellation and filled order rejection.
2. Implement `CancelOrder` task and `SelectedOrder` interaction.
3. Assert grid cell status updates in real time.

**Success Criteria:**
- [x] `OrderCancellation.feature` authored with pending and invalid cancellation scenarios.
- [x] Step definitions implemented and green in NUnit.

**Resolution (TB-05):** Four real-WPF BDD examples verify PENDING/PARTIAL cancellation and FILLED/CANCELLED no-op behaviour, including repeated attempts and preservation of every other displayed value. `SelectedOrder` verifies native row selection before `CancelOrder` invokes the toolbar. All 45 tests pass locally; see [cancellation evidence and reproduction](order-cancellation-bdd.md).

---

#### Risk #4: Zero-Cost Unattended Desktop (originally titled Headless) GitHub Actions Windows CI Pipeline — Score: 22

**Priority Score:** Security Impact (5) + Breakage Probability (9) + Maintenance Burden (8) = **22 points**
**Impact:** Continuous integration proving automated verification runs on standard cloud runners without paid licenses.
**Effort:** 4–6 hrs
**Status:** COMPLETE
**Affected Stacks:** CI/CD Infrastructure (`.github/workflows/ci.yml`)

**Problem:**
Desktop automation frequently fails in cloud CI environments due to missing interactive desktop sessions, display resolution constraints, or dependency on commercial licenses.

**Impact Analysis:**
- **Security (5/10):** CI workflows must use principle of least privilege (`contents: read`).
- **Breakage (9/10):** Desktop automation must run reliably in CI without headless UI rendering crashes or timeout deadlocks.
- **Maintenance (8/10):** Standardized GitHub Actions workflow ensures zero ongoing license costs.

**Refactor Strategy:**
1. Author `.github/workflows/ci.yml` targeting `windows-latest`.
2. Configure workflow steps: .NET 9 SDK setup, dependency restore, SUT build, and test execution.
3. Configure screen resolution / virtual desktop settings if needed for FlaUI interaction.
4. Publish test results as NUnit / TRX test artifacts.

**Success Criteria:**
- [x] `.github/workflows/ci.yml` authored and committed.
- [x] Workflow executes `dotnet test` with FlaUI.UIA3 driver successfully on `windows-latest`.
- [x] Minimum 3 consecutive green CI runs recorded.

**Resolution (TB-04):** The Windows-hosted workflow restores/builds all seven projects and verifies 36 tests (16 framework, 15 Screenplay, 4 real-WPF BDD, 1 native smoke), retaining TRX and desktop diagnostics. Consecutive successful hosted executions are recorded in [Windows CI acceptance evidence](windows-ci.md#acceptance-evidence). The standard runner supplies a desktop session; no custom virtual display, paid driver licence or self-hosted runner is used.

---

#### Risk #3: Order Entry & Blotter Verification BDD Feature Suite — Score: 23

**Priority Score:** Security Impact (6) + Breakage Probability (9) + Maintenance Burden (8) = **23 points**
**Impact:** Living documentation and executable specification proving end-to-end trading workflows.
**Effort:** 8–10 hrs
**Status:** COMPLETE
**Affected Stacks:** Test Specifications (`TradeBlotter.Specs`)

**Problem:**
Lack of executable BDD feature specifications leaves business rules for order placement (LIMIT/MARKET orders, quantities, pricing validation) and blotter state transitions unverified.

**Impact Analysis:**
- **Security (6/10):** Financial trading requires verifiable audit trails; automation must assert exact order states and limits.
- **Breakage (9/10):** High risk of regression when WPF UI layout or two-way bindings change without BDD regression gates.
- **Maintenance (8/10):** Reqnroll Gherkin provides stakeholder-readable specifications that serve as executable documentation.

**Refactor Strategy:**
1. Scaffold `TradeBlotter.Specs` referencing Reqnroll, NUnit, and project dependencies.
2. Author `OrderPlacement.feature` defining LIMIT and MARKET order submission scenarios.
3. Author step definitions connecting Gherkin steps to `TommyTrader` Screenplay tasks and questions.
4. Execute test suite locally against `TradeBlotter.Sut` and assert 100% scenario pass rate.

**Success Criteria:**
- [x] `OrderPlacement.feature` authored with minimum 3 complete scenarios (LIMIT order, MARKET order, validation error).
- [x] Reqnroll step definitions execute cleanly without raw UI driver calls.
- [x] All scenarios pass under NUnit test runner.

**Resolution (TB-03):** Four Reqnroll/NUnit scenarios pass against the real WPF SUT: LIMIT, MARKET, invalid quantity and invalid price. Screenplay tasks/questions handle interactions and typed blotter verification; hooks own one process per scenario. See [BDD evidence and reproduction](order-placement-bdd.md).

---


#### Risk #2: Screenplay Pattern Architecture Core & Trading Actors — Score: 24

**Priority Score:** Security Impact (6) + Breakage Probability (9) + Maintenance Burden (9) = **24 points**
**Impact:** Core domain task abstraction providing narrative readability and maintainable UI interactions.
**Effort:** 6–8 hrs
**Status:** COMPLETE
**Affected Stacks:** Screenplay Domain Layer (`TradeBlotter.Screenplay`)

**Problem:**
Traditional Page Object Models in desktop automation suffer from monolithic classes and fragile locator coupling. Screenplay pattern solves this by separating Actors, Abilities, Tasks, and Questions, but requires a clean C# implementation.

**Impact Analysis:**
- **Security (6/10):** Actor role permissions (e.g. `TommyTrader` vs `AdamAuditor`) must be strictly segregated in automation abilities.
- **Breakage (9/10):** Fragile UI synchronization without Screenplay interaction waiting strategies causes intermittent flakiness.
- **Maintenance (9/10):** Tasks and Questions provide reusable, composable business building blocks that reduce code duplication by >60%.

**Refactor Strategy:**
1. Implement Screenplay core: `Actor`, `IAbility`, `ITask`, `IQuestion<T>`.
2. Implement `BrowseTheDesktop` ability wrapping `IWindowsAutomationDriver`.
3. Define Screenplay actors: `TommyTrader` (trading actions) and `AdamAuditor` (read-only audit/inspection).
4. Implement foundational tasks: `LaunchApplication`, `PlaceOrder`, `CancelOrder`.
5. Implement foundational questions: `BlotterOrdersCount`, `OrderStatusOf`, `TickerPrice`.

**Success Criteria:**
- [x] Screenplay core interfaces and classes authored under `TradeBlotter.Screenplay`.
- [x] `BrowseTheDesktop` ability enables actors to execute driver operations fluently.
- [x] `TommyTrader` and `AdamAuditor` actors instantiated and verified with appropriate abilities.

**Resolution (TB-02):** Core contracts, desktop ability, TommyTrader and AdamAuditor are implemented and covered by 14 in-memory tests. Auditor mutation is blocked at both actor dispatch and ability boundaries. The refactor roadmap's order tasks/questions remain allocated to TB-03, TB-05 and TB-06; this item closes the three core success criteria only. See [Screenplay documentation](screenplay-core.md).

---


#### Risk #1: Driver Abstraction Layer & Core Driver Interfaces — Score: 26

**Priority Score:** Security Impact (7) + Breakage Probability (10) + Maintenance Burden (9) = **26 points**
**Impact:** Essential architectural interface decoupling test logic from specific automation vendor libraries.
**Effort:** 6–8 hrs
**Status:** COMPLETE
**Affected Stacks:** Core Automation Framework (`TradeBlotter.Framework`)

**Problem:**
Without a robust driver abstraction layer, test step definitions directly couple to FlaUI, Ranorex, or WinAppDriver API calls. This creates tight vendor lock-in, prevents interchangeable CI execution, and invalidates the core portfolio goal of empirical multi-driver benchmarking.

**Impact Analysis:**
- **Security (7/10):** Uncontrolled binary execution and process handling without centralized driver lifecycle management.
- **Breakage (10/10):** Direct framework coupling makes replacing or substituting automation drivers require rewriting entire step definitions.
- **Maintenance (9/10):** Triplication of test code across multiple frameworks if driver abstraction is omitted.

**Refactor Strategy:**
1. Define `IWindowsAutomationDriver` in `TradeBlotter.Framework.Abstractions`.
2. Define element abstractions `IAutomationElement` and locator strategies `By.AutomationId`, `By.Name`, `By.XPath`.
3. Implement `FlaUiDriverAdapter` wrapping `FlaUI.Core.Application` and `UIA3Automation`.
4. Implement driver lifecycle manager handling cold boot, timeout configurations, and clean teardown.

**Success Criteria:**
- [x] `IWindowsAutomationDriver` interface authored with element finding, clicking, typing, and window switching.
- [x] `FlaUiDriverAdapter` implements `IWindowsAutomationDriver` cleanly with zero FlaUI leak in interface signatures.
- [x] Unit tests verify adapter methods against mock/in-memory elements.

**Resolution (TB-01):** `TradeBlotter.Framework` supplies vendor-neutral contracts, locators, configurable waits and a managed FlaUI.UIA3 adapter. NUnit in-memory tests cover routing and lifecycle; the explicit desktop smoke test verifies native lookup, typing, modal switching and process exit. See [driver documentation](driver-abstraction.md).

---


#### Phase 0 SUT Scaffolding & Feasibility Probe Validation ✅ Resolved 2026-09-18

**Resolution:** Scaffolded dark-mode WPF trading blotter (`TradeBlotter.Sut`) and executed 7-step feasibility probe (`TradeBlotter.Probe`) using FlaUI.UIA3 on .NET 9. Validated cold boot latency (2,576 ms), UIA3 tree discovery (5/5 controls), DataGrid row access (4/4 seed rows), modal dialog order submission (`ORD-2026-0905`), memory telemetry (162.97 MB), and clean process teardown (2,118 ms, 0 orphans). Formal verdict: **FEASIBLE — GO**.  
**See:** [`portfolio-docs/PORTFOLIO_TRADEBLOTTER_PROBE_2026-09-18.md`](https://github.com/GBrooks1970/test-automation-portfolio/blob/main/portfolio-docs/PORTFOLIO_TRADEBLOTTER_PROBE_2026-09-18.md) and commit `5ef2eb5` (`tradeblotter-wpf-screenplay` repo).

---

## Candidates

#### Risk TB-MAINT-01: MIT licence, security advisories, weekly dependency audit, teardown races and verdict gates — Score: 21

**Status:** COMPLETE (merged 2026-12-21 in [PR #23](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/pull/23) at `a528f4c`, `Windows desktop CI` run [`50840724682`](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/50840724682) green; delivered under owner-approved [plan v1](implementation-plans/2026-12-15_tb-maint-01-licence-security-teardown-and-gates.md) and owner addendum A1; `TB-07B` open until `2026-12-29` exception expiry; `TB-08B` stays parked). Evidence: [implementation log](implementation-logs/2026-12-16_tb-maint-01-licence-security-teardown-and-gates.md).

**Priority Score:** Security Impact (9) + Breakage Probability (6) + Maintenance Burden (6) = **21 points**

Bounded Tranche 1 maintenance slice delivering root MIT `LICENSE`, direct `System.Text.Json 10.0.16` NuGet remediation (0 NuGet vulnerabilities across all 10 projects), `tools/winappdriver` upgrade (`appium 3.9.1`, `appium-windows-driver 6.3.1`, 7 overrides eliminating all 28 non-bundled npm advisories) with two owner-approved 14-day policy exceptions (expiring `2026-12-29`) for upstream-deprecated bundled advisories tracked in `TB-07B`, weekly `.github/workflows/dependency-audit.yml` with Node 24-compatible SHA-pinned GitHub Actions, teardown and process-discovery race fixes (6 new unit tests taking framework unit tests `29 -> 35` and the default CI gate `94 -> 100`), residual verdict-gate hardening (`Assert-BenchmarkSamples` for `flaui`, NUnit `TestCategory` filters, `Test-TrxEvidence.ps1` 18th case, `run-benchmarks.ps1` `git status` exit-code guard, `run-bdd.ps1` orphan check), and documentation/backlog reconciliation.

#### Risk TB-07B: Migrate or retire deprecated `appium-windows-driver` proxy — Score: 15

**Status:** COMPLETE (merged 2026-12-24 in [PR #25](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/pull/25) at `852f5c1`, `Windows desktop CI` run [`51661343412`](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51661343412) green; logged 2026-12-16 under owner addendum A1 to `TB-MAINT-01 v1` and delivered under owner-approved [plan v1](implementation-plans/2026-12-24_tb-07b-wincore-migration.md)).

**Priority Score:** Security Impact (6) + Breakage Probability (5) + Maintenance Burden (4) = **15 points**

`appium-windows-driver@6.3.1` is officially deprecated upstream in favour of `appium-wincore-driver` and physically bundles vulnerable `shell-quote@1.10.0` (`GHSA-pqg4-j6r4-53mv`, critical) and `follow-redirects@1.16.1` (`GHSA-mrwp-f3q8-3g9p`, high) inside its tarball (`inBundle: true`). Migrate the optional secondary Windows protocol parity lane off deprecated `appium-windows-driver` (e.g. evaluate `appium-wincore-driver` or retire the EOL Microsoft WinAppDriver 1.2.1 proxy) before the 14-day policy exceptions expire on `2026-12-29`.

**Resolution:** The lane now runs on `appium-wincore-driver@6.2.5` with `appium@4.1.0`. All ten unchanged BDD scenarios pass, both exceptions and all seven overrides are gone, and the npm and NuGet audits pass with no findings. See [WinCore parity](wincore-parity.md) and the [implementation log](implementation-logs/2026-12-24_tb-07b-wincore-migration.md).

#### Risk A7.1: SUT Limit-Price Boundary, Accepted Fixture Defect — Score: 3

**Status:** RECORDED (settled 2026-12-14 by project owner Gary Brooks; reaffirmed 2026-12-16 under `TB-MAINT-01 v1`).

**Priority Score:** Security Impact (0) + Breakage Probability (1) + Maintenance Burden (2) = **3 points**

`src/TradeBlotter.Sut/OrderEntryDialog.xaml.cs` checks numeric parseability for `LIMIT` prices rather than rejecting zero or negative values. That permissive validation is intentionally retained as a documented pedagogical fixture defect rather than altered in the SUT (see [SUT guide](../src/TradeBlotter.Sut/README.md)).

---

Added on 2026-12-13 from P-15 batch 2: the portfolio
[verdict-script survey](https://github.com/GBrooks1970/test-automation-portfolio/blob/main/portfolio-docs/PORTFOLIO_VERDICT_SCRIPT_NEGATIVE_CONTROLS_SURVEY_2026-12-12.md),
read at `d2af5cc`, routed under the owner-approved
[batch 2 plan](https://github.com/GBrooks1970/test-automation-portfolio/blob/main/docs/implementation-plans/2026-12-12_p15-phase1-batch2-sort-remaining-rows.md).
Both were approved on 2026-12-13 as a scoped exception (plan decision D1) and delivered the same
day and merged on 2026-12-14 (#20, `ebf50d0`); neither changes the parked state of TB-08B. Evidence: [implementation log](implementation-logs/2026-12-13_tb-cand-01-02-negative-controls.md).

#### Risk TB-CAND-01: Prove the TRX count gates fail on a missing, empty or malformed result — Score: 11

**Status:** COMPLETE 2026-12-13, merged 2026-12-14 (#20, `ebf50d0`). Both scripts now call one shared check,
`scripts/TrxEvidence.psm1`, which names the suite and the cause for each bad input.
`scripts/tests/Test-TrxEvidence.ps1` (17 cases) runs first in `verify-ci.ps1`. As found, every bad
input already failed, but seven of eight TRX cases did so through incidental errors.

**Priority Score:** Security Impact (1) + Breakage Probability (6) + Maintenance Burden (4) = **11 points**

`scripts/verify-ci.ps1` (desktop "Restore, build and test") throws unless each TRX file's total,
executed and passed counts equal the hard-coded values (29/34/10/1/12), and `scripts/run-bdd.ps1`
(winappdriver "Execute unchanged BDD suite") throws unless the BDD TRX shows 10/10/10 and, with
`-Benchmark`, `samples.csv` has exactly three measured PASS rows. Neither script has a test. A
missing or malformed TRX fails only through incidental PowerShell errors, and nothing proves that.
Suggested: Pester (or script-level) cases that feed each script a missing, an empty and a malformed
TRX, and a short `samples.csv`, and expect a non-zero exit.

#### Risk TB-CAND-02: Test the benchmark runner's empty-sample and CLI guards — Score: 6

**Status:** COMPLETE 2026-12-13, merged 2026-12-14 (#20, `ebf50d0`). The CLI checks moved, unchanged, into
`BenchmarkCommandLine`; eight new tests cover the empty sample list and each guard, taking the
benchmark suite from 12 to 20 and the default gate from 86 to 94 tests. Every guard already
worked; removing two of them made the matching tests fail.

**Priority Score:** Security Impact (0) + Breakage Probability (3) + Maintenance Burden (3) = **6 points**

`tools/TradeBlotter.Benchmarks/BenchmarkRunner.cs` `ExitCode` returns 1 for an empty sample list,
but only the UNAVAILABLE and ERROR rows are tested. `tools/TradeBlotter.Benchmarks/Program.cs`
checks its arguments, a missing SUT executable and an existing output directory, but only an
invalid options object and an unknown driver are tested. Suggested: unit tests for the empty
sample list and for each untested CLI guard.

The survey's other rows here (`scripts/setup-winappdriver-ci.ps1` and the feasibility probe) were
closed by owner decision as environment setup and a probe that is not run in CI.

---

## Risk Summary

| Priority | Count | Total Effort | Status Distribution |
|---|---|---|---|
| HIGH (20–30) | 0 | 0 hrs | — |
| MEDIUM (10–19) | 1 | Remaining effort not re-estimated | TB-08A COMPLETE; TB-08B BLOCKED |
| LOW (0–9) | 0 | 0 hrs | — |
| **Total Outstanding** | **1** | **Not re-estimated** | TB-08B BLOCKED |
| Resolved | 8 | Actual TB-01–TB-07 effort not measured | 8 COMPLETE |
