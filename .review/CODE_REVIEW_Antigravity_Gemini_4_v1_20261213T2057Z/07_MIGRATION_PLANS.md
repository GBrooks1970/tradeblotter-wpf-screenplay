# Migration Plans

[<- Back to Index](00_CODE_REVIEW_Antigravity_Gemini_4_v1_20261213T2057Z.md) | [Next: Annex - Dependency, Security, Licence and Validation Ledger ->](ANNEX/DEPENDENCY_SECURITY_AND_LICENCE.md)

**Reviewer:** AI assistant (Antigravity Gemini 4)
**Date:** 2026-12-13T20:57Z

Each plan below assumes standard repository governance: author a saved implementation plan in `docs/implementation-plans/`, obtain explicit owner approval, execute on a feature branch, verify all local and hosted Windows CI gates, and await owner merge authority.

---

## Plan 1: Single Source of Truth for Contracts, UI Targets, and Package Pins

Goal: Eliminate transitive FlaUI coupling, duplicated UIA locators, and duplicated NuGet versions while establishing clean project topology before any future `TB-08B` Ranorex work.

- **Step 1 -- Introduce solution and central build configuration:** Add a root `TradeBlotter.sln` (referencing all projects), `global.json` (pinning the `9.0.x` SDK family with explicit `rollForward` policy matching CI), and `Directory.Packages.props` (`ManagePackageVersionsCentrally=true`) so `NUnit`, `NUnit3TestAdapter`, `Microsoft.NET.Test.Sdk`, `FlaUI.UIA3`, `Reqnroll.NUnit`, and `Appium.WebDriver` have a single authoritative version source.
- **Step 2 -- Enable NuGet lockfiles:** Enable `RestorePackagesWithLockFile` in `Directory.Build.props` and commit `packages.lock.json` files so CI restores with `--locked-mode` and transitive upgrades (such as `System.Text.Json`) become explicit, reviewable diffs.
- **Step 3 -- Split `TradeBlotter.Framework` into `Abstractions` and `FlaUI`:** Move `Abstractions/By.cs`, `Abstractions/IWindowsAutomationDriver.cs`, and `DriverOptions.cs` into zero-dependency `src/TradeBlotter.Framework.Abstractions/`. Move `FlaUI/` and the `FlaUI.UIA3` package reference into `src/TradeBlotter.Framework.FlaUI/`.
- **Step 4 -- Re-point consumers and tighten architectural guards:** Point `TradeBlotter.Screenplay` and `TradeBlotter.Framework.WinAppDriver` solely at `TradeBlotter.Framework.Abstractions`; keep `TradeBlotter.Specs` and `TradeBlotter.Benchmarks` as the only composition roots referencing concrete adapters. Extend `ScreenplayTests` to assert zero transitive vendor references (`FlaUI`, `WebDriver`, `Appium`, `Ranorex`) in the compiled dependency graph.
- **Step 5 -- Centralise UI locators and Gherkin tags:** Create `src/TradeBlotter.Screenplay/Targets/BlotterTargets.cs` holding all SUT `By` locators (`BtnNewOrder`, `DlgOrderEntry`, `GridBlotterOrders`, `TxtPriceTicker`, `BtnCancelOrder`, etc.), refactor `ValidationMessage` to read dialog text without baking expected values into locators, and add `@smoke`/`@placement`/`@cancellation`/`@ticker`/`@validation` tags across the three `.feature` files.
- **Step 6 -- Synchronise gate metadata across docs and portfolio registry:** Update `scripts/verify-ci.ps1` to build via `TradeBlotter.sln`, switch `--filter` expressions to NUnit `TestCategory` traits, update `docs/project-contract.md`, and propose a matching `portfolio-prompts/registry.yml` gate sync PR.

---

## Plan 2: Docker Compose for Local Development

