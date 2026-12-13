# Risks and Issues

[<- Back to Index](00_CODE_REVIEW_Antigravity_Gemini_4_v1_20261213T2057Z.md) | [Next: Project Review ->](03_PROJECT_REVIEWS/PROJECT_001_TradeBlotter_WPF.md)

**Reviewer:** AI assistant (Antigravity Gemini 4)
**Date:** 2026-12-13T20:57Z

Risks are numbered from highest to lowest priority (2 HIGH, 6 MEDIUM, 4 LOW). Every finding includes exact repository-relative file paths, line numbers, impact analysis, remediation strategy, and backlog alignment.

---

## Summary Table

| # | Severity | Title | Backlog Alignment |
|---|---|---|---|
| 1 | HIGH | Unpatched critical and high dependency vulnerabilities in npm and NuGet toolchains | Contradicts [backlog.md](docs/backlog.md) (0 HIGH) and [winappdriver-parity.md](docs/winappdriver-parity.md) |
| 2 | HIGH | No declared open-source licence in public repository | Missing from [backlog.md](docs/backlog.md) |
| 3 | MEDIUM | Abstraction assembly couples consumers transitively to FlaUI.UIA3 | Nuances Risk #1 (COMPLETE) in [backlog.md](docs/backlog.md) |
| 4 | MEDIUM | Teardown and process-discovery race conditions can leak drivers or abort cleanup | Not tracked in [backlog.md](docs/backlog.md) |
| 5 | MEDIUM | Unverified verdict and benchmark gates with brittle substring filters | Extends unauthorised candidates `TB-CAND-01` and `TB-CAND-02` |
| 6 | MEDIUM | Adapter asymmetry, hard-coded timeouts, and untested WinAppDriver internals | Not tracked in [backlog.md](docs/backlog.md) |
| 7 | MEDIUM | Screenplay layer gaps: untested order tasks, locator-baked question, bypassed composition | Not tracked in [backlog.md](docs/backlog.md) |
| 8 | MEDIUM | Blocked native Ranorex delivery (TB-08B) and unproven .NET Framework / .NET 9 interop | Aligns with open Risk #8 (`TB-08B` BLOCKED) |
| 9 | LOW | SUT negative/zero limit-price gap, editable grid, and BDD boundary/tag gaps | Partially documented in [src/TradeBlotter.Sut/README.md](src/TradeBlotter.Sut/README.md) |
| 10 | LOW | Documentation drift and broken non-portable links across repo docs | Contradicts [README.md](README.md) vs Backlog v13 and feature docs |
| 11 | LOW | Missing .NET solution file, SDK pinning, central package management, and CI caching | Not tracked in [backlog.md](docs/backlog.md) |
| 12 | LOW | Minor hygiene: sync-over-async polling, unchecked UIA patterns, culture parsing, mixed EOLs | Not tracked in [backlog.md](docs/backlog.md) |

---

## HIGH Priority Risks

### Risk 1: Unpatched Critical and High Dependency Vulnerabilities in npm and NuGet Toolchains (HIGH)

- **Risk Description/Explanation:** Both the Node.js Appium/WinAppDriver proxy toolchain and the .NET WinAppDriver adapter dependency graph carry active high and critical security advisories. CI does not run `npm audit` or `dotnet list package --vulnerable`, so advisories accumulated silently after the project was parked on 2026-09-21. This directly contradicts the zero-vulnerability statement in [winappdriver-parity.md](docs/winappdriver-parity.md) (line 84) and the zero-HIGH-risk summary in [backlog.md](docs/backlog.md) (lines 39, 345).
- **Evidence Outline:**
  - [package.json](tools/winappdriver/package.json) (lines 10-16) and [package-lock.json](tools/winappdriver/package-lock.json): `npm audit --package-lock-only --prefix tools/winappdriver` exited `1` with **18 vulnerabilities (2 critical, 9 high, 7 moderate)**:
    - `shell-quote` 1.8.4-1.10.0 (`GHSA-pqg4-j6r4-53mv`, **critical**, command injection via line terminator after comment token; two copies under `node_modules/shell-quote` and `node_modules/appium-windows-driver/node_modules/shell-quote`).
    - `axios` 1.0.0-1.19.0 (**high**, 12 advisories including prototype pollution, ReDoS, SSRF, and header injection; `fix` requires `appium@3.9.1`).
    - `ws` 8.0.0-8.22.2 (`GHSA-37g9-w4hg-h9qr`, **high**, memory exhaustion DoS).
    - `sharp` `<0.35.5` (`GHSA-wq5f-xc86-pv6w`, **high**, librsvg CVE-2026-96889).
    - `body-parser` 2.0.0-2.3.0 (`GHSA-27r3-jxmh-p828`, **high**, DoS).
    - `follow-redirects` 1.16.0-1.16.1 (**high**, 3 credential-stripping advisories).
    - `morgan` `<1.12.1` (`GHSA-9f6g-j8ch-79g4`, **moderate**, log injection) -- superseding the pinned `"morgan": "1.12.0"` override in [package.json](tools/winappdriver/package.json) (line 15).
    - `fast-uri`, `glob`, `minimatch`, and `qs` (**moderate**).
  - [TradeBlotter.Framework.WinAppDriver.csproj](src/TradeBlotter.Framework.WinAppDriver/TradeBlotter.Framework.WinAppDriver.csproj) (line 8, `Appium.WebDriver 9.0.0`): `dotnet list ... package --vulnerable --include-transitive` flags transitive `System.Text.Json 10.0.11` with two **High** advisories (`GHSA-jhxf-6qff-p2jg` and `GHSA-mr7c-36pq-2g89`) in five projects:
    - [TradeBlotter.Framework.WinAppDriver.csproj](src/TradeBlotter.Framework.WinAppDriver/TradeBlotter.Framework.WinAppDriver.csproj)
    - [TradeBlotter.Framework.Tests.csproj](tests/TradeBlotter.Framework.Tests/TradeBlotter.Framework.Tests.csproj)
    - [TradeBlotter.Specs.csproj](tests/TradeBlotter.Specs/TradeBlotter.Specs.csproj)
    - [TradeBlotter.Benchmarks.csproj](tools/TradeBlotter.Benchmarks/TradeBlotter.Benchmarks.csproj)
    - [TradeBlotter.Benchmarks.Tests.csproj](tests/TradeBlotter.Benchmarks.Tests/TradeBlotter.Benchmarks.Tests.csproj)
  - [ci.yml](.github/workflows/ci.yml) (lines 1-78): runs `npm ci --ignore-scripts --prefix tools/winappdriver` on every push/PR (line 64) with no vulnerability check.
  - [winappdriver-parity.md](docs/winappdriver-parity.md) (lines 83-85): states `"npm audit reports zero vulnerabilities on 2026-09-21"` without a standing refresh gate.
