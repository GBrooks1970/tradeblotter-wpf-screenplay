# Recommendations

[<- Back to Index](00_CODE_REVIEW_Antigravity_Gemini_4_v1_20261213T2057Z.md) | [Next: Architecture Assessment ->](06_ARCHITECTURE_ASSESSMENT.md)

**Reviewer:** AI assistant (Antigravity Gemini 4)
**Date:** 2026-12-13T20:57Z

All recommendations below respect the repository's governance in [README.md](README.md) (lines 14-47) and [backlog.md](docs/backlog.md): the project is currently parked pending TB-08B (licensed Ranorex SDK), and substantive code/dependency/policy changes require a saved implementation plan and explicit owner approval before implementation.

---

## Recommended Refactors

- **Remediate npm and NuGet security advisories and automate auditing (Risk 1 - HIGH):** Upgrade `appium` (`>=3.9.1`) and `appium-windows-driver` in [package.json](tools/winappdriver/package.json), drop the superseded `morgan 1.12.0` override, regenerate [package-lock.json](tools/winappdriver/package-lock.json), resolve the transitive `System.Text.Json 10.0.11` High advisories (`GHSA-jhxf-6qff-p2jg`, `GHSA-mr7c-36pq-2g89`) across the five WinAppDriver-linked `.csproj` projects, and add a weekly scheduled audit workflow plus PR audit visibility.
- **Split `TradeBlotter.Framework` into `Abstractions` and `FlaUI` assemblies (Risk 3 - MEDIUM):** Move `IWindowsAutomationDriver`, `IAutomationElement`, `By`, and `DriverOptions` into a dependency-free `TradeBlotter.Framework.Abstractions` project and isolate `FlaUI.UIA3` inside `TradeBlotter.Framework.FlaUI`. This enforces Dependency Inversion at the assembly boundary and eases future TB-08B Ranorex integration.
- **Harden teardown and process-discovery paths (Risk 4 - MEDIUM):** Guard `Process.GetProcessById` against `ArgumentException` in [DesktopSession.cs](tests/TradeBlotter.Specs/Support/DesktopSession.cs) (line 38) and [NativeSession.cs](src/TradeBlotter.Framework/FlaUI/NativeSession.cs) (lines 65-67), ensure `driver.Dispose()` always executes first in a `try/finally`, fix the `Process` handle leak in [WinAppDriverAdapter.cs](src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs) (lines 76-89), and add an orphan `TradeBlotter.Sut` check to [run-bdd.ps1](scripts/run-bdd.ps1).
- **Strengthen Screenplay purity, adapter symmetry, and unit coverage (Risks 6 & 7 - MEDIUM):** Refactor `ValidationMessage` to read the dialog text element directly instead of baking expected text into `By.Name`, centralise UI locators in `BlotterTargets.cs`, add `DriverOptions` and internal unit tests to `WinAppDriverAdapter`, add unit tests for `PlaceOrder` and `BlotterOrders`, and standardise BDD polling on `Eventually<T>`.
- **Harden CI gates and build ergonomics (Risks 5 & 11 - MEDIUM/LOW):** Replace substring `--filter` rules with NUnit `[Category]` traits, add a `samples.csv` 3-FlaUI-`PASS` assertion to [verify-ci.ps1](scripts/verify-ci.ps1), introduce `TradeBlotter.sln`, `Directory.Packages.props`, `global.json`, and NuGet/npm caching, and implement `TB-CAND-01` (Pester negative controls) and `TB-CAND-02` (benchmark CLI/empty-sample tests).

---

## Next Steps

- **Step 1 -- Owner triage and licence decision (immediate, unblocks HIGH findings):** Present this review's five recorded owner questions (see [Executive Summary](01_EXECUTIVE_SUMMARY.md#recorded-owner-questions-unattended-review)): confirm the target open-source licence (Q1) and authorise a bounded security-and-hygiene maintenance slice while TB-08B remains parked (Q2).
- **Step 2 -- Commit `LICENSE` and reconcile documentation drift (quick win):** Once approved, add the root `LICENSE` file (Risk 2), update [README.md](README.md) (line 16) to Backlog v13, qualify historical counts in [price-ticker-bdd.md](docs/price-ticker-bdd.md) and [winappdriver-parity.md](docs/winappdriver-parity.md), update [order-placement-bdd.md](docs/order-placement-bdd.md) (line 23), and refresh `portfolio-prompts/registry.yml` gates to match [project-contract.md](docs/project-contract.md).
- **Step 3 -- Deliver dependency security patch PR (HIGH priority):** Draft and obtain owner approval for an implementation plan upgrading `tools/winappdriver` and transitive `System.Text.Json`, verify 0 vulnerabilities in both `npm audit` and `dotnet list ... package --vulnerable --include-transitive`, and confirm both hosted Windows CI jobs pass on the updated pins.
- **Step 4 -- Deliver reliability and verdict-gate hardening PR (MEDIUM priority):** Fix the teardown races (Risk 4), add the FlaUI `samples.csv` check and `$LASTEXITCODE` guard (Risk 5), and promote `TB-CAND-01` and `TB-CAND-02` with negative-control tests.
- **Step 5 -- Keep `TB-08B` cleanly parked until Ranorex licensing arrives:** Do not weaken `ADR 0001` or substitute mock evidence; when the SDK is provisioned, start with a runtime compatibility spike (`.NET Framework` vs `.NET 9`) and author `ADR 0002`.

---

## Future Project Ideas

- **Shared driver conformance test suite:** Build a parameterised NUnit contract-conformance suite (`DriverConformanceTests<TDriver>`) that runs the exact same lookup, scoping, stale-element, disabled-element, modal-switching, and teardown assertions against `FlaUiDriverAdapter`, `WinAppDriverAdapter`, and future `RanorexDriverAdapter`.
- **Failure-only screenshot and UIA tree diagnostics across both drivers:** Extend `IWindowsAutomationDriver` (or an optional `IDiagnosticCapture` interface) so both FlaUI and WinAppDriver attach UTF-8 UIA XML trees and PNG screenshots to NUnit/TRX test outputs *only on scenario failure*, improving CI debuggability without inflating passing artefact sizes.
- **DataGrid virtualisation and scrolled-blotter testing:** Add an optional seed-count launch argument (for example `--seed-orders=50`) to `TradeBlotter.Sut` and add a Screenplay `ScrollToOrder` interaction to demonstrate enterprise WPF virtualised grid automation beyond in-viewport rows.
- **Rich living documentation publication on GitHub Pages:** Publish Reqnroll LivingDoc or structured TRX/benchmark evidence pages (matching sister portfolio showcases) showing two-driver parity and historical startup/lookup trend charts once TB-08B completes.
- **True `TB-08B` three-driver empirical study:** Once licensed Ranorex execution is available, publish a paired single-machine, randomised-order comparison across FlaUI.UIA3, WinAppDriver, and Ranorex with confidence intervals and explicit memory breakdown (SUT + driver + proxy processes).

---

[<- Previous: Cross-Project Analysis](04_CROSS_PROJECT_ANALYSIS.md) | [Back to Index](00_CODE_REVIEW_Antigravity_Gemini_4_v1_20261213T2057Z.md) | [Next: Architecture Assessment ->](06_ARCHITECTURE_ASSESSMENT.md)
