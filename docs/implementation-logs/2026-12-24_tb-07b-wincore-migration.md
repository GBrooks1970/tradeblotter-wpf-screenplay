<!--
  AUDIENCE: Engineers and AI agents reviewing development session history.
  PURPOSE:  Record what was built, what was decided, what broke, and what was learned
            during a development session. Immutable once written: append only.
  LOCATION: docs/implementation-logs/2026-12-24_tb-07b-wincore-migration.md
  TEMPLATE: docs/templates/implementation-log.template.md
-->

# TB-07B: second driver lane moved to Appium WinCore, 2026-12-24

## Session Summary

The optional second driver lane moved from the deprecated `appium-windows-driver` and Microsoft
WinAppDriver 1.2.1 to `appium-wincore-driver` 6.2.5 on Appium 4.1.0, under owner-approved
[plan v1](../implementation-plans/2026-12-24_tb-07b-wincore-migration.md). The ten shared scenarios pass unchanged on hosted
Windows. The dependency audit passes with no exceptions. Merged in
[PR #25](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/pull/25) at `852f5c1`.

## Objectives

1. Complete: remove the deprecated driver, both audit exceptions and all seven npm overrides.
2. Complete: keep ten of ten scenarios passing on two engines with no change to the tests.
3. Complete: prove that the audit, the driver option and the combo-box check can fail.
4. Complete: update the live documents and leave the historical records as written.

## Test Results

| Check | Before (`ce6f62c`) | After (`852f5c1`) | Status |
|---|---|---|---|
| npm audit | Exit 1: 5 findings, 1 unexcepted | 0 findings, 0 exceptions | PASS |
| NuGet audit | 0 findings | 0 findings | PASS |
| Framework tests | 35/35 | 33/33 | PASS |
| Screenplay, BDD, native, benchmark tests | 34, 10, 1, 20 | 34, 10, 1, 20 | PASS |
| Default gate total | 100 | 98 | PASS |
| Second lane BDD | 10/10 on WinAppDriver | 10/10 on WinCore, 3 measured samples | PASS |

The framework suite lost four cases for the removed second endpoint and gained two for the session
options.

| Hosted run | Commit | Result |
|---|---|---|
| [51658396798](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51658396798) | `d57522e` | WinCore failed 0 of 10 |
| [51658926255](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51658926255) | `d27c692` | Passed |
| [51659493339](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51659493339) | `699176c` | Deliberate wrong option: WinCore failed with 6 of 10 passing |
| [51660079418](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51660079418) | `739ca3a` | Passed: final pull request commit |
| [51661343412](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51661343412) | `852f5c1` | Passed: `main` after the merge |
| [51661349524](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51661349524) | `852f5c1` | Dependency audit on `main` passed |

Other controls: the old lockfile with no exceptions exits 1 with three unexcepted findings, and the
old `winappdriver` name is rejected by both the BDD script and the benchmark command.

## Changes Implemented

- `tools/wincore/`: new pins and lockfile, replacing `tools/winappdriver/`.
- `.github/dependency-audit-policy.json`: `exceptions` is empty.
- `src/TradeBlotter.Framework.WinCore/`: renamed project and adapter. No `wadUrl` and no second
  endpoint.
- `scripts/run-bdd.ps1`, `scripts/run-benchmarks.ps1`, `.github/workflows/ci.yml`: the driver is
  `wincore`, with one owned loopback server.
- `scripts/setup-winappdriver-ci.ps1`: removed.

## Technical Decisions

| Decision | Rationale | Alternatives rejected |
|---|---|---|
| Migrate instead of retiring the lane (DR-002) | Keeps the proof that the tests run on two engines | Retire the lane, or extend the exceptions |
| Switch only to windows owned by the SUT process | WinCore lists every titled window on the desktop | Searching every window by title |
| Limit XPath results to the control view | WinCore searches the raw tree; FlaUI returns the control view | Changing the shared cell query |
| Confirm the combo box by its reported selected text | It reads the UI Automation selection and works after the list closes | `SelectionItem.IsSelected`, `Value` |

## Documentation Updates

- New `docs/wincore-parity.md`. `docs/winappdriver-parity.md` is now a short pointer.
- `README.md`, `CHANGELOG.md`, `DECISION_REGISTER.md`, ADR 0001 (dated addendum), project contract,
  Windows CI, benchmark harness, order-placement BDD, plan template, backlog and plan index.

## Lessons Learned

- Two engines built on UI Automation can still show different trees. The raw view adds a row header
  and a details presenter to every WPF grid row.
- Reading the driver's source before coding found the window-ownership problem. The captured UI tree
  from the failed run explained the row problem without a second diagnostic run.
- A deliberate wrong selection is the useful control for a combo box. A typed value can look right
  when nothing was selected.
- WinCore also bundles dependencies, so a future advisory inside it needs a newer WinCore release.

## Recommendations / Next Steps

- `TB-08B` stays blocked on a licensed Ranorex SDK.
- No further work is needed for `TB-07B`.

*Session logged: 2026-12-24. Author: Claude Opus 5.6, for Gary Brooks.*