- **Impact Analysis:** Every CI execution of the `winappdriver` job and every local parity run installs packages with known critical and high vulnerabilities. Although loopback binding (`127.0.0.1`) and `--ignore-scripts` reduce immediate exploitability, leaving 2 critical and 11 high advisories (across npm and NuGet) unrecorded while claiming zero vulnerabilities erodes supply-chain hygiene and portfolio credibility.
- **Refactor Recommendation and Strategy:**
  1. Log a dedicated security maintenance item in [backlog.md](docs/backlog.md) (requires owner approval before mutating the parked repo).
  2. Upgrade `appium` (to `>=3.9.1`) and `appium-windows-driver` in [package.json](tools/winappdriver/package.json), update or remove obsolete `overrides` (such as `morgan 1.12.0`), regenerate [package-lock.json](tools/winappdriver/package-lock.json), and verify `npm audit --prefix tools/winappdriver` returns 0 vulnerabilities alongside a green hosted `winappdriver` CI run.
  3. Upgrade `Appium.WebDriver` or add a central/direct patched `System.Text.Json` package pin to clear `GHSA-jhxf-6qff-p2jg` and `GHSA-mr7c-36pq-2g89`, verifying all 10 projects pass `dotnet list ... package --vulnerable --include-transitive`.
  4. Add a scheduled weekly dependency audit workflow (non-blocking or issue-raising) plus PR audit visibility so drift is surfaced automatically.

---

### Risk 2: No Declared Open-Source Licence in Public Repository (HIGH)

- **Risk Description/Explanation:** The repository is publicly hosted as a portfolio showcase on GitHub (`GBrooks1970/tradeblotter-wpf-screenplay`) but has no `LICENSE` file, no licence header in source files, no licence statement in [README.md](README.md), and no `<PackageLicenseExpression>` in any `.csproj`.
- **Evidence Outline:**
  - `git ls-files` contains zero files matching `LICENSE` or `COPYING`.
  - `gh repo view GBrooks1970/tradeblotter-wpf-screenplay --json licenseInfo,visibility` returned `{"licenseInfo":null,"visibility":"PUBLIC"}`.
  - [README.md](README.md) (lines 1-120) contains no Licence section.
  - [backlog.md](docs/backlog.md) (lines 1-349) does not track licence omission.
- **Impact Analysis:** Without a licence, default copyright applies ("all rights reserved"). Readers, mid-level engineers using the repo pedagogically, and technical reviewers cannot legally reuse or fork snippets of the Screenplay core or driver adapter. It also creates a compliance blind spot if third-party commercial SDK integration (`TB-08B` Ranorex) is later introduced alongside MIT/Apache-2.0 dependencies (`FlaUI`, `NUnit`, `Reqnroll`, `Appium`).
- **Refactor Recommendation and Strategy:**
  1. Confirm the owner's preferred licence (typically MIT or Apache-2.0 for portfolio repositories; recorded as Owner Question Q1).
  2. Commit a standard root `LICENSE` file and add a concise Licence section in [README.md](README.md) clarifying that the repository licence covers the source code here and does not grant rights to commercial third-party SDKs (Ranorex) or external Microsoft binaries (WinAppDriver).

---

## MEDIUM Priority Risks

### Risk 3: Abstraction Assembly Couples Consumers Transitively to FlaUI.UIA3 (MEDIUM)

