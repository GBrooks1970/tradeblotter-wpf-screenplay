<!--
  AUDIENCE: Engineers and AI agents reviewing development session history.
  PURPOSE:  Record what was built, what was decided, what broke, and what was learned
            during a development session. Immutable once written — append only.
  LOCATION: docs/implementation-logs/2026-12-16_tb-maint-01-licence-security-teardown-and-gates.md
  TEMPLATE: docs/templates/implementation-log.template.md
-->

# TB-MAINT-01: MIT Licence, Security Advisories, Weekly Audit, Teardown Races and Verdict Gates — 2026-12-16

## Session Summary

Implemented the owner-approved Tranche 1 maintenance plan [TB-MAINT-01 v1](../implementation-plans/2026-12-15_tb-maint-01-licence-security-teardown-and-gates.md) (approved 2026-12-16 by Gary Brooks, decisions `D-TB-1 (a)` through `D-TB-4 (a)`, plus owner addendum `A1` on 2026-12-16) on branch `maint/tb-maint-01-licence-security-teardown-and-gates` from `main` `04b83d9`. Added the root MIT `LICENSE`, remediated all NuGet and non-bundled npm security advisories, added the weekly scheduled dependency-audit workflow with Node 24-compatible SHA-pinned GitHub Actions, eliminated the process-teardown and process-discovery race conditions (with 6 new unit tests proven red before the fix), tightened verdict gates and NUnit category selectors, and reconciled documentation and Backlog v16 while keeping `TB-08B` parked.

---

## Objectives

1. ✅ Record owner approval of `TB-MAINT-01 v1` and open Backlog v16 before any code or dependency edit (`cf9c136`), then transition the plan to `in-progress` (`e1c12b0`).
2. ✅ Add root MIT `LICENSE` (`Copyright (c) 2026 Gary Brooks`) and third-party boundary notice in `README.md` (`27f9872`).
3. ✅ Remediate the 2 High transitive NuGet advisories (`System.Text.Json 10.0.11 -> 10.0.16`, 0 NuGet vulnerabilities across all 10 projects) and all 28 non-bundled npm advisories in `tools/winappdriver` (`appium 3.9.1`, `appium-windows-driver 6.3.1`, 7 targeted overrides) (`add15fc`), recording owner-approved 14-day policy exceptions (expiring `2026-12-29`) for the 2 upstream-deprecated bundled advisories and logging follow-up `TB-07B`.
4. ✅ Add the weekly scheduled `.github/workflows/dependency-audit.yml` workflow, fail-closed `scripts/DependencyAudit.psm1`, `scripts/invoke-dependency-audit.ps1`, 16 negative controls in `scripts/tests/Test-DependencyAudit.ps1`, and Node 24-compatible SHA-pinned GitHub Actions across both workflows (`c9dcdd9`).
5. ✅ Fix teardown and process-discovery race conditions in `DesktopSession.cs`, `NativeSession.cs`, `WinAppDriverAdapter.cs` (handle-leak fix and bounded `ERROR_PARTIAL_COPY` = 299 retry) and `scripts/run-bdd.ps1` orphan check, backed by 6 new unit tests proven failing before the fixes (`d666b68`).
6. ✅ Enforce `Assert-BenchmarkSamples` for `flaui` in `scripts/verify-ci.ps1`, add the 18th `flaui UNAVAILABLE` negative control to `scripts/tests/Test-TrxEvidence.ps1`, wire `Test-DependencyAudit.ps1` into `verify-ci.ps1`, switch test selectors to explicit NUnit `TestCategory` traits, and guard `$LASTEXITCODE` after `git status` in `scripts/run-benchmarks.ps1` (`2a67aa7`).
7. ✅ Reconcile live documentation, Backlog v16 (including `TB-07B` and `RECORDED` A7.1 note), `CHANGELOG.md`, and author this log and walkthrough while preserving immutable historical walkthroughs, `.review/`, `OrderEntryDialog.xaml.cs` and `.feature` files verbatim.
8. ⏸️ Interactive WPF desktop BDD (`TradeBlotter.Specs`), native smoke (`DesktopSmokeTests`), full `verify-ci.ps1` and WinAppDriver parity remain verified by hosted GitHub Actions CI per `D-TB-4 (a)`.

