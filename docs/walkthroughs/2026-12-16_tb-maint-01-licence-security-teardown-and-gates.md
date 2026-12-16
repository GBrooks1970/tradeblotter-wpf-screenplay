# Walkthrough — TB-MAINT-01: MIT licence, security advisories, weekly audit, teardown races and verdict gates

## Executive Summary

Delivered the owner-approved Tranche 1 maintenance slice [TB-MAINT-01 v1](../implementation-plans/2026-12-15_tb-maint-01-licence-security-teardown-and-gates.md) (approved 2026-12-16 with owner addendum `A1`) on branch `maint/tb-maint-01-licence-security-teardown-and-gates` from `main` `04b83d9`. The repository now declares an MIT `LICENSE`, has zero NuGet vulnerabilities across all ten `.NET` projects, eliminates all 28 non-bundled npm advisories in `tools/winappdriver` (with two owner-approved 14-day policy exceptions expiring `2026-12-29` for upstream-deprecated bundled packages tracked in `TB-07B`), runs a weekly scheduled dependency audit with Node 24-compatible SHA-pinned Actions, fixes the FlaUI/WinAppDriver teardown and `Win32Exception (ERROR_PARTIAL_COPY)` process-discovery races, enforces FlaUI benchmark sample counts and explicit NUnit `TestCategory` filters, and reconciles all live documentation and Backlog v16 while keeping `TB-08B` parked.

## 1. Changes Implemented

### Licence and third-party boundaries (`27f9872`)
- Added root MIT `LICENSE` (`Copyright (c) 2026 Gary Brooks`) and `## Licence` in `README.md` distinguishing repo source from Microsoft WinAppDriver 1.2.1 and commercial Ranorex SDKs.

### Security remediation (`add15fc`)
- **NuGet:** Added direct `<PackageReference Include="System.Text.Json" Version="10.0.16" />` in `src/TradeBlotter.Framework.WinAppDriver/TradeBlotter.Framework.WinAppDriver.csproj`, eliminating `GHSA-jhxf-6qff-p2jg` and `GHSA-mr7c-36pq-2g89` across all five affected projects while keeping `Appium.WebDriver 9.0.0`.
- **npm (`tools/winappdriver`):** Upgraded `appium` (`3.7.0 -> 3.9.1`) and `appium-windows-driver` (`6.3.0 -> 6.3.1`), removed superseded `morgan 1.12.0`, and added 7 targeted overrides (`fast-uri`, `follow-redirects`, `glob`, `minimatch`, `semver`, `shell-quote`, `ws`). Verified local `npm ci --ignore-scripts` and Appium 3.9.1 local driver registration (`windows@6.3.1`).

### Weekly dependency audit and Node 24 Actions (`c9dcdd9`)
- Created `.github/dependency-audit-policy.json`, `scripts/DependencyAudit.psm1`, `scripts/invoke-dependency-audit.ps1`, `scripts/tests/Test-DependencyAudit.ps1` (16 negative controls), and `.github/workflows/dependency-audit.yml` (weekly Monday 06:00 UTC + `workflow_dispatch` + scoped `pull_request`, `contents: read`).
- Upgraded `.github/workflows/ci.yml` to verified Node 24-compatible commit SHAs (`actions/checkout` v7, `actions/setup-dotnet` v6, `actions/setup-node` v7, `actions/upload-artifact` v7) and added uniform `DOTNET_*` env vars to the `winappdriver` job.

### Teardown and process-discovery reliability (`d666b68`)
- Hardened `DesktopSession.Stop()` (`driver` cleared before PID lookup, `TryGetProcessById`, `try/finally` disposal), `NativeSession.TerminateProcess()` (TOCTOU `ArgumentException`/`InvalidOperationException` handling), `WinAppDriverAdapter.FindMatchingProcess<T>()` (guaranteed handle disposal in `finally`, exited-candidate skipping, bounded `ERROR_PARTIAL_COPY` = 299 retry), and `scripts/run-bdd.ps1` (post-run `TradeBlotter.Sut` orphan check).
- Added 6 deterministic unit tests (`DriverTests` +2, `WinAppDriverTests` +4), proven failing `29 passed / 6 failed` against pre-fix behaviour before passing `35/35`.