- **Risk Description/Explanation:** The vendor-neutral interfaces (`IWindowsAutomationDriver`, `IAutomationElement`, `By`) and the vendor-specific FlaUI adapter (`FlaUiDriverAdapter`, `NativeSession`) reside in the same project ([TradeBlotter.Framework.csproj](src/TradeBlotter.Framework/TradeBlotter.Framework.csproj)). Consequently, every assembly depending on the abstractions -- including `TradeBlotter.Screenplay` and `TradeBlotter.Framework.WinAppDriver` -- pulls `FlaUI.UIA3 5.0.0` and `FlaUI.Core` into its build graph and output directory.
- **Evidence Outline:**
  - [TradeBlotter.Framework.csproj](src/TradeBlotter.Framework/TradeBlotter.Framework.csproj) (lines 7-10):
    ```xml
    <ItemGroup>
      <PackageReference Include="FlaUI.UIA3" Version="5.0.0" />
      <InternalsVisibleTo Include="TradeBlotter.Framework.Tests" />
    </ItemGroup>
    ```
  - [TradeBlotter.Screenplay.csproj](src/TradeBlotter.Screenplay/TradeBlotter.Screenplay.csproj) (line 8) and [TradeBlotter.Framework.WinAppDriver.csproj](src/TradeBlotter.Framework.WinAppDriver/TradeBlotter.Framework.WinAppDriver.csproj) (line 9) both reference `TradeBlotter.Framework.csproj`.
  - [ScreenplayTests.cs](tests/TradeBlotter.Screenplay.Tests/ScreenplayTests.cs) (lines 137-143) only checks direct `GetReferencedAssemblies()` on `TradeBlotter.Screenplay`, and [DriverTests.cs](tests/TradeBlotter.Framework.Tests/DriverTests.cs) (lines 207-225) only inspects exported type signatures -- neither verifies transitive assembly isolation.
  - [backlog.md](docs/backlog.md) (lines 289-294) marks Risk #1 COMPLETE based on zero FlaUI types in public signatures, which is true at the C# signature level but incomplete at the package/assembly boundary.
- **Impact Analysis:** Violates Dependency Inversion at the deployment/assembly level. Introducing a third adapter (`TB-08B` Ranorex, potentially requiring `.NET Framework` multi-targeting) is harder when the contracts assembly itself drags in `FlaUI.UIA3` COM interop packages.
- **Refactor Recommendation and Strategy:**
  1. Extract `Abstractions/By.cs`, `Abstractions/IWindowsAutomationDriver.cs`, and `DriverOptions.cs` into a zero-dependency project `src/TradeBlotter.Framework.Abstractions/TradeBlotter.Framework.Abstractions.csproj`.
  2. Move `FlaUI/` (`FlaUiDriverAdapter`, `IDesktopSession`, `NativeSession`) and `FlaUI.UIA3` into `src/TradeBlotter.Framework.FlaUI/TradeBlotter.Framework.FlaUI.csproj` (matching the existing `TradeBlotter.Framework.WinAppDriver` symmetry).
  3. Point `TradeBlotter.Screenplay`, `TradeBlotter.Framework.WinAppDriver`, and future `TradeBlotter.Framework.Ranorex` exclusively at `TradeBlotter.Framework.Abstractions`, and extend the architectural unit test to assert the transitive dependency graph contains no vendor assemblies.

---

### Risk 4: Teardown and Process-Discovery Race Conditions Can Leak Drivers or Abort Cleanup (MEDIUM)

- **Risk Description/Explanation:** Three process-lifecycle paths assume a tracked PID or same-named OS process remains queryable without a race window, risking leaked driver/Appium sessions or masked scenario failures when a SUT crashes or exits early.
- **Evidence Outline:**
  - [DesktopSession.cs](tests/TradeBlotter.Specs/Support/DesktopSession.cs) (lines 35-42):
    ```csharp
    public void Stop()
    {
        if (driver is null) return;
        using var process = driver.ProcessId is int id ? Process.GetProcessById(id) : null;
        try { driver.Dispose(); }
        finally { driver = null; }
        Assert.That(process is null || process.HasExited, Is.True, "Scenario must leave no owned SUT process.");
    }
    ```
    If the SUT crashed or closed before `[AfterScenario]`, `Process.GetProcessById(id)` throws `ArgumentException` before `driver.Dispose()` runs, leaking UIA3/WinAppDriver sessions and keeping `driver` non-null.
  - [NativeSession.cs](src/TradeBlotter.Framework/FlaUI/NativeSession.cs) (lines 65-67): `if (!app.HasExited) { using var process = Process.GetProcessById(app.ProcessId); ... }` has a TOCTOU race if the process terminates between lines 65 and 67, letting `ArgumentException` escape `Dispose()`.
  - [WinAppDriverAdapter.cs](src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs) (lines 73-91): `FindApplication` reads `candidate.MainModule?.FileName` inside a loop and rethrows on any exception (`catch { candidate.Dispose(); throw; }`). If an earlier candidate matched `found` and a subsequent same-named process exits or denies access, `found` leaks its `Process` handle and `Launch` aborts.
  - [run-bdd.ps1](scripts/run-bdd.ps1) (lines 75-92): stops owned `WinAppDriver` and `Appium` processes, but lacks the post-run `Get-Process -Name TradeBlotter.Sut` orphan check enforced by [verify-ci.ps1](scripts/verify-ci.ps1) (lines 64-65).