---

## Test Results

### Must-fail negative controls (before fix / under fault injection)

| Control | Pre-fix / Fault-injected result | Post-fix / Recovery result |
|---|---|---|
| Live pre-patch `invoke-dependency-audit.ps1 -Stack npm` | Exit `1` (`status=fail`, `findings=31`, `blocking=14`, `unexcepted=14`) | Exit `0` (`status=excepted`, `findings=3`, `blocking=2` bundled EOL exceptions expiring `2026-12-29`, `unexcepted=0`) |
| Live pre-patch `invoke-dependency-audit.ps1 -Stack nuget` | Exit `1` (`status=fail`, `findings=2`, `blocking=2`: `GHSA-jhxf-6qff-p2jg` and `GHSA-mr7c-36pq-2g89` on `System.Text.Json 10.0.11`) | Exit `0` (`status=pass`, `findings=0`, `blocking=0`, `unexcepted=0` across all 10 `.csproj` files) |
| Real policy expiry check (`Test-DependencyAuditReport -AsOfDate 2026-12-30`) | `status=fail`, `unexcepted=2`, `Exception 1 expired on 2026-12-29 \| Exception 2 expired on 2026-12-29` | Proves both exceptions fail closed after `2026-12-29` |
| `scripts/tests/Test-DependencyAudit.ps1` initial module bugs | Caught two PowerShell pipeline array-unrolling bugs (`13/16` then `12/16`, exit `1`) | **16/16 passed**, exit `0` |
| Pre-fix teardown & process-discovery tests (`DriverTests` + `WinAppDriverTests`) | **29 passed, 6 failed** (exit `1`): `ArgumentException` & `InvalidOperationException` in `NativeSession`, `InvalidOperationException` & `Win32Exception (299)` & handle leaks in `WinAppDriverAdapter` | **35/35 passed**, exit `0` (249 ms) |
| `TestCategory=NativeSmoke` `[Explicit]` probe (unset `TRADEBLOTTER_SUT`) | Initially **Skipped** when `[Explicit]` was on method and `[Category]` only on class; caught before CI push | Moving `[Explicit]` to class + `[Category("NativeSmoke")]` on method caused `--filter TestCategory=NativeSmoke` to **execute** (failed on null path as expected) while unfiltered `dotnet test` skipped it and passed `35/35` |

### Post-fix local verification (Windows, .NET SDK 9.0.321, PowerShell 7.6.11, Node v24.18.0)

| Stack | Suite / Check | Before | After | Status |
|---|---|---|---|---|
| PowerShell | `scripts/tests/Test-TrxEvidence.ps1` | 17/17 | 18/18 | ✅ PASS |
| PowerShell | `scripts/tests/Test-DependencyAudit.ps1` | — | 16/16 | ✅ PASS |
| npm | `invoke-dependency-audit.ps1 -Stack npm` | FAIL (31 findings / 14 blocking) | `status=excepted` (3 bundled findings / 0 unexcepted) | ✅ PASS (exit 0) |
| NuGet | `invoke-dependency-audit.ps1 -Stack nuget` | FAIL (2 High on `System.Text.Json 10.0.11`) | `status=pass` (0 findings across 10 projects) | ✅ PASS (exit 0) |
| .NET 9 Release | `TradeBlotter.Sut`, `TradeBlotter.Probe`, `TradeBlotter.Framework`, `TradeBlotter.Screenplay`, `TradeBlotter.Specs` builds | 0 warnings / 0 errors | 0 warnings / 0 errors | ✅ PASS |
| .NET 9 Release | `TradeBlotter.Framework.Tests` (`TestCategory=Unit`) | 29/29 | 35/35 (249 ms) | ✅ PASS |
| .NET 9 Release | `TradeBlotter.Framework.Tests` (legacy `FullyQualifiedName~DriverTests`) | 29/29 | 35/35 (271 ms) | ✅ PASS |
| .NET 9 Release | `TradeBlotter.Screenplay.Tests` (`TestCategory=Unit`) | 34/34 | 34/34 (72 ms) | ✅ PASS |
| .NET 9 Release | `TradeBlotter.Benchmarks.Tests` (`TestCategory=Benchmarks`) | 20/20 | 20/20 (83 ms) | ✅ PASS |
| Appium CLI | `npm ci --ignore-scripts` + `driver install --source=local` (temp `APPIUM_HOME`) | — | Appium `3.9.1`, `windows@6.3.1` registered | ✅ PASS (exit 0) |

