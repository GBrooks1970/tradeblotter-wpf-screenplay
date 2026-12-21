---
version: 1
created: 2026-12-15T20:16Z
updated: 2026-12-21T16:33Z
project: tradeblotter-wpf-screenplay
type: implementation-plan
item: TB-MAINT-01
status: implemented
approved: "2026-12-16"
approved-by: Gary Brooks
merge-authority: owner
delivered: "2026-12-21"
delivered-by: Antigravity under Gary Brooks authority
pull-request: https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/pull/23
merge-commit: a528f4c0a28a66e49e56309d6b3a354e26d3435f
language: en-GB
---

# Implementation plan: TB-MAINT-01 - MIT licence, security advisories, weekly audit, teardown races and verdict gates (v1)

Read the [workflow](../../README.md#development-workflow), [backlog](../backlog.md),
[contract](../project-contract.md), [driver decision](../adr/0001-driver-isolation-and-benchmark-evidence.md),
[parking log](../implementation-logs/2026-09-28_tb01-tb08a-delivery-and-parking.md) and
[Windows CI record](../windows-ci.md).

**Goal.** Deliver the Tranche 1 maintenance slice for `tradeblotter-wpf-screenplay` under
the owner-approved portfolio umbrella plan `XPS-01 v1` (and 2026-12-14 owner interview A7)
as a bounded exception while `TB-08B` stays parked: declare the root MIT licence, remediate
all active npm and transitive NuGet security advisories, add a uniform weekly scheduled
dependency-audit workflow with Node 24-compatible SHA-pinned GitHub Actions, eliminate the
process-teardown and process-discovery race conditions (including the live CI
`Win32Exception (ReadProcessMemory)` flake observed on PR #22), close the residual
verdict-gate gaps remaining after `TB-CAND-01` and `TB-CAND-02`, and reconcile canonical
backlog and documentation drift.

## Scope, exclusions and acceptance criteria

### Reopening authority and inherited owner decisions

  - **Umbrella authority:** `XPS-01 v1` (approved 2026-12-14 by Gary Brooks) authorises
    one consolidated maintenance child plan and PR per Tranche 1 project (D1), with this
    child plan saved and presented for explicit approval before any coding, installation,
    testing or Git mutation.
  - **Licence (D3, settled):** Add a root `LICENSE` file using the MIT licence
    (`Copyright (c) 2026 Gary Brooks`).
  - **Weekly audit workflow (D6, settled):** Add a uniform weekly scheduled
    dependency-audit workflow (modelled on Sudoku) covering both `tools/winappdriver` npm
    dependencies and `.NET` NuGet packages.
  - **Handover refresh (D2, settled):** Refresh the paired `.md` and `.html` handover
    (`v3`) in the portfolio root support repository after delivery.
  - **SUT limit-price boundary (A7.1, settled):** Keep
    [OrderEntryDialog.xaml.cs](../../src/TradeBlotter.Sut/OrderEntryDialog.xaml.cs)
    permissive on zero and negative limit prices as an intentional, documented pedagogical
    fixture defect; do not modify SUT validation behaviour.
  - **Historical walkthrough immutability (A7.2, settled):** Preserve the two historical
    walkthroughs (`docs/walkthroughs/2026-09-19_tb01-tb02-driver-and-screenplay-foundation.md`
    and `docs/walkthroughs/2026-09-20_tb06-ticker-verification.md`) verbatim; do not edit
    their historical drive-letter links.

### In scope

  - Root `LICENSE` (MIT) and a concise Licence section in [README.md](../../README.md)
    clarifying third-party boundaries (Microsoft WinAppDriver and commercial Ranorex SDK).
  - Security remediation of the 18 live npm advisories in `tools/winappdriver` and the 2
    live High transitive NuGet advisories on `System.Text.Json 10.0.11` across the five
    WinAppDriver-linked `.csproj` projects.
  - Weekly scheduled dependency-audit workflow (`.github/workflows/dependency-audit.yml`),
    fail-closed audit runner (`scripts/invoke-dependency-audit.ps1`), policy file
    (`.github/dependency-audit-policy.json`), negative-control test script
    (`scripts/tests/Test-DependencyAudit.ps1`), and Node 24-compatible SHA-pinned GitHub
    Actions across `.github/workflows/ci.yml` and `.github/workflows/dependency-audit.yml`.
  - Teardown and process-discovery race fixes in
    [DesktopSession.cs](../../tests/TradeBlotter.Specs/Support/DesktopSession.cs),
    [NativeSession.cs](../../src/TradeBlotter.Framework/FlaUI/NativeSession.cs),
    [WinAppDriverAdapter.cs](../../src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs),
    and [run-bdd.ps1](../../scripts/run-bdd.ps1), plus deterministic unit tests in
    `tests/TradeBlotter.Framework.Tests/`.
  - Residual verdict-gate hardening not already covered by `TB-CAND-01` and `TB-CAND-02`:
    asserting 3 measured `flaui` `PASS` benchmark samples in
    [verify-ci.ps1](../../scripts/verify-ci.ps1), tightening `--filter` selectors from
    substring matches to explicit NUnit `TestCategory` traits, and checking
    `$LASTEXITCODE` after `git status` in
    [run-benchmarks.ps1](../../scripts/run-benchmarks.ps1).
  - Documentation and backlog reconciliation in [README.md](../../README.md),
    [docs/backlog.md](../backlog.md), [docs/price-ticker-bdd.md](../price-ticker-bdd.md),
    [docs/winappdriver-parity.md](../winappdriver-parity.md),
    [docs/order-placement-bdd.md](../order-placement-bdd.md),
    [docs/project-contract.md](../project-contract.md),
    [docs/windows-ci.md](../windows-ci.md),
    [src/TradeBlotter.Sut/README.md](../../src/TradeBlotter.Sut/README.md),
    [docs/templates/implementation-plan.template.md](../templates/implementation-plan.template.md),
    and [CHANGELOG.md](../../CHANGELOG.md), plus a new immutable implementation log and
    walkthrough upon delivery.

### Exclusions (out of scope)

  - `TB-08B` (native Ranorex SDK adapter, runtime compatibility spike, unchanged BDD under
    Ranorex and three-driver comparison): remains `BLOCKED` and parked pending a licensed
    Ranorex SDK; `ADR 0001` no-mock-fallback invariants remain untouched.
  - Any modification to `src/TradeBlotter.Sut/OrderEntryDialog.xaml.cs` or other SUT C#
    or XAML logic (A7.1).
  - Any modification to the ten Reqnroll `.feature` scenarios (preserving TB-07 zero
    scenario-change parity) or to historical immutable records (past implementation logs,
    walkthroughs, archived benchmarks and `.review/` evidence).
  - Structural refactors deferred from the v1 review while the project remains parked:
    Risk 3 (`TradeBlotter.Framework.Abstractions` / `TradeBlotter.Framework.FlaUI` project
    split), Risk 6 (`WinAppDriverAdapter` `DriverOptions` and UTF-8 diagnostics), Risk 7
    (`BlotterTargets` and parameterless `ValidationMessage`), Risk 9 (Gherkin tags and BDD
    boundary expansion), Risk 11 (`.sln`, `Directory.Packages.props`, `global.json`, NuGet
    lockfiles), and Risk 12 (sync-over-async polling and minor formatting polish).

### Acceptance criteria

  - Root `LICENSE` contains the standard MIT text (`Copyright (c) 2026 Gary Brooks`) and
    `README.md` includes a concise Licence section.
  - `npm audit --package-lock-only --prefix tools/winappdriver` reports 0 critical and 0
    high vulnerabilities (target 0 total; see Decision D-TB-2 for any moderate-only
    override conflict).
  - `dotnet list <csproj> package --vulnerable --include-transitive` reports 0 vulnerable
    packages across all 10 `.csproj` files.
  - All local non-UI .NET Release builds and unit suites pass with .NET SDK 9.0.321, plus
    `scripts/tests/Test-TrxEvidence.ps1` (18 cases) and
    `scripts/tests/Test-DependencyAudit.ps1` pass with exit 0 after proving their failing
    negative controls first.
  - Hosted GitHub Actions pass on both the PR head and merged `main`: `Windows desktop CI`
    (`Build and verify WPF desktop` with exact counts and 3 measured `flaui` `PASS`
    benchmark samples, plus `WinAppDriver BDD parity` with 10/10 unchanged BDD scenarios
    and 3 measured `winappdriver` `PASS` benchmark samples) and `Dependency audit`
    (covering both npm and NuGet jobs).
  - Zero live contradictions remain between `README.md`, `docs/backlog.md`,
    `docs/project-contract.md`, `docs/windows-ci.md`, `docs/price-ticker-bdd.md`,
    `docs/winappdriver-parity.md`, `docs/order-placement-bdd.md` and `src/TradeBlotter.Sut/README.md`,
    and the project returns cleanly to parked status for `TB-08B`.

## Evidence gathered before planning

All checks below ran read-only on Windows on 2026-12-15 against local `main` at commit
`04b83d95f21333e3b1e3d8ca1f04b59c8f217a77` (`04b83d9`), with .NET SDK `9.0.321` (and
`10.0.405`), PowerShell 7 and npm installed. No code, lockfile, package or Git state was
changed during planning.

### Concurrent-merge delta verified since the v1 code review (`b9bfbd7` -> `04b83d9`)

  - **PR #18 (`6b75fa3`):** Merged `.review/CODE_REVIEW_Antigravity_Gemini_4_v1_20261213T2057Z/`.
  - **PRs #19 (`382185b`), #20 (`ebf50d0`), #21 (`8457327`):** Delivered `TB-CAND-01` and
    `TB-CAND-02` under [2026-12-13_tb-cand-01-02-negative-controls.md](2026-12-13_tb-cand-01-02-negative-controls.md):
    extracted `scripts/TrxEvidence.psm1` (`Assert-TrxCounts`, `Assert-BenchmarkSamples`),
    added `scripts/tests/Test-TrxEvidence.ps1` (17 cases wired first into `verify-ci.ps1`),
    extracted `tools/TradeBlotter.Benchmarks/BenchmarkCommandLine.cs` with 8 new NUnit
    tests in `BenchmarkTests.cs` (benchmarks `12 -> 20`, default CI gate `86 -> 94`),
    and updated `docs/backlog.md` to Version 15, `docs/project-contract.md`,
    `docs/windows-ci.md`, `CHANGELOG.md`, `docs/templates/implementation-plan.template.md`
    and `README.md` gate totals.
  - **PR #22 (`04b83d9`):** Reworded drive-letter tokens in
    `.review/CODE_REVIEW_Antigravity_Gemini_4_v1_20261213T2057Z/01_EXECUTIVE_SUMMARY.md`
    for portfolio public-export compliance (`XPS-01` T0-A). Latest `main` CI run
    `49580135795` (2026-12-15T15:45:36Z) passed both jobs; `gh pr list --state open`
    returned 0 open PRs.

| Finding | Consequence for the plan |
|---|---|
| `TB-CAND-01` and `TB-CAND-02` are already merged on `main` (`ebf50d0`). `verify-ci.ps1` now runs `Test-TrxEvidence.ps1` (17 cases) and `Assert-TrxCounts` across 5 TRX files (94 tests total), and `run-bdd.ps1 -Benchmark` calls `Assert-BenchmarkSamples`. | Do not duplicate `TB-CAND-01` or `TB-CAND-02`. Scope verdict-gate work strictly to the remaining gaps below. |
| `scripts/verify-ci.ps1` line 67 invokes `run-benchmarks.ps1 -Drivers flaui,ranorex-mock,ranorex -AllowUnavailable` without calling `Assert-BenchmarkSamples` for `flaui`, and lines 52-56 still use substring filters (`FullyQualifiedName~DriverTests`, `FullyQualifiedName~ScreenplayTests`, `FullyQualifiedName~DesktopSmokeTests`, `FullyQualifiedName~BenchmarkTests`). | Add `Assert-BenchmarkSamples -Path (Join-Path $runPath 'benchmark/samples.csv') -Engine 'flaui' -Expected 3` to `verify-ci.ps1`, add a matching `flaui UNAVAILABLE` negative case to `Test-TrxEvidence.ps1` (17 -> 18 cases), and switch test filters to explicit NUnit `TestCategory` traits. |
| `scripts/run-benchmarks.ps1` line 21 runs `git status --porcelain --untracked-files=normal` without checking `$LASTEXITCODE`; `scripts/run-bdd.ps1` lacks the post-run `TradeBlotter.Sut` orphan check enforced by `verify-ci.ps1` lines 65-66. | Check `$LASTEXITCODE` after `git status` in `run-benchmarks.ps1` and add the post-run `TradeBlotter.Sut` orphan check to `run-bdd.ps1`. |
| Live `npm audit --package-lock-only --prefix tools/winappdriver` exited `1` with **18 vulnerabilities (2 critical, 9 high, 7 moderate)**: `shell-quote` (2 critical paths), `axios` (12 high advisories), `ws` (high), `sharp` (high), `body-parser` (high), `follow-redirects` (2 high paths), plus moderate `morgan` (superseding the `1.12.0` override), `fast-uri`, `glob`, `minimatch` and `qs`. | Upgrade `appium` `3.7.0 -> 3.9.1` and `appium-windows-driver` `6.3.0 -> 6.3.1` (note: `appium-windows-driver 6.3.1` peer-depends on `appium ^3.0.0-rc.2`, so `appium 4.1.0` is incompatible). Remove stale `morgan 1.12.0` override (`@appium/base-driver 10.8.3` pulls `morgan 1.12.1`, `body-parser 2.4.0`, `axios 1.20.0`; `@appium/support 7.2.9` pulls `shell-quote 1.12.0`). Add targeted `"ws": "8.23.2"` override because `appium 3.9.1` still pins `ws 8.22.0` (vulnerable `<= 8.22.2`), plus check any residual transitive advisories after lockfile regeneration (see Decision D-TB-2). |
| Live `dotnet list <csproj> package --vulnerable --include-transitive` across all 10 `.csproj` files confirmed 5 clean and 5 vulnerable (`TradeBlotter.Framework.WinAppDriver`, `TradeBlotter.Framework.Tests`, `TradeBlotter.Specs`, `TradeBlotter.Benchmarks`, `TradeBlotter.Benchmarks.Tests`) with **2 High** advisories on transitive `System.Text.Json 10.0.11` (`GHSA-jhxf-6qff-p2jg` / CVE-2026-128145 and `GHSA-mr7c-36pq-2g89` / CVE-2026-136570, both patched in `10.0.16`). NuGet `appium.webdriver.nuspec` shows `Appium.WebDriver 9.1.0` still specifies `System.Text.Json 10.0.13` (still vulnerable). | Pin `<PackageReference Include="System.Text.Json" Version="10.0.16" />` directly in `src/TradeBlotter.Framework.WinAppDriver/TradeBlotter.Framework.WinAppDriver.csproj` (elevating all 5 affected projects) while keeping `Appium.WebDriver 9.0.0` (see Decision D-TB-3). |
| PR #22 run `49398229466` attempt 1 (job `152040559295`, 2026-12-14T21:41Z) failed `SubmitAMARKETBuyOrder` with `System.ComponentModel.Win32Exception : Only part of a ReadProcessMemory or WriteProcessMemory request was completed.` at `WinAppDriverAdapter.FindApplication` (`WinAppDriverAdapter.cs:79`, called from `Launch` line 44) and passed on attempt 2. Inspection also confirmed `DesktopSession.cs:38` calls `Process.GetProcessById` before `driver.Dispose()` and `NativeSession.cs:65-67` has a TOCTOU window between `!app.HasExited` and `Process.GetProcessById`. | Fix all three process-lifecycle paths together: guard `DesktopSession.Stop()` so `driver.Dispose()` always runs in `try/finally` and missing PIDs count as exited; guard `NativeSession.Dispose()` against `ArgumentException` and `InvalidOperationException`; harden `WinAppDriverAdapter.FindApplication()` to dispose `found` on error, ignore already-exited candidates, and retry transient `Win32Exception` (`ERROR_PARTIAL_COPY`) within a short bounded wait, backed by deterministic unit tests. |
| `.github/workflows/ci.yml` pins older `actions/checkout` v5, `actions/setup-dotnet` v5, `actions/setup-node` v4 and `actions/upload-artifact` v4, and no `.github/workflows/dependency-audit.yml` exists. Upstream `action.yml` checks confirmed Node 24 (`using: node24`) on `actions/checkout@v7` (`3d3c42e5aac5ba805825da76410c181273ba90b1`), `actions/setup-dotnet@v6` (`0f4a354dd5547a28c70b7853dbd95d5b67886e73`), `actions/setup-node@v7` (`8fccf151e3ba8038c300f83b40c8fd1e94f9c5ce`) and `actions/upload-artifact@v7` (`cf430e030ddbb5b0abf93d22962f4752f3646cd9`). | Add `.github/workflows/dependency-audit.yml` (weekly Monday 06:00 UTC + `workflow_dispatch` + scoped `pull_request`, `contents: read`) and upgrade `.github/workflows/ci.yml` to those verified Node 24-compatible SHA pins. |
| Documentation drift persists on `main` `04b83d9`: `README.md:16` still cites `Backlog v12` and omits a Licence section; `docs/price-ticker-bdd.md:56` states `now requires 61 tests`; `docs/winappdriver-parity.md:84,92` claims zero npm advisories with `morgan 1.12.0` and `74 tests`; `docs/order-placement-bdd.md:23` states the hook `selects FlaUI`; `docs/backlog.md` references `WPF ViewModel` (line 154), labels Risk #4 `Headless` (line 170), and uses out-of-repo relative links `../../project-specs/potential-project-outlines/tradeblotter-wpf-screenplay.md` and `../../portfolio-docs/PORTFOLIO_TRADEBLOTTER_PROBE_2026-09-18.md` (lines 13, 301). No root `LICENSE` file exists. | Reconcile every live document listed above in lockstep, add root `LICENSE`, record A7.1 explicitly in `docs/backlog.md` and `src/TradeBlotter.Sut/README.md`, and leave the two historical walkthroughs untouched (A7.2). |
| Local `main` currently has no upstream tracking ref configured, and `portfolio-prompts/registry.yml` line 399 lists `--filter FullyQualifiedName~DriverTests`. | Keeping new framework unit tests inside `DriverTests.cs` and `WinAppDriverTests.cs` (decorated with `[Category("Unit")]`) preserves backward compatibility with the registry's `FullyQualifiedName~DriverTests` command until a follow-up `portfolio-prompts` PR updates it to `TestCategory=Unit`. |

## Proposed design

### 1. Root MIT licence (D3)

  - Create `LICENSE` at repository root containing the standard MIT License text with
    `Copyright (c) 2026 Gary Brooks` (matching sibling portfolio repositories such as
    `saleor-graphql-automation` and `juice-shop-dast-automation`).
  - Add a short `## Licence` section to [README.md](../../README.md) linking `LICENSE` and
    stating clearly that the MIT licence covers source code in this repository and does not
    grant rights to external Microsoft binaries (WinAppDriver 1.2.1) or commercial
    third-party SDKs (Ranorex).

### 2. Dependency security remediation (npm and NuGet)

  - **npm (`tools/winappdriver/`):**
    - Update [tools/winappdriver/package.json](../../tools/winappdriver/package.json) to pin
      `"appium": "3.9.1"` and `"appium-windows-driver": "6.3.1"`.
    - Remove the superseded `"morgan": "1.12.0"` override (`@appium/base-driver 10.8.3`
      already requires `morgan 1.12.1`).
    - Add `"ws": "8.23.2"` under `"overrides"` (because `appium 3.9.1` pins `ws 8.22.0`,
      which remains inside High `GHSA-37g9-w4hg-h9qr` `8.0.0 - 8.22.2`, whereas `8.23.2` is
      an in-major `8.x` patch).
    - Regenerate `tools/winappdriver/package-lock.json` via `npm install --package-lock-only --ignore-scripts --prefix tools/winappdriver`
      and re-run `npm audit --package-lock-only --prefix tools/winappdriver`.
    - Add further safe in-major overrides only for any remaining vulnerable transitive
      packages (such as `follow-redirects`, `sharp`, `qs`, `fast-uri`, `minimatch`, `glob`),
      then verify on hosted `WinAppDriver BDD parity` that Appium driver registration
      (`node $appium driver install --source=local $driverPath`) and all 10 BDD scenarios still
      pass. Under Decision D-TB-2, zero critical and zero high advisories are mandatory;
      any moderate-only override that breaks Appium runtime parity is dropped and recorded
      as a bounded policy exception rather than shipping a broken parity job.
  - **NuGet (`src/TradeBlotter.Framework.WinAppDriver/TradeBlotter.Framework.WinAppDriver.csproj`):**
    - Add `<PackageReference Include="System.Text.Json" Version="10.0.16" />` alongside
      `<PackageReference Include="Appium.WebDriver" Version="9.0.0" />` (and add
      `<InternalsVisibleTo Include="TradeBlotter.Framework.Tests" />` for unit testing the
      internal process-lookup helper in Section 4).
    - Because `TradeBlotter.Framework.WinAppDriver` is the single project that introduces
      `Appium.WebDriver` and is referenced by all four other affected projects, this single
      pin upgrades `System.Text.Json` to `10.0.16` across all five affected projects while
      avoiding Selenium 4.50 behavioural churn from `Appium.WebDriver 9.1.0` (Decision
      D-TB-3).
    - *Alternative considered:* Creating `Directory.Packages.props` and `packages.lock.json`
      across all 10 projects. Rejected for Tranche 1 because Risk 11 is a wider build
      restructuring that changes all 10 `.csproj` files and is unnecessary to close the two
      High NuGet advisories cleanly.

### 3. Weekly scheduled dependency-audit workflow and Node 24-compatible Actions (D6)

  - Model the audit pipeline on `gb.automation.smoketests.sudoku.poc`:
    - Create `.github/dependency-audit-policy.json` with `schemaVersion: 1`,
      `blockAtOrAbove: "high"`, `maximumExceptionDays: 14`, and `"exceptions": []`.
    - Create `scripts/DependencyAudit.psm1` (pure, testable PowerShell evaluation module
      with `Set-StrictMode -Version Latest` and `$ErrorActionPreference = 'Stop'`)
      exporting `Test-DependencyAuditReport` to parse `npm audit --json` and
      `dotnet list <csproj> package --vulnerable --include-transitive --format json`
      outputs, validate policy dates/expiry/matching rules, fail closed on malformed or
      empty outputs or non-zero exit codes without findings, and emit a structured summary
      JSON artefact.
    - Create `scripts/invoke-dependency-audit.ps1` supporting `-Stack npm` (runs
      `npm audit --package-lock-only --json --prefix tools/winappdriver`) and
      `-Stack nuget` (restores and audits all 10 `.csproj` files via
      `dotnet list <csproj> package --vulnerable --include-transitive --format json`),
      writing raw native reports, stderr logs and `dependency-audit-summary.json` under
      `-EvidenceRoot`.
    - Create `scripts/tests/Test-DependencyAudit.ps1` (plain PowerShell negative-control
      suite with zero external module dependencies, matching `Test-TrxEvidence.ps1`)
      testing clean npm/NuGet reports, blocking High/Critical advisories in both stacks,
      non-blocking moderate advisory classification when below threshold, malformed/empty
      JSON, tool outage exit codes, expired exceptions and unmatched active exceptions.
      Wire it into `scripts/verify-ci.ps1` right after `Test-TrxEvidence.ps1`.
    - Create `.github/workflows/dependency-audit.yml`:
      - Triggers: `schedule` (`cron: '0 6 * * 1'`, Mondays 06:00 UTC),
        `workflow_dispatch`, and `pull_request` on paths touching
        `.github/workflows/dependency-audit.yml`, `.github/dependency-audit-policy.json`,
        `scripts/DependencyAudit.psm1`, `scripts/invoke-dependency-audit.ps1`,
        `scripts/tests/Test-DependencyAudit.ps1`, `tools/winappdriver/package*.json`, and
        `**/*.csproj`.
      - Least privilege: `permissions: { contents: read }`, `persist-credentials: false`,
        `concurrency: { group: dependency-audit-${{ github.ref }}, cancel-in-progress: false }`,
        `timeout-minutes: 15`.
      - Two matrix jobs (`npm` and `nuget`) on `windows-latest` (required because the
        `.NET` projects target `net9.0-windows` with `UseWPF`), uploading audit evidence
        artefacts (`if: always()`, `if-no-files-found: error`, `retention-days: 7`).
  - Upgrade action SHA pins in `.github/workflows/ci.yml` (and use the same verified pins
    in `.github/workflows/dependency-audit.yml`):
    - `actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7`
    - `actions/setup-dotnet@0f4a354dd5547a28c70b7853dbd95d5b67886e73 # v6`
    - `actions/setup-node@8fccf151e3ba8038c300f83b40c8fd1e94f9c5ce # v7`
    - `actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7`
  - Add `DOTNET_CLI_TELEMETRY_OPTOUT: '1'` and `DOTNET_NOLOGO: '1'` to the `winappdriver`
    job in `.github/workflows/ci.yml` to match the `desktop` job. Keep existing `desktop`
    and `winappdriver` job triggers and permissions intact.

### 4. Teardown and process-discovery race fixes

  - **[DesktopSession.cs](../../tests/TradeBlotter.Specs/Support/DesktopSession.cs) (`Stop()`):**
    - Capture `var owned = driver; driver = null;` up front so a failing process lookup can
      never leave `driver` non-null or skip disposal.
    - Look up the OS `Process` via a private `TryGetProcessById(int id)` helper catching
      `ArgumentException` (returning `null` if the process already exited).
    - Execute `owned.Dispose()` inside `try` before asserting
      `process is null || process.HasExited` in `finally` (with `process?.Dispose()`), so
      cleanup always completes even on assertion or driver error.
  - **[NativeSession.cs](../../src/TradeBlotter.Framework/FlaUI/NativeSession.cs) (`Dispose()`):**
    - Extract the process termination block into an `internal static` helper (accepting
      thin delegates for process lookup and shutdown so `DriverTests` can unit-test the
      TOCTOU paths without launching a real process).
    - Catch `ArgumentException` from `Process.GetProcessById(pid)` and
      `InvalidOperationException` from `HasExited` / `CloseMainWindow` / `Kill` /
      `WaitForExit` when the target process exits concurrently between checks, while still
      propagating `TimeoutException` if a live process refuses to exit within
      `options.ShutdownTimeout`.
  - **[WinAppDriverAdapter.cs](../../src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs) (`FindApplication()`):**
    - Extract candidate scanning into an `internal static` helper tested by
      `WinAppDriverTests` (enabled via `InternalsVisibleTo`).
    - Wrap candidate inspection in `try/catch` that always disposes any previously matched
      `found` handle before rethrowing (eliminating the `Process` handle leak).
    - Skip candidates that have already exited (`HasExited`, `InvalidOperationException`,
      or `Win32Exception` where `HasExited` is true).
    - When inspecting a still-live candidate throws `Win32Exception` (`ERROR_PARTIAL_COPY`
      = 299, "Only part of a ReadProcessMemory or WriteProcessMemory request was completed",
      the exact failure hit on PR #22 run `49398229466` attempt 1), dispose all handles from
      that attempt and retry with a bounded short backoff (for example up to 2 seconds at
      50 ms intervals) so a dying or still-initialising `TradeBlotter.Sut` process finishes
      exiting or exposing its module table cleanly; if a live candidate remains unreadable
      beyond the retry budget, fail closed by throwing the `Win32Exception`.
    - Preserve strict serial ownership: if two live processes match `executable`, dispose
      both and throw `InvalidOperationException("Application ownership is ambiguous; run desktop suites serially.")`.
  - **[run-bdd.ps1](../../scripts/run-bdd.ps1):**
    - After stopping owned automation servers in `finally`, check
      `Get-Process -Name TradeBlotter.Sut -ErrorAction SilentlyContinue` and record an error
      if any SUT process remains (matching `verify-ci.ps1` lines 65-66).

### 5. Residual verdict-gate hardening and filter tightening

  - **[verify-ci.ps1](../../scripts/verify-ci.ps1):**
    - Wire `scripts/tests/Test-DependencyAudit.ps1` directly after `Test-TrxEvidence.ps1`
      before any build so broken audit logic fails in seconds.
    - Immediately after `& "$PSScriptRoot/run-benchmarks.ps1" -Drivers flaui,ranorex-mock,ranorex -AllowUnavailable -Output (Join-Path $runPath 'benchmark')`,
      call:
      `Assert-BenchmarkSamples -Path (Join-Path $runPath 'benchmark/samples.csv') -Engine 'flaui' -Expected 3`
      so `-AllowUnavailable` excuses `ranorex` only and cannot mask a missing or failed
      FlaUI benchmark.
    - Replace fragile substring filters with explicit NUnit `[Category("<name>")]` traits:
      - `DriverTests` and `WinAppDriverTests`: `[Category("Unit")]` ->
        `--filter TestCategory=Unit` (expected count updated from `29` to exact post-edit
        count, planned `35` with 6 new teardown/process-probe tests).
      - `DesktopSmokeTests`: `[Category("NativeSmoke")]` ->
        `--filter TestCategory=NativeSmoke` (expected count `1`).
      - `ScreenplayTests` (partial class covering `ScreenplayTests.cs` and
        `TickerScreenplayTests.cs`): `[Category("Unit")]` ->
        `--filter TestCategory=Unit` (expected count `34`).
      - `BenchmarkTests`: `[Category("Benchmarks")]` ->
        `--filter TestCategory=Benchmarks` (expected count `20`).
      - `TradeBlotter.Specs`: keep Reqnroll `.feature` files untouched and tighten the
        namespace prefix filter to `FullyQualifiedName~TradeBlotter.Specs.Features.`
        (expected count `10`, matching both `verify-ci.ps1` and `run-bdd.ps1`).
    - Update the `PASS:` summary line to the new exact test count (planned `100` tests) and
      note both script evidence suites.
  - **[Test-TrxEvidence.ps1](../../scripts/tests/Test-TrxEvidence.ps1):**
    - Add one negative control where `samples.csv` has a `flaui` `UNAVAILABLE` row instead
      of three measured `PASS` rows, proving `Assert-BenchmarkSamples` rejects it (`17 -> 18`
      cases).
  - **[run-benchmarks.ps1](../../scripts/run-benchmarks.ps1):**
    - Capture `git status --porcelain --untracked-files=normal` output into a variable and
      check `if ($LASTEXITCODE -ne 0) { throw 'Cannot check Git working tree status.' }`
      before appending `-dirty`.

### 6. Documentation, backlog and README reconciliation

  - [README.md](../../README.md): update `Backlog v12` (line 16) to `Backlog v16`, add the
    `## Licence` section (MIT + WinAppDriver/Ranorex disclaimer), reference the weekly
    `dependency-audit.yml` workflow, and update the gate test count (`94` -> exact count,
    planned `100`).
  - [docs/backlog.md](../backlog.md): advance to Version 16 recording `TB-MAINT-01` (with
    `TB-08B` remaining open and `BLOCKED` and the project staying parked afterwards); add a
    `RECORDED` boundary note documenting A7.1 (permissive zero/negative limit price in
    `OrderEntryDialog.xaml.cs` retained intentionally as a pedagogical fixture defect);
    correct `WPF ViewModel` -> `WPF code-behind` (line 154); qualify Risk #4 title
    `Headless` -> `Unattended Desktop (originally titled Headless)` (line 170); replace the
    out-of-repo relative links `../../project-specs/potential-project-outlines/tradeblotter-wpf-screenplay.md`
    and `../../portfolio-docs/PORTFOLIO_TRADEBLOTTER_PROBE_2026-09-18.md` (lines 13 and 301)
    with standalone-safe GitHub URLs matching lines 308-310.
  - [src/TradeBlotter.Sut/README.md](../../src/TradeBlotter.Sut/README.md): add one explicit
    sentence beside lines 118-121 noting that accepting zero/negative limit prices is an
    intentional pedagogical fixture defect (owner decision A7.1).
  - [docs/price-ticker-bdd.md](../price-ticker-bdd.md): label line 56's `61 tests` as the
    historical TB-06 baseline and refer to `docs/project-contract.md` for current totals.
  - [docs/winappdriver-parity.md](../winappdriver-parity.md): update the Mermaid diagram and
    prose pins (`Appium 3.9.1 / Windows driver 6.3.1`), replace the stale 2026-09-21
    `morgan 1.12.0` / `npm audit` statement with the refreshed pin policy and weekly audit
    workflow, and label line 92's `74 tests` as the historical TB-07 baseline pointing to
    `docs/project-contract.md` for current totals.
  - [docs/order-placement-bdd.md](../order-placement-bdd.md): update line 23 so it states
    that the scenario hook selects the driver via `TRADEBLOTTER_DRIVER` (`flaui` by default,
    or `winappdriver`).
  - [docs/project-contract.md](../project-contract.md), [docs/windows-ci.md](../windows-ci.md),
    [docs/templates/implementation-plan.template.md](../templates/implementation-plan.template.md),
    and [CHANGELOG.md](../../CHANGELOG.md): align expected framework/total test counts,
    `TestCategory` filter commands, weekly dependency-audit workflow, `Test-DependencyAudit.ps1`,
    and the new `verify-ci.ps1` FlaUI benchmark sample guard.

### Risks and mitigations

  - **Appium 3.9.1 runtime compatibility with WinAppDriver 1.2.1 on hosted Windows:**
    Mitigated by keeping `appium` in the `3.x` series (`3.9.1`, matching
    `appium-windows-driver 6.3.1` peer dependency `^3.0.0-rc.2`), avoiding `appium 4.x`,
    and proving all 10 unchanged BDD scenarios plus 3 measured benchmark samples on the
    hosted `WinAppDriver BDD parity` job before requesting merge.
  - **Moderate npm transitive overrides breaking Appium CLI:** Mitigated via Decision
    D-TB-2: test overrides on hosted CI and only retain overrides that pass 10/10 parity;
    never compromise zero critical / zero high compliance.
  - **Registry gate command compatibility:** Mitigated by keeping all framework unit tests
    inside `DriverTests` and `WinAppDriverTests` (decorated with `[Category("Unit")]`) so
    both `--filter TestCategory=Unit` and the registry's existing
    `--filter FullyQualifiedName~DriverTests` execute all framework unit tests until a
    follow-up `portfolio-prompts` PR syncs `registry.yml`.
  - **Personal machine desktop/Developer Mode boundary:** Mitigated by running only non-UI
    .NET builds, unit tests, PowerShell negative controls and package audits locally, with
    hosted GitHub Actions verifying interactive WPF desktop and WinAppDriver parity.

## Steps

Implementation begins only after explicit owner approval of `TB-MAINT-01 v1` is recorded
and committed first.

1. **Record approval and branch cleanly:** On a new branch from `main`
   (`maint/tb-maint-01-licence-security-teardown-gates`), append the owner's verbatim
   approval to this plan, set `status: approved`, `approved: "YYYY-MM-DD"`, `approved-by`
   and `merge-authority`, update `docs/implementation-plans/_index.md`, and commit the
   approved plan and index separately before any code or dependency edits.
2. **Add MIT licence (Commit 1 - Licence):** Create root `LICENSE` (`Copyright (c) 2026 Gary Brooks`)
   and add `## Licence` to `README.md`.
3. **Remediate NuGet and npm advisories (Commit 2 - Dependencies):**
   - Edit `src/TradeBlotter.Framework.WinAppDriver/TradeBlotter.Framework.WinAppDriver.csproj`
     to add `<PackageReference Include="System.Text.Json" Version="10.0.16" />` and
     `<InternalsVisibleTo Include="TradeBlotter.Framework.Tests" />`.
   - Edit `tools/winappdriver/package.json` (`appium: 3.9.1`,
     `appium-windows-driver: 6.3.1`, remove `morgan: 1.12.0`, add `"ws": "8.23.2"` and any
     safe in-major override required), regenerate `tools/winappdriver/package-lock.json`
     with `--ignore-scripts`, and verify `npm audit --package-lock-only --prefix tools/winappdriver`
     and `dotnet list <csproj> package --vulnerable --include-transitive` across all 10
     `.csproj` files.
4. **Add weekly dependency-audit tooling and Node 24-compatible Actions (Commit 3 - Security CI):**
   - Create `.github/dependency-audit-policy.json`, `scripts/DependencyAudit.psm1`,
     `scripts/invoke-dependency-audit.ps1`, and `scripts/tests/Test-DependencyAudit.ps1`.
   - Run the mandatory must-fail negative controls on `Test-DependencyAudit.ps1` (prove
     unpatched High/Critical npm and NuGet fixtures, malformed JSON and expired policy
     exceptions fail non-zero) and record outputs.
   - Create `.github/workflows/dependency-audit.yml` and update `.github/workflows/ci.yml`
     to the four verified Node 24-compatible SHA-pinned actions plus uniform `DOTNET_*` env
     vars in the `winappdriver` job.
5. **Fix teardown and process-discovery races with unit tests (Commit 4 - Teardown reliability):**
   - Add unit tests in `tests/TradeBlotter.Framework.Tests/DriverTests.cs` (2 tests for
     `NativeSession` TOCTOU exit handling) and `tests/TradeBlotter.Framework.Tests/WinAppDriverTests.cs`
     (4 tests for `WinAppDriverAdapter.FindApplication` exited candidates, transient
     `Win32Exception` retry, `found` handle disposal on error, and ambiguous live process
     handle disposal). Run must-fail controls before enabling the fixes, then implement the
     fixes in `NativeSession.cs`, `WinAppDriverAdapter.cs`, `DesktopSession.cs`, and the
     post-run SUT orphan check in `scripts/run-bdd.ps1`.
6. **Close residual verdict-gate gaps and tighten filters (Commit 5 - Verdict gates):**
   - Add NUnit `[Category("Unit")]` / `[Category("NativeSmoke")]` / `[Category("Benchmarks")]`
     attributes to `DriverTests`, `WinAppDriverTests`, `DesktopSmokeTests`,
     `ScreenplayTests` and `BenchmarkTests`.
   - Add the `flaui UNAVAILABLE` negative case to `scripts/tests/Test-TrxEvidence.ps1`
     (`17 -> 18` cases).
   - Update `scripts/verify-ci.ps1` to run `Test-DependencyAudit.ps1`, enforce
     `Assert-BenchmarkSamples` for `flaui` (3 measured `PASS` rows), switch `--filter`
     expressions to `TestCategory=<name>` (and `FullyQualifiedName~TradeBlotter.Specs.Features.`),
     and update the framework count (`29 -> 35`) and total PASS line (`94 -> 100`).
   - Update `scripts/run-bdd.ps1` filter to `FullyQualifiedName~TradeBlotter.Specs.Features.`
     and `scripts/run-benchmarks.ps1` to check `$LASTEXITCODE` after `git status`.
7. **Reconcile documentation, backlog and records (Commit 6 - Docs and evidence):**
   - Update `README.md`, `docs/backlog.md` (v16), `src/TradeBlotter.Sut/README.md`,
     `docs/price-ticker-bdd.md`, `docs/winappdriver-parity.md`,
     `docs/order-placement-bdd.md`, `docs/project-contract.md`, `docs/windows-ci.md`,
     `docs/templates/implementation-plan.template.md`, and `CHANGELOG.md`.
   - Confirm historical walkthroughs and `.review/` files remain unmodified.
   - Run all local validation gates, link/placeholder/ASCII checks and `git diff --check`,
     write the immutable implementation log
     (`docs/implementation-logs/YYYY-MM-DD_tb-maint-01-licence-security-teardown-and-gates.md`)
     and walkthrough (`docs/walkthroughs/YYYY-MM-DD_tb-maint-01-licence-security-teardown-and-gates.md`).
8. **Publish PR and wait for owner merge:** Push branch, open one consolidated PR against
   `main`, verify all hosted GitHub Actions (`Windows desktop CI` desktop + winappdriver,
   and `Dependency audit` npm + nuget) pass cleanly on the exact PR head, and STOP for
   owner merge authority.
9. **Post-merge close-out (after owner merges):** Verify `main` CI green on the merge
   commit, append `## Outcome` to this plan and update `_index.md` via review, refresh
   portfolio root paired handover `v3` (`session-notes/`) + `manifest.json` (D2), and open
   the tiny follow-up `portfolio-prompts` PR syncing `registry.yml` line 399 to
   `--filter TestCategory=Unit`.

## Verification

### Mandatory failing negative controls (must fail before or under fault injection, then recover)

  - **Dependency-audit script controls (`scripts/tests/Test-DependencyAudit.ps1`):** Feed
    synthetic unpatched High/Critical npm JSON, unpatched High NuGet JSON, malformed JSON,
    empty stdout with non-zero exit code, expired policy exception and unmatched active
    exception -> every bad fixture must exit non-zero and name the stack/cause; clean
    fixtures must exit 0.
  - **FlaUI benchmark-sample gate control (`scripts/tests/Test-TrxEvidence.ps1`):** Feed a
    `samples.csv` containing `flaui` as `UNAVAILABLE` (plus `ranorex-mock` and `ranorex`)
    -> `Assert-BenchmarkSamples -Engine 'flaui' -Expected 3` must throw
    `flaui benchmark: expected 3 measured PASS samples, found 0`.
  - **Teardown and process-discovery unit controls:** Run the new `DriverTests` and
    `WinAppDriverTests` cases against the pre-fix logic (or verify each guard by fault
    injection) -> pre-fix `FindApplication` leaks `found` and fails immediately on a
    dying-process `Win32Exception` / `InvalidOperationException`, and pre-fix
    `NativeSession` throws `ArgumentException` on a disappeared PID; after the fix all
    controls pass.
  - **Live vulnerability regression control:** Confirm `scripts/invoke-dependency-audit.ps1`
    exits non-zero on pre-patch lockfile/assets and exits 0 after Commit 2 pins are applied.

### Local non-UI verification (Windows, .NET SDK 9.0.321, PowerShell 7)

  - `pwsh -NoProfile -File scripts/tests/Test-TrxEvidence.ps1` (expect 18/18 passed, exit 0).
  - `pwsh -NoProfile -File scripts/tests/Test-DependencyAudit.ps1` (expect all cases passed, exit 0).
  - `pwsh -NoProfile -File scripts/invoke-dependency-audit.ps1 -Stack npm -EvidenceRoot TestResults/local-audit/npm` (expect `status=pass`, exit 0, 0 critical/high).
  - `pwsh -NoProfile -File scripts/invoke-dependency-audit.ps1 -Stack nuget -EvidenceRoot TestResults/local-audit/nuget` (expect `status=pass`, exit 0, 0 vulnerabilities across all 10 projects).
  - All six non-UI Release commands in [docs/project-contract.md](../project-contract.md)
    (with updated `TestCategory=Unit` filter; expect 35/35 framework tests and 34/34
    Screenplay tests) plus `TradeBlotter.Benchmarks.Tests` (`--filter TestCategory=Benchmarks`,
    expect 20/20 passed).
  - Backward-compatibility check: run `TradeBlotter.Framework.Tests` with legacy
    `--filter FullyQualifiedName~DriverTests` to confirm all 35 framework unit tests still
    match until `registry.yml` is updated.
  - Documentation checks: `git diff --check`, relative Markdown link check across all
    edited files, unresolved placeholder scan across live non-template Markdown files, and
    verification that the two historical walkthroughs have zero diff.
  - Leave `TradeBlotter.Sut` and `TradeBlotter.Probe` stopped locally.

### Hosted CI authority (GitHub Actions on PR head and merged `main`)

  - **`Windows desktop CI` - `Build and verify WPF desktop`:** Executes `Test-TrxEvidence.ps1`
    (18/18), `Test-DependencyAudit.ps1`, 10 Release builds (0 warnings/0 errors), 5 TRX
    reports with exact counts (35 framework, 34 Screenplay, 10 BDD, 1 native smoke, 20
    benchmarks = 100 tests), zero remaining `TradeBlotter.Sut` processes, and 3 measured
    `flaui` `PASS` benchmark samples verified by `Assert-BenchmarkSamples`.
  - **`Windows desktop CI` - `WinAppDriver BDD parity`:** Installs refreshed
    `tools/winappdriver` lockfile via `npm ci --ignore-scripts`, provisions disposable
    WinAppDriver 1.2.1, passes 10/10 unchanged BDD scenarios, passes 3 measured
    `winappdriver` `PASS` benchmark samples, stops owned servers, and verifies zero
    remaining `TradeBlotter.Sut` processes.
  - **`Dependency audit` (`npm` and `nuget` jobs):** Both jobs pass on the PR head and
    upload non-empty audit evidence artefacts.
  - **Unavailable locally:** Interactive WPF desktop BDD (`TradeBlotter.Specs`), native
    smoke (`DesktopSmokeTests`), full `verify-ci.ps1` and WinAppDriver parity (require
    interactive desktop takeover and Developer Mode); hosted CI is their acceptance
    authority.

## Delivery

  - **Target repository:** `GBrooks1970/tradeblotter-wpf-screenplay` (`maint/tb-maint-01-licence-security-teardown-gates` -> one consolidated PR against `main`, keeping commits cleanly separated by concern: approval, licence, dependencies, weekly audit CI, teardown fixes, verdict gates, docs/logs).
  - **Merge authority:** Owner (Gary Brooks) explicitly authorises every merge after
    reviewing green hosted CI evidence. No autonomous merging.
  - **Follow-up in sibling repositories (separate PRs after `tradeblotter-wpf-screenplay` merges):**
    - `test-automation-portfolio` (root support repo): write paired handover `v3`
      (`session-notes/tradeblotter-wpf-screenplay_session-notes_v3_*.{md,html}`) per D2 and
      rebuild `session-notes/manifest.json` via `build-handover-manifest.py`.
    - `portfolio-prompts`: update `registry.yml` line 399 from
      `--filter FullyQualifiedName~DriverTests` to `--filter TestCategory=Unit`, regenerate
      `portfolio-prompts/README.md` via `render-registry.py`, and run `check-library.py`.
    - Local hygiene: set `main` upstream tracking (`git branch --set-upstream-to=origin/main main`)
      when fast-forwarding after merge so `workspace_preflight.py` reports no missing-upstream
      warning.

## Rollback

  - **Before merge:** Close or withdraw the draft/open PR and delete the topic branch;
    `main` remains untouched at `04b83d9`.
  - **After merge:** Revert the merge commit via a reviewed revert PR (`git revert -m 1 <merge-sha>`),
    or revert individual concern commits (for example, the `tools/winappdriver/package-lock.json`
    commit alone) if a single regression surfaces while retaining licence, teardown and
    documentation fixes.
  - **Recovery verification:** Re-run the six local non-UI Release gates, `Test-TrxEvidence.ps1`,
    and both hosted `Windows desktop CI` jobs on the revert PR to prove clean recovery, and
    preserve this plan's decision history rather than erasing it.

## Decisions put to the owner

### Inherited decisions already settled (XPS-01 v1 and 2026-12-14 interview A7)

  - **D1 (`XPS-01`):** One consolidated maintenance child plan and PR; explicit child-plan
    approval before coding; owner merges all PRs.
  - **D2 (`XPS-01`):** Selective handover refresh (`v3` paired handover in portfolio root
    after delivery).
  - **D3 (`XPS-01`):** Root `LICENSE` using MIT (`Copyright (c) 2026 Gary Brooks`).
  - **D6 (`XPS-01`):** Weekly scheduled dependency-audit workflow covering both npm and
    NuGet.
  - **A7.1:** Keep `OrderEntryDialog.xaml.cs` zero/negative limit price permissive as a
    documented pedagogical fixture defect.
  - **A7.2:** Preserve the two historical walkthroughs verbatim under immutability.
  - **A7.3:** Keep `TB-08B` parked pending licensed Ranorex SDK.

### Child-plan decisions for explicit owner confirmation on TB-MAINT-01 v1

| Decision | Options | Recommended | Owner's answer |
|---|---|---|---|
| **D-TB-1: Scoped exception and deferred structural refactors** | (a) Authorise `TB-MAINT-01 v1` as a bounded Tranche 1 maintenance exception covering the 6 workstreams above, deferring Risk 3 (`Abstractions`/`FlaUI` split) and Risks 6/7/9/11/12 while `TB-08B` stays parked; (b) Expand `TB-MAINT-01` to include the Risk 3 assembly split now. | **(a)** Keeps the parked-repo maintenance slice cohesive and low-risk; defers multi-project `.csproj` restructuring until `TB-08B` unparks. | Approved **(a)** on 2026-12-16 by Gary Brooks |
| **D-TB-2: npm moderate transitive floor under `appium 3.9.1`** | (a) Target 0 vulnerabilities across all severities (`appium 3.9.1`, `appium-windows-driver 6.3.1`, `ws 8.23.2` override and safe in-major overrides), requiring 0 critical and 0 high unconditionally; if any moderate-only override (such as `glob 13 -> 15`) breaks hosted WinAppDriver parity, drop that override and record a time-bounded policy exception under `blockAtOrAbove: "high"`; (b) Require 0 moderate advisories even if that blocks parity until upstream `appium-windows-driver` supports Appium 4. | **(a)** Guarantees 0 critical and 0 high while protecting the live 10/10 WinAppDriver parity gate. | Approved **(a)** on 2026-12-16 by Gary Brooks |
| **D-TB-3: NuGet `System.Text.Json 10.0.16` pin vs `Appium.WebDriver 9.1.0`** | (a) Keep `Appium.WebDriver 9.0.0` and add direct `<PackageReference Include="System.Text.Json" Version="10.0.16" />` in `TradeBlotter.Framework.WinAppDriver.csproj`; (b) Bump `Appium.WebDriver` to `9.1.0` alongside the direct `System.Text.Json 10.0.16` pin. | **(a)** `Appium.WebDriver 9.1.0` still depends on vulnerable `System.Text.Json 10.0.13`, so direct pinning to `10.0.16` is required either way; keeping `9.0.0` avoids unintended Selenium 4.50 drift. | Approved **(a)** on 2026-12-16 by Gary Brooks |
| **D-TB-4: Local vs hosted desktop verification** | (a) Run non-UI Release builds, unit tests, PowerShell negative controls and package audits locally on .NET 9.0.321, using hosted GitHub Actions as the acceptance authority for interactive WPF desktop and WinAppDriver parity; (b) Also run live WPF desktop suites locally. | **(a)** Matches `TB-CAND-01`/`TB-CAND-02` governance and avoids interactive desktop takeover or local Developer Mode requirements. | Approved **(a)** on 2026-12-16 by Gary Brooks |

  - **Implementation:** Agent executes on `maint/tb-maint-01-licence-security-teardown-and-gates`
    after explicit approval of `TB-MAINT-01 v1` is recorded and committed.
  - **Publication and merges:** Agent opens PRs; owner (Gary Brooks) decides every merge.

## Owner authorisation

Approved on 2026-12-16 by Gary Brooks (project owner):

> Approve REVIEWS-INDEX-RULE v1 and all 7 Tranche 1 child plans

  - **Scope:** `TB-MAINT-01 v1` as written, with `D-TB-1 (a)` through `D-TB-4 (a)` and inherited decisions `D1`, `D2`, `D3`, `D6`, `A7.1`, `A7.2` and `A7.3`. `TB-08B` and the project remain parked after delivery.
  - **Merge authority:** Owner (`Gary Brooks`). Agent opens the PR and verifies green hosted CI; owner decides every merge.

### Owner addendum (2026-12-16)

During dependency remediation, `appium-windows-driver@6.3.1` (the final release, now deprecated upstream in favour of `appium-wincore-driver`) was found to ship `bundleDependencies` containing `shell-quote@1.10.0` (`GHSA-pqg4-j6r4-53mv`, critical) and `follow-redirects@1.16.1` (`GHSA-mrwp-f3q8-3g9p`, high) inside its published tarball (`inBundle: true`), which npm `overrides` cannot replace. All 28 non-bundled npm advisories and both NuGet advisories were remediated to zero. On 2026-12-16, Gary Brooks authorised the following addendum:

> A1: (Recommended) Approve 14-day policy exceptions (expires 2026-12-29) for the 2 bundled advisories inside deprecated loopback-only appium-windows-driver@6.3.1 (still blocking all non-bundled npm and NuGet advisories), log follow-up TB-07B to migrate/retire appium-windows-driver, and complete the TB-MAINT-01 PR now

## Outcome

Delivered and verified on 2026-12-21:

  - **Merged PR:** [PR #23](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/pull/23) merged to `main` by owner Gary Brooks at `a528f4c0a28a66e49e56309d6b3a354e26d3435f` (`a528f4c`).
  - **Exact-merge `main` CI:** `Windows desktop CI` run [`50840724682`](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/50840724682) passed (`Build and verify WPF desktop: success`, `WinAppDriver BDD parity: success`).
  - **Verification counts:** `100` default gate tests (`35` framework unit, `34` screenplay unit, `10` FlaUI BDD, `1` desktop smoke, `20` benchmark) + `10` WinAppDriver BDD parity scenarios + `18` `Test-TrxEvidence.ps1` negative controls; `0` NuGet advisories; `0` non-bundled npm advisories; root MIT `LICENSE` added; weekly `.github/workflows/dependency-audit.yml` added.
  - **Approved addendum `A1` and remaining follow-up:** Two 14-day policy exceptions (`expiresOn: 2026-12-29`) remain active in `.github/dependency-audit-policy.json` for upstream-deprecated `appium-windows-driver@6.3.1` bundled advisories (`GHSA-pqg4-j6r4-53mv`, `GHSA-mrwp-f3q8-3g9p`), tracked by open item `TB-07B`. `TB-08B` remains parked pending a licensed Ranorex SDK.
  - **Delivery records:** [`docs/implementation-logs/2026-12-16_tb-maint-01-licence-security-teardown-and-gates.md`](../implementation-logs/2026-12-16_tb-maint-01-licence-security-teardown-and-gates.md) and paired portfolio handover `v3` in `test-automation-portfolio/session-notes/`.