- **Impact Analysis:** An unexpected SUT crash during a WinAppDriver scenario can leak an active Appium session and obscure the true failure trace with an `ArgumentException` in teardown, causing cascading failures in subsequent serial scenarios.
- **Refactor Recommendation and Strategy:**
  1. In `DesktopSession.Stop()`, capture `var owned = driver; driver = null;`, look up the OS process inside a `try/catch (ArgumentException)` helper (treating a missing process as already exited), and always execute `owned.Dispose()` in a `try/finally` block.
  2. In `NativeSession.Dispose()`, catch `ArgumentException` from `Process.GetProcessById` (and `InvalidOperationException` from `CloseMainWindow`/`Kill` if the process exited concurrently).
  3. In `WinAppDriverAdapter.FindApplication()`, wrap the loop in `try/catch` that disposes `found` on error and safely ignores exited candidates (`InvalidOperationException`).
  4. Add the post-run `TradeBlotter.Sut` orphan check to `scripts/run-bdd.ps1`.

---

### Risk 5: Unverified Verdict and Benchmark Gates with Brittle Substring Filters (MEDIUM)

- **Risk Description/Explanation:** The CI verdict scripts rely on hard-coded test counts, substring `--filter` expressions, and untested XML/CSV parsing paths. In addition, [verify-ci.ps1](scripts/verify-ci.ps1) does not verify that FlaUI actually produced 3 measured `PASS` rows in its benchmark CSV, even though it passes `-AllowUnavailable`.
- **Evidence Outline:**
  - [verify-ci.ps1](scripts/verify-ci.ps1) (lines 46-63): hard-codes `29/34/10/1/12` and filters framework tests by `FullyQualifiedName~DriverTests` (line 47) -- which only includes `WinAppDriverTests` accidentally because both class names share the substring `DriverTests` -- and filters Screenplay tests by `FullyQualifiedName~ScreenplayTests` (line 48, requiring `TickerScreenplayTests.cs` to be a `partial class ScreenplayTests`).
  - [verify-ci.ps1](scripts/verify-ci.ps1) (line 66): runs `run-benchmarks.ps1 -Drivers flaui,ranorex-mock,ranorex -AllowUnavailable` without asserting 3 measured `PASS` rows for `flaui` in `samples.csv` (unlike [run-bdd.ps1](scripts/run-bdd.ps1) lines 69-72, which explicitly assert 3 measured `PASS` rows for the selected driver).
  - [run-benchmarks.ps1](scripts/run-benchmarks.ps1) (line 21): runs `git status --porcelain --untracked-files=normal` without checking `$LASTEXITCODE` (if Git fails -- e.g. dubious ownership on a mounted drive -- `$revision` silently omits `-dirty`).
  - [backlog.md](docs/backlog.md) (lines 314-335): already captures the missing negative-control tests as unauthorised candidates `TB-CAND-01` (Score 11, TRX/CSV script guards) and `TB-CAND-02` (Score 6, empty-sample and CLI guards in [BenchmarkRunner.cs](tools/TradeBlotter.Benchmarks/BenchmarkRunner.cs) line 92 and [Program.cs](tools/TradeBlotter.Benchmarks/Program.cs) lines 8-26).
- **Impact Analysis:** Adding a differently named unit test class (for example `OrderPlacementUnitTests`) would not match the substring filter, and a regression in TRX/CSV validation or FlaUI availability checking could pass or fail only via incidental PowerShell exceptions rather than deliberate fail-closed guards.
- **Refactor Recommendation and Strategy:**
  1. Replace fragile `FullyQualifiedName~` substring filters with explicit NUnit `[Category("Unit")]`, `[Category("NativeSmoke")]`, and `[Category("Benchmarks")]` attributes (`--filter TestCategory=Unit`).
  2. Add the same `samples.csv` 3-measured-FlaUI-`PASS` assertion to `scripts/verify-ci.ps1` that `scripts/run-bdd.ps1` already uses.
  3. Check `$LASTEXITCODE` after `git status` in `scripts/run-benchmarks.ps1`.
  4. Promote `TB-CAND-01` (Pester negative-control suite for missing/empty/malformed TRX and short CSV) and `TB-CAND-02` (NUnit CLI/empty-sample guard tests) when maintenance work is authorised.

---

### Risk 6: Adapter Asymmetry, Hard-Coded Timeouts, and Untested WinAppDriver Internals (MEDIUM)