---

## Changes Implemented

### 1. Approval, backlog opening and MIT licence (`cf9c136`, `e1c12b0`, `27f9872`)

**Files changed:**
- `docs/implementation-plans/2026-12-15_tb-maint-01-licence-security-teardown-and-gates.md` — recorded verbatim owner approval and answers `D-TB-1 (a)`..`D-TB-4 (a)`, transitioned to `in-progress`, and appended owner addendum `A1`.
- `docs/implementation-plans/_index.md` — updated `TB-MAINT-01` decision and delivery columns (`version: 8`).
- `LICENSE` — added standard MIT License (`Copyright (c) 2026 Gary Brooks`).
- `README.md` — added `## Licence` section clarifying third-party boundaries (Microsoft WinAppDriver 1.2.1 and commercial Ranorex SDK).

### 2. NuGet and npm dependency remediation (`add15fc`)

**Files changed:**
- `src/TradeBlotter.Framework.WinAppDriver/TradeBlotter.Framework.WinAppDriver.csproj` — added direct `<PackageReference Include="System.Text.Json" Version="10.0.16" />` (remediating `GHSA-jhxf-6qff-p2jg` and `GHSA-mr7c-36pq-2g89` across all 5 affected projects) and `<InternalsVisibleTo Include="TradeBlotter.Framework.Tests" />`.
- `tools/winappdriver/package.json` & `tools/winappdriver/package-lock.json` — upgraded `appium` `3.7.0 -> 3.9.1`, `appium-windows-driver` `6.3.0 -> 6.3.1`, removed superseded `morgan 1.12.0`, added 7 targeted overrides (`fast-uri 3.1.9`, `follow-redirects 1.16.3`, `glob 15.0.5`, `minimatch 11.0.13`, `semver 7.8.6`, `shell-quote 1.12.0`, `ws 8.23.2`), eliminating all 28 non-bundled advisories.

### 3. Weekly dependency-audit pipeline and Node 24 action pins (`c9dcdd9`)

**Files changed:**
- `.github/dependency-audit-policy.json` — `schemaVersion: 1`, `blockAtOrAbove: "high"`, `maximumExceptionDays: 14`, plus the two owner-approved 14-day exceptions (`GHSA-pqg4-j6r4-53mv` on `shell-quote`, `GHSA-mrwp-f3q8-3g9p` on `follow-redirects`, expiring `2026-12-29`).
- `scripts/DependencyAudit.psm1` — strict-mode fail-closed evaluator (`Test-DependencyAuditReport`) for npm and multi-project NuGet JSON reports, resolving relative paths via `$ExecutionContext.SessionState.Path`.
- `scripts/invoke-dependency-audit.ps1` — runs `npm audit --package-lock-only --json` or restores/audits all 10 `.csproj` files via `dotnet list ... --vulnerable --include-transitive --format json`.
- `scripts/tests/Test-DependencyAudit.ps1` — 16 standalone PowerShell negative-control tests.
- `.github/workflows/dependency-audit.yml` — weekly Monday 06:00 UTC + `workflow_dispatch` + path-scoped `pull_request` audit workflow (`contents: read`, `windows-latest`, `npm` and `nuget` matrix).
- `.github/workflows/ci.yml` — upgraded `actions/checkout`, `actions/setup-dotnet`, `actions/setup-node` and `actions/upload-artifact` to verified Node 24-compatible commit SHAs and added uniform `DOTNET_*` env vars to the `winappdriver` job.