N/A - TradeBlotter WPF targets `.NET 9` Windows Presentation Foundation (`net9.0-windows`) and Windows UI Automation (`UIA3` / Microsoft WinAppDriver), which require an interactive Windows desktop session (`UserInteractive: true`, WPF MIL/DirectX rendering, and Win32 window handles) and cannot execute in standard Linux containers or headless Windows Server Core Docker containers. Local reproducibility is therefore governed through native Windows tooling: `TradeBlotter.sln`, `global.json`, `Directory.Packages.props`, `packages.lock.json`, and the PowerShell scripts (`scripts/verify-ci.ps1`, `scripts/run-bdd.ps1`, `scripts/run-benchmarks.ps1`).

---

## Plan 3: GitHub Actions / CI Workflow Hardening

Goal: Close the active critical/high dependency audit blind spot, prove CI verdict scripts fail closed, speed up runs via caching, and remove inconsistencies between the two workflow jobs.

- **Step 1 -- Remediate active vulnerabilities first:** Upgrade `tools/winappdriver` (`appium >= 3.9.1`, `appium-windows-driver`, remove stale `morgan 1.12.0` override, regenerate `package-lock.json`) and pin a patched `System.Text.Json` (or updated `Appium.WebDriver`) in `Directory.Packages.props` so both `npm audit --prefix tools/winappdriver` and `dotnet list ... package --vulnerable --include-transitive` report zero advisories.
- **Step 2 -- Add a fast non-UI security and hygiene job to `.github/workflows/ci.yml`:** Add a lightweight `audit-and-docs` job running on every PR/push that executes `npm audit --package-lock-only --audit-level=moderate --prefix tools/winappdriver`, `dotnet list ... package --vulnerable --include-transitive`, a relative Markdown link checker, and placeholder/whitespace checks (`git diff --check`).
- **Step 3 -- Add a scheduled weekly security audit workflow:** Create `.github/workflows/dependency-audit.yml` running weekly (`schedule` + `workflow_dispatch`, `contents: read`, SHA-pinned actions) so newly disclosed npm/NuGet CVEs surface automatically even while the project remains parked.
- **Step 4 -- Add negative-control tests for verdict scripts and benchmark CLI (`TB-CAND-01` & `TB-CAND-02`):** Add a Pester test suite validating that `scripts/verify-ci.ps1` and `scripts/run-bdd.ps1` exit non-zero on missing, empty, or malformed TRX files and short `samples.csv` files; add NUnit unit tests in `TradeBlotter.Benchmarks.Tests` for `ExitCode([])` and `Program.cs` CLI argument/path/directory guards.
- **Step 5 -- Close script guard gaps:** Add the 3-measured-`PASS` FlaUI `samples.csv` check to [scripts/verify-ci.ps1](scripts/verify-ci.ps1) (matching [scripts/run-bdd.ps1](scripts/run-bdd.ps1) lines 69-72), add an orphan `TradeBlotter.Sut` check to `scripts/run-bdd.ps1`, and check `$LASTEXITCODE` after `git status` in [scripts/run-benchmarks.ps1](scripts/run-benchmarks.ps1) (line 21).
- **Step 6 -- Enable caching and normalise job configuration:** Enable NuGet caching (`actions/setup-dotnet` with `cache: true`) and npm caching (`actions/setup-node` with `cache: 'npm'` and `cache-dependency-path: tools/winappdriver/package-lock.json`), propagate `DOTNET_CLI_TELEMETRY_OPTOUT`/`DOTNET_NOLOGO` to the `winappdriver` job, raise `winappdriver` artefact upload `if-no-files-found` from `warn` to `error`, and drop the hard-coded `'codex/**'` push trigger in favour of `push: [main]` plus `pull_request: [main]`.

---

[<- Previous: Architecture Assessment](06_ARCHITECTURE_ASSESSMENT.md) | [Back to Index](00_CODE_REVIEW_Antigravity_Gemini_4_v1_20261213T2057Z.md) | [Next: Annex - Dependency, Security, Licence and Validation Ledger ->](ANNEX/DEPENDENCY_SECURITY_AND_LICENCE.md)