- **Risk Description/Explanation:** `WinAppDriverAdapter` diverges from `FlaUiDriverAdapter` in configuration, null-argument validation, diagnostics capture, and unit testability. Its most complex translation logic (XPath quoting, `RuntimeId` anchoring, keyboard combo-box selection, and window-handle restoration) has zero unit tests.
- **Evidence Outline:**
  - [WinAppDriverAdapter.cs](src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs) (lines 22-26, 54-55, 119, 127, 217, 220): accepts only `(string serverUrl, string wadUrl)` with no `DriverOptions`; timeouts (`30s`, `60s`, `5s`, `100ms`, `5000ms`) are hard-coded literals, unlike [FlaUiDriverAdapter.cs](src/TradeBlotter.Framework/FlaUI/FlaUiDriverAdapter.cs) (lines 14-22).
  - [WinAppDriverAdapter.cs](src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs) (line 166): `SwitchToWindow(Locator locator)` does not call `ArgumentNullException.ThrowIfNull(locator)` before reading `driver.CurrentWindowHandle` and iterating handles (contrast [FlaUiDriverAdapter.cs](src/TradeBlotter.Framework/FlaUI/FlaUiDriverAdapter.cs) line 53).
  - [WinAppDriverTests.cs](tests/TradeBlotter.Framework.Tests/WinAppDriverTests.cs) (lines 1-68): tests only endpoint validation (8 combinatorial cases) and 5 pre-launch/disposal guards; zero unit tests cover `XPathLiteral` (lines 110-115, including quotes and `concat(...)`), `FindWithin` `RuntimeId` regex/validation (lines 142-149), or `Select` keyboard navigation (lines 263-287).
  - [WinAppDriverAdapter.cs](src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs) (lines 194-205): writes `PageSource` as UTF-16 (`System.Text.Encoding.Unicode`, line 201) plus PNG screenshots on every `Close()` when `TRADEBLOTTER_DIAGNOSTICS_DIRECTORY` is set, whereas [FlaUiDriverAdapter.cs](src/TradeBlotter.Framework/FlaUI/FlaUiDriverAdapter.cs) never reads that environment variable.
  - [DesktopSession.cs](tests/TradeBlotter.Specs/Support/DesktopSession.cs) (line 26): constructs `new WinAppDriverAdapter()` with hard-coded loopback ports (`4723`/`4724`) and no environment override.
- **Impact Analysis:** Regressions in `WinAppDriverAdapter`'s non-trivial translation logic surface only in the ~6-minute hosted Windows parity job rather than millisecond unit tests, and test fixtures cannot tune adapter timeouts consistently across drivers.
- **Refactor Recommendation and Strategy:**
  1. Add an optional `DriverOptions? options = null` parameter to `WinAppDriverAdapter` and route launch, element, poll, and shutdown deadlines through validated `DriverOptions`.
  2. Add `ArgumentNullException.ThrowIfNull(locator)` to `WinAppDriverAdapter.SwitchToWindow`.
  3. Expose pure translation helpers (`XPathLiteral`, `Translate`, `RuntimeId` validator) as `internal` via `InternalsVisibleTo` (or introduce an internal session seam) and add unit tests in `WinAppDriverTests.cs`.
  4. Write diagnostic XML in UTF-8 (`Encoding.UTF8`), and optionally expose `TRADEBLOTTER_APPIUM_URL` / `TRADEBLOTTER_WAD_URL` overrides in `DesktopSession`.

---

### Risk 7: Screenplay Layer Gaps -- Untested Order Tasks, Locator-Baked Question, and Bypassed Composition (MEDIUM)

- **Risk Description/Explanation:** Several Screenplay tasks and questions introduced in TB-03 deviate from pure Screenplay design and lack unit coverage, reducing diagnostic clarity on failures and weakening composition boundaries.
- **Evidence Outline:**
  - [BlotterOrders.cs](src/TradeBlotter.Screenplay/Questions/BlotterOrders.cs) (lines 27-30):
    ```csharp
    public sealed record ValidationMessage(string Expected) : IQuestion<string>
    {
        public string AnsweredBy(Actor actor) => actor.AbilityTo<BrowseTheDesktop>().Find(By.Name(Expected)).Text;
    }
    ```
    Baking `Expected` into `By.Name(Expected)` turns any mismatch into a 5-second `TimeoutException` instead of returning the actual dialog message for an informative assertion failure.
  - [ScreenplayTests.cs](tests/TradeBlotter.Screenplay.Tests/ScreenplayTests.cs) (lines 1-214) and [TickerScreenplayTests.cs](tests/TradeBlotter.Screenplay.Tests/TickerScreenplayTests.cs) (lines 1-111): zero unit tests cover `PlaceOrder`, `ReturnToBlotter`, `InspectValidationError`, `DismissInvalidOrder`, `BlotterOrders`, or `ValidationMessage`.
  - [PlaceOrder.cs](src/TradeBlotter.Screenplay/Tasks/PlaceOrder.cs) (lines 13-19, 42) and [CancelOrder.cs](src/TradeBlotter.Screenplay/Tasks/CancelOrder.cs) (lines 24-25): bypass atomic `DesktopTasks` (`ClickElement`, `EnterText`, `SelectOption`, `SwitchWindow`) and invoke nested tasks via direct `.PerformAs(actor)` rather than `actor.AttemptsTo(...)`, bypassing `Actor` dispatch guards/hooks.
  - Raw UIA locator strings (`BtnNewOrder`, `DlgOrderEntry`, `CmbSymbol`, `GridBlotterOrders`, `TxtPriceTicker`, `BtnCancelOrder`, `OK`, `Validation Error`) are embedded inline across four files rather than centralised in a `BlotterTargets` catalogue.
  - [OrderPlacementSteps.cs](tests/TradeBlotter.Specs/Steps/OrderPlacementSteps.cs) (lines 31, 59): `[Then]` steps secretly mutate window scope via `session.Trader.AttemptsTo(new ReturnToBlotter())` and `InspectValidationError()`.
  - [OrderCancellationSteps.cs](tests/TradeBlotter.Specs/Steps/OrderCancellationSteps.cs) (lines 40-41) uses NUnit `.After(5000, 100)` polling while [PriceTickerSteps.cs](tests/TradeBlotter.Specs/Steps/PriceTickerSteps.cs) (lines 22-24) uses Screenplay `Eventually<T>`. Also [OrderCancellationSteps.cs](tests/TradeBlotter.Specs/Steps/OrderCancellationSteps.cs) (line 19) and [PriceTickerSteps.cs](tests/TradeBlotter.Specs/Steps/PriceTickerSteps.cs) (line 18) re-read `BlotterOrders` redundantly because `OrderPlacementSteps` (line 13) holds `original` in a private instance field rather than shared scenario context.