### 4. Teardown and process-discovery race fixes (`d666b68`)

**Files changed:**
- `tests/TradeBlotter.Specs/Support/DesktopSession.cs` — captured and nulled `driver` before PID lookup, added `TryGetProcessById` catching `ArgumentException`, and ensured `owned.Dispose()` runs inside `try` before process-exit assertion in `finally`.
- `src/TradeBlotter.Framework/FlaUI/NativeSession.cs` — extracted `internal static TerminateProcess` handling concurrent process exit (`ArgumentException` / `InvalidOperationException`) while preserving `TimeoutException` when a live process refuses to exit.
- `src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs` — extracted `internal static FindMatchingProcess<T>` disposing every non-returned candidate handle in `finally` (eliminating handle leaks on inspection/ambiguity errors), skipping exited candidates, and retrying transient `Win32Exception` (`ERROR_PARTIAL_COPY` = 299) within a 2-second / 50 ms bounded budget before failing closed.
- `scripts/run-bdd.ps1` — added post-run `TradeBlotter.Sut` orphan check inside `finally`.
- `tests/TradeBlotter.Framework.Tests/DriverTests.cs` & `WinAppDriverTests.cs` — added 6 deterministic unit tests covering all TOCTOU, retry, handle-disposal and ambiguity paths.

### 5. Residual verdict-gate hardening and NUnit category filters (`2a67aa7`)

**Files changed:**
- `tests/TradeBlotter.Framework.Tests/DriverTests.cs`, `WinAppDriverTests.cs`, `DesktopSmokeTests.cs`, `tests/TradeBlotter.Screenplay.Tests/ScreenplayTests.cs`, `tests/TradeBlotter.Benchmarks.Tests/BenchmarkTests.cs` — added explicit NUnit `[Category("Unit")]`, `[Category("NativeSmoke")]` (with `[Explicit]` on class + category on method) and `[Category("Benchmarks")]` traits.
- `scripts/tests/Test-TrxEvidence.ps1` — added 18th case proving `Assert-BenchmarkSamples` rejects a `flaui UNAVAILABLE` row.
- `scripts/verify-ci.ps1` — wired `Test-DependencyAudit.ps1` before builds, enforced `Assert-BenchmarkSamples -Engine 'flaui' -Expected 3`, switched suite selectors to `TestCategory=` (and `FullyQualifiedName~TradeBlotter.Specs.Features.`), and updated framework (`35`) and total (`100`) gate expectations.
- `scripts/run-bdd.ps1` — tightened BDD selector to `FullyQualifiedName~TradeBlotter.Specs.Features.`.
- `scripts/run-benchmarks.ps1` — added `$LASTEXITCODE -ne 0` guard after `git status --porcelain`.

---

## Technical Decisions