### Verdict-gate hardening and category filters (`2a67aa7`)
- Added NUnit `[Category("Unit")]`, `[Category("NativeSmoke")]` (with `[Explicit]` on class + category on method), and `[Category("Benchmarks")]`.
- Added the 18th negative control (`flaui UNAVAILABLE`) to `scripts/tests/Test-TrxEvidence.ps1`, wired `Test-DependencyAudit.ps1` and `Assert-BenchmarkSamples -Engine 'flaui' -Expected 3` into `scripts/verify-ci.ps1` (`94 -> 100` tests), tightened `run-bdd.ps1` to `FullyQualifiedName~TradeBlotter.Specs.Features.`, and added a `$LASTEXITCODE` guard after `git status` in `scripts/run-benchmarks.ps1`.

### Documentation and backlog reconciliation
- Updated `README.md`, `docs/backlog.md` (v16: `TB-MAINT-01` complete, `TB-07B` opened, A7.1 `RECORDED`), `src/TradeBlotter.Sut/README.md`, `docs/price-ticker-bdd.md`, `docs/winappdriver-parity.md`, `docs/order-placement-bdd.md`, `docs/project-contract.md`, `docs/windows-ci.md`, `docs/templates/implementation-plan.template.md`, `CHANGELOG.md`, and the immutable [implementation log](../implementation-logs/2026-12-16_tb-maint-01-licence-security-teardown-and-gates.md).

## 2. Local Verification Evidence (.NET SDK 9.0.321, PowerShell 7.6.11, Node v24.18.0)

| Check | Pre-fix / Control | Post-fix |
|---|---|---|
| `scripts/tests/Test-TrxEvidence.ps1` | 17/17 | **18/18 passed** (exit 0) |
| `scripts/tests/Test-DependencyAudit.ps1` | Caught 2 real PowerShell unrolling bugs (`13/16`, `12/16`) | **16/16 passed** (exit 0) |
| `invoke-dependency-audit.ps1 -Stack npm` | Exit 1 (`31` findings / `14` blocking); expiry control (`2026-12-30`) fails closed | Exit 0 (`status=excepted`, `3` bundled findings / `0` unexcepted) |
| `invoke-dependency-audit.ps1 -Stack nuget` | Exit 1 (`2` High on `System.Text.Json 10.0.11`) | Exit 0 (`status=pass`, `0` findings across 10 projects) |
| Six non-UI Release contract commands | — | 0 warnings / 0 errors; Framework **35/35** (`TestCategory=Unit` & legacy `FullyQualifiedName~DriverTests`), Screenplay **34/34** |
| `TradeBlotter.Benchmarks.Tests` (`TestCategory=Benchmarks`) | — | **20/20 passed** |
| Pre-fix teardown & process-discovery unit tests | **29 passed, 6 failed** (exit 1) | **35/35 passed** (exit 0) |
| Immutable files (`2026-09-19`/`2026-09-20` walkthroughs, `.review/`, `OrderEntryDialog.xaml.cs`, `.feature`) | — | **0 lines changed** |

Hosted GitHub Actions (`Windows desktop CI` desktop + winappdriver, and `Dependency audit` npm + nuget) serve as acceptance authority for interactive WPF desktop, native smoke, and WinAppDriver parity.

## 3. Out of Scope / Preserved Boundaries

- `TB-08B` (native Ranorex SDK adapter and three-driver benchmark) stays `BLOCKED` and parked.
- `src/TradeBlotter.Sut/OrderEntryDialog.xaml.cs` (A7.1), the two historical walkthroughs (A7.2), `.review/`, and all ten Reqnroll `.feature` files remain completely untouched.