- **Impact Analysis:** A validation-text change in the SUT produces a slow, opaque timeout rather than an expected-vs-actual diff; changes to `BlotterOrders` parsing or `PlaceOrder` sequencing cannot be verified without running the full WPF desktop suite; and mid-level learners see inconsistent Screenplay composition idioms.
- **Refactor Recommendation and Strategy:**
  1. Refactor `ValidationMessage` into a parameterless question reading the Win32 `MessageBox` static text element (`By.AutomationId("65535")` or dialog text child) so assertions compare actual vs expected text immediately.
  2. Centralise all SUT locators into `src/TradeBlotter.Screenplay/Targets/BlotterTargets.cs`.
  3. Compose composite tasks via `actor.AttemptsTo(...)`, add in-memory unit tests for `PlaceOrder` and `BlotterOrders` (including 7-cell validation and comma-decimal locale), move shared initial snapshot storage to `DesktopSession` (or ScenarioContext), and standardise BDD polling on `Eventually<T>`.

---

### Risk 8: Blocked Native Ranorex Delivery (TB-08B) and Unproven .NET Framework / .NET 9 Interop (MEDIUM)

- **Risk Description/Explanation:** The third commercial driver (`TB-08B`: native Ranorex adapter, 10 unchanged BDD scenarios, and genuine three-driver benchmark comparison) remains unimplemented and blocked pending a licensed Ranorex SDK. In addition, Ranorex Core API's documented `.NET Framework` host requirement creates an unresolved runtime compatibility boundary with the repository's `net9.0-windows` contracts.
- **Evidence Outline:**
  - [backlog.md](docs/backlog.md) (lines 43-78): Risk #8 Stage B (`TB-08B`) is open and `BLOCKED`.
  - [EngineCatalog.cs](tools/TradeBlotter.Benchmarks/EngineCatalog.cs) (line 13): `"ranorex"` resolves with `Create: null` and `UNAVAILABLE` detail.
  - [benchmark-harness.md](docs/benchmark-harness.md) (lines 93-100): explicitly documents the `.NET Framework` vs `.NET 9` compatibility gap as unvalidated.
  - [ADR 0001](docs/adr/0001-driver-isolation-and-benchmark-evidence.md) (lines 19-33): defers bridge vs multi-targeting decision until a licensed SDK is supplied.
- **Impact Analysis:** The portfolio's tri-framework open-source-vs-commercial empirical comparison cannot be completed until licensing is resolved, and unparking TB-08B will require an explicit architecture spike (multi-targeting `net48;net9.0-windows` vs out-of-process RPC/HTTP bridge) before writing adapter code.
- **Refactor Recommendation and Strategy:**
  1. Preserve the existing parked status and strict no-mock-fallback invariant (well executed in TB-08A).
  2. Splitting `TradeBlotter.Framework.Abstractions` into a zero-dependency contract assembly (Risk 3) makes future `netstandard2.0` / `net48;net9.0-windows` multi-targeting far simpler if an in-process Ranorex bridge is chosen.
  3. Require a dedicated Phase 0 Ranorex runtime spike and `ADR 0002` when unparking TB-08B.

---

## LOW Priority Risks

### Risk 9: SUT Negative/Zero Limit-Price Validation Gap, Editable Grid, and BDD Boundary/Tag Gaps (LOW)