| Decision | Rationale | Alternatives rejected |
|---|---|---|
| Owner addendum `A1`: 14-day policy exceptions (`2026-12-16`..`2026-12-29`) for 2 bundled advisories in `appium-windows-driver@6.3.1` + follow-up `TB-07B` | `appium-windows-driver@6.3.1` is deprecated upstream and physically bundles `shell-quote@1.10.0` and `follow-redirects@1.16.1` (`inBundle: true`); older 5.x/6.x versions ship `npm-shrinkwrap.json` with 8 vulnerabilities; switching to `appium-wincore-driver` replaces WinAppDriver 1.2.1 entirely. | Silently relaxing audit policy or rewriting TB-07 inside `TB-MAINT-01 v1`. |
| Move `[Explicit]` to `DesktopSmokeTests` class alongside `[Category("NativeSmoke")]` on both class and method | Probing `--filter TestCategory=NativeSmoke` locally proved NUnit3TestAdapter 5.0.0 skipped the test when `[Explicit]` sat on the method while `[Category]` sat only on the class. | Leaving `[Explicit]` on the method (would fail hosted CI `native.trx` with 0 executed). |
| Keep new framework unit tests inside `DriverTests` and `WinAppDriverTests` | Preserves 35/35 compatibility with `portfolio-prompts/registry.yml`'s legacy `--filter FullyQualifiedName~DriverTests` until a follow-up `portfolio-prompts` PR updates it to `TestCategory=Unit`. | Creating a separate test class name that would be missed by the legacy filter. |

---

## Documentation Updates

- `README.md` — Backlog v16 reference, `## Licence`, 100-test gate summary, weekly dependency-audit workflow link.
- `docs/backlog.md` — Version 16: `TB-MAINT-01` complete, `TB-07B` opened (`READY TO START`), `RECORDED` A7.1 boundary note, `WPF code-behind` fix, Risk #4 title qualification, standalone-safe GitHub URLs.
- `src/TradeBlotter.Sut/README.md` — explicit pedagogical fixture defect note for zero/negative limit prices (A7.1).
- `docs/price-ticker-bdd.md` — labelled 61 tests as historical TB-06 baseline referencing `docs/project-contract.md`.
- `docs/winappdriver-parity.md` — refreshed Mermaid/prose versions (`Appium 3.9.1 / Windows driver 6.3.1`), pin/audit/exception policy, orphan check, and historical TB-07 baseline label.
- `docs/order-placement-bdd.md` — documented `TRADEBLOTTER_DRIVER` selection (`flaui` default or `winappdriver`).
- `docs/project-contract.md`, `docs/windows-ci.md`, `docs/templates/implementation-plan.template.md` — aligned counts (`35` framework / `100` total), `TestCategory` filters, `Test-DependencyAudit.ps1`, FlaUI benchmark sample guard and weekly audit workflow.
- `CHANGELOG.md` — added `TB-MAINT-01` entry under `Unreleased`.
- `docs/walkthroughs/2026-12-16_tb-maint-01-licence-security-teardown-and-gates.md` — durable batch walkthrough.

---

## Lessons Learned

- Always verify `npm` package tarballs for `bundleDependencies` (`inBundle: true`) and `_hasShrinkwrap: true` when planning transitive override remediation: overrides cannot mutate bundled files inside an upstream tarball.
- Always probe NUnit `[Explicit]` + `--filter TestCategory=...` behaviour locally (even via a non-UI precondition check) before pushing to CI; attribute placement across class vs method directly determines whether NUnit runs or skips an `[Explicit]` test.
- In PowerShell modules under `Set-StrictMode -Version Latest`, wrap enumerable return values with the unary comma operator (`,$prop.Value`) so empty JSON arrays (`[]`) are not unrolled to `$null`, and resolve relative paths with `$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath` before passing them to `[IO.File]::ReadAllText`.

---

## Recommendations / Next Steps

- [ ] Owner (`Gary Brooks`): review green hosted CI on the `TB-MAINT-01` PR and authorise merge.
- [ ] Post-merge: update `TB-MAINT-01` plan `## Outcome` & `_index.md`, refresh portfolio root paired handover `v3`, and open the follow-up `portfolio-prompts` PR syncing `registry.yml` line 399 to `--filter TestCategory=Unit`.
- [ ] Schedule `TB-07B` before `2026-12-29` to migrate off or retire deprecated `appium-windows-driver` before the two 14-day policy exceptions expire.

---

*Session logged: 2026-12-16. Author: Antigravity (TB-MAINT-01 Tranche 1 implementation agent).*