- **Risk Description/Explanation:** The WPF SUT accepts zero or negative LIMIT prices (and uses a culture-dependent fallback parser) and leaves its `DataGrid` editable; meanwhile, the BDD feature files lack Gherkin tags, test only two negative inputs, and leak an implementation placeholder (`limit price "unused"`) into the MARKET order scenario.
- **Evidence Outline:**
  - [OrderEntryDialog.xaml.cs](src/TradeBlotter.Sut/OrderEntryDialog.xaml.cs) (lines 43-51):
    ```csharp
    if (!decimal.TryParse(TxtLimitPrice.Text, NumberStyles.Any, CultureInfo.InvariantCulture, out price) &&
        !decimal.TryParse(TxtLimitPrice.Text, out price))
    ```
    No `price <= 0` check exists, and `NumberStyles.Any` plus fallback to host culture permits `"0"`, `"-5.00"`, and locale-ambiguous comma inputs (honestly noted in [src/TradeBlotter.Sut/README.md](src/TradeBlotter.Sut/README.md) lines 118-121).
  - [MainWindow.xaml](src/TradeBlotter.Sut/MainWindow.xaml) (lines 60-68): `GridBlotterOrders` omits `IsReadOnly="True"` (allowing direct cell edits to bypass dialog validation) and enables recycling virtualisation while `BlotterOrders` only reads realised rows.
  - [OrderPlacement.feature](tests/TradeBlotter.Specs/Features/OrderPlacement.feature) (line 14): `When TommyTrader submits a "MARKET" order for "GBP/USD" with quantity "100000" and limit price "unused"`. Lines 23-26 omit negative quantity (`-1`), non-numeric quantity (`abc`), empty inputs, and zero/negative prices.
  - [OrderPlacement.feature](tests/TradeBlotter.Specs/Features/OrderPlacement.feature), [OrderCancellation.feature](tests/TradeBlotter.Specs/Features/OrderCancellation.feature), and [PriceTicker.feature](tests/TradeBlotter.Specs/Features/PriceTicker.feature): zero Gherkin tags (`@smoke`, `@placement`, `@cancellation`, `@ticker`, `@validation`) exist.
- **Impact Analysis:** Engineers cannot selectively run smoke or domain-specific BDD subsets via tags; business stakeholders see an awkward `"unused"` parameter in the MARKET scenario; and boundary-value coverage is incomplete.
- **Refactor Recommendation and Strategy:**
  1. Add domain and tier tags (`@smoke`, `@placement`, `@cancellation`, `@ticker`, `@validation`) to all three feature files.
  2. Add a dedicated Gherkin step for MARKET orders (`When TommyTrader submits a MARKET order for {string} with quantity {string}`) removing `limit price "unused"`.
  3. Expand validation Examples to cover negative/non-numeric/empty quantity; confirm with the owner (Question Q3) whether `OrderEntryDialog` should reject `price <= 0` and enforce `IsReadOnly="True"` on the grid.

---

### Risk 10: Documentation Drift and Broken Non-Portable Links Across Repository Docs (LOW)

- **Risk Description/Explanation:** Several maintained guides have drifted behind the current Backlog v13 and 86-test CI gate, while two historical walkthroughs and [backlog.md](docs/backlog.md) contain machine-specific or workspace-external links that fail on GitHub.
- **Evidence Outline:**
  - [README.md](README.md) (line 16): states `"Backlog v12 parks TB-08B..."`, lagging [backlog.md](docs/backlog.md) (line 11, **Version 13**, 2026-12-13).
  - [2026-09-19_tb01-tb02-driver-and-screenplay-foundation.md](docs/walkthroughs/2026-09-19_tb01-tb02-driver-and-screenplay-foundation.md) (lines 17-40) and [2026-09-20_tb06-ticker-verification.md](docs/walkthroughs/2026-09-20_tb06-ticker-verification.md) (lines 26-58): embed 36+ broken `D:/_CLAUDE_COWORK/PROJ001/...` local drive paths.
  - [price-ticker-bdd.md](docs/price-ticker-bdd.md) (line 56): states `./scripts/verify-ci.ps1` `"now requires 61 tests"` (actually 86).
  - [winappdriver-parity.md](docs/winappdriver-parity.md) (line 92): states default gate total is `74 tests` (actually 86) and line 84 claims zero `npm audit` vulnerabilities (now 18).
  - [order-placement-bdd.md](docs/order-placement-bdd.md) (line 23): states the scenario hook `"selects FlaUI"` (since TB-07 it selects `flaui` or `winappdriver`).
  - [backlog.md](docs/backlog.md) (lines 13, 301): relative links `../../project-specs/...` and `../../portfolio-docs/...` 404 in a standalone clone or GitHub web view; line 154 mentions `"WPF ViewModel"` (SUT is code-behind); line 170 says `"Headless"` (clarified as unattended desktop in [windows-ci.md](docs/windows-ci.md) line 32); line 254 lists `BlotterOrdersCount`/`OrderStatusOf` (superseded by `BlotterOrders`/`CountOf`).
  - Portfolio registry metadata drift (outside this repo, in `portfolio-prompts/registry.yml` lines 396-398): still lists only the 2 Phase 0 build gates rather than the 6 non-UI gates in [project-contract.md](docs/project-contract.md) (lines 8-13).
- **Impact Analysis:** Confuses first-time reviewers and breaks hyperlink navigation on GitHub.
- **Refactor Recommendation and Strategy:**
  1. Update [README.md](README.md) to Backlog v13 and label historical baselines in `price-ticker-bdd.md` and `winappdriver-parity.md` clearly while pointing to [project-contract.md](docs/project-contract.md) for current totals.
  2. Update `order-placement-bdd.md` line 23 to mention `TRADEBLOTTER_DRIVER` selection.
  3. Add a Markdown relative-link verification script to CI so local-drive paths (`D:/...`) can never be introduced in future documentation PRs (seek owner decision Q4 on whether to repair historical walkthroughs).

---

### Risk 11: Missing .NET Solution File, SDK Pinning, Central Package Management, and CI Caching (LOW)

- **Risk Description/Explanation:** The repository contains ten independent `.csproj` files without a `.sln`/`.slnx`, `global.json`, `Directory.Packages.props`, or NuGet lockfile, and its CI workflow disables caching and hard-codes a single agent branch prefix.
- **Evidence Outline:**
  - `git ls-files` confirms no `.sln`, `.slnx`, `global.json`, `Directory.Build.props`, `Directory.Packages.props`, or `packages.lock.json`.
  - [verify-ci.ps1](scripts/verify-ci.ps1) (lines 28-43): runs `dotnet restore` and `dotnet build` in a 10-iteration loop across individual `.csproj` files.
  - Identical test-stack NuGet versions (`Microsoft.NET.Test.Sdk 17.14.1`, `NUnit 4.2.2`, `NUnit3TestAdapter 5.0.0`) are duplicated across four test `.csproj` files, and `FlaUI.UIA3 5.0.0` across two projects.
  - [ci.yml](.github/workflows/ci.yml) (lines 4-5, 25-27, 32-34, 57-64, 77): push trigger hard-codes `'codex/**'` (line 5); neither `setup-dotnet` nor `setup-node` enables caching; `winappdriver` omits `DOTNET_CLI_TELEMETRY_OPTOUT`/`DOTNET_NOLOGO` and uses `if-no-files-found: warn` (line 77) vs `error` on `desktop` (line 43).
  - Locally, .NET SDK `10.0.405` built all `net9.0-windows` projects without warning because no `global.json` exists, whereas CI pins `9.0.x`.
- **Impact Analysis:** Redundant restores slow local and CI builds; upgrading shared test dependencies or fixing transitive NuGet CVEs requires editing multiple `.csproj` files; and CI push triggers miss non-`codex/**` review/feature branches until a PR is opened.
- **Refactor Recommendation and Strategy:**
  1. Add `TradeBlotter.sln` (or `.slnx`), `Directory.Packages.props` (Central Package Management), and `global.json`.
  2. Enable `RestorePackagesWithLockFile` (`packages.lock.json`) and CI NuGet/npm caching (`cache: true` / `cache: 'npm'`).
  3. Align env vars and `if-no-files-found: error` across both CI jobs and remove the agent-specific `'codex/**'` push trigger (relying on `pull_request` + `push: [main]`).

---

### Risk 12: Minor Code Hygiene -- Sync-Over-Async Polling, Unchecked UIA Patterns, Culture Parsing, and Mixed Line Endings (LOW)

- **Risk Description/Explanation:** Several small implementation inconsistencies exist across polling loops, UIA pattern guards, CLI parsing, and report formatting.
- **Evidence Outline:**
  - [Eventually.cs](src/TradeBlotter.Screenplay/Questions/Eventually.cs) (line 40) and [WinAppDriverAdapter.cs](src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs) (line 127) block synchronously via `Task.Delay(...).GetAwaiter().GetResult()`, whereas [FlaUiDriverAdapter.cs](src/TradeBlotter.Framework/FlaUI/FlaUiDriverAdapter.cs) (line 100) uses `Thread.Sleep(...)`.
  - [NativeSession.cs](src/TradeBlotter.Framework/FlaUI/NativeSession.cs) (lines 95, 106): `SelectItem()` and `Type()` access `SelectionItem.Pattern` and `Value.Pattern` without checking `IsSupported` first (unlike `Text`, `IsSelected`, and `Click` on lines 89, 91, 100).
  - [Program.cs](tools/TradeBlotter.Benchmarks/Program.cs) (line 21): `int.Parse(...)` omits `CultureInfo.InvariantCulture`.
  - [Reports.cs](tools/TradeBlotter.Benchmarks/Reports.cs) (lines 13, 23): mixes literal `\n` in initializers with `StringBuilder.AppendLine(...)` (`\r\n` on Windows), producing mixed line endings in generated CSV/Markdown files prior to Git CRLF normalisation.
  - [Program.cs](probes/TradeBlotter.Probe/Program.cs) (lines 28-31, 142, 277): historical Phase 0 probe retains non-portable parent-directory lookup (`tradeblotter-wpf-screenplay\...`) and fixed `Thread.Sleep` calls (appropriately labelled historical in [README.md](README.md) lines 83-86).
- **Impact Analysis:** Low operational impact; minor diagnostic, portability, and style polish opportunities.
- **Refactor Recommendation and Strategy:**
  1. Check `IsSupported` in `NativeSession.SelectItem` and `NativeSession.Type` and throw a clear `NotSupportedException` naming the element/pattern.
  2. Standardise synchronous wait delays on `Thread.Sleep` (avoiding per-poll `Task` allocations) unless migrating the driver contract to true `async`/`Task` APIs.
  3. Pass `CultureInfo.InvariantCulture` in `tools/TradeBlotter.Benchmarks/Program.cs` and emit consistent `\n` line endings in `Reports.cs`.

---

[<- Previous: Executive Summary](01_EXECUTIVE_SUMMARY.md) | [Back to Index](00_CODE_REVIEW_Antigravity_Gemini_4_v1_20261213T2057Z.md) | [Next: Project Review ->](03_PROJECT_REVIEWS/PROJECT_001_TradeBlotter_WPF.md)
