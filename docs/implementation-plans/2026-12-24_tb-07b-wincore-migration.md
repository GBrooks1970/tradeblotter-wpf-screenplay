---
version: 1
created: 2026-12-24T19:53Z
updated: 2026-12-24T20:31Z
project: tradeblotter-wpf-screenplay
type: implementation-plan
item: TB-07B
status: approved
approved: 2026-12-24
approved-by: Gary Brooks
merge-authority: owner, separately for each merge
delivered: "2026-12-24"
language: en-GB
---

# TB-07B: move the second driver lane to Appium WinCore

Read the [workflow](../../README.md#development-workflow) and [backlog](../backlog.md).

## Goal and evidence

**Goal.** Replace the deprecated `appium-windows-driver` and Microsoft WinAppDriver 1.2.1 with
`appium-wincore-driver`, and keep the proof that the same ten BDD scenarios pass on two engines.

**Direction.** The owner chose migration over retiring the lane on 2026-12-24 ("Migrate to WinCore").
That sets the direction only. This plan still needs its own approval.

**Observed on `main` at `ce6f62c`, 2026-12-24**

  - The npm dependency audit already fails: `scripts/invoke-dependency-audit.ps1 -Stack npm` exits 1
    with one unexcepted blocking finding, `GHSA-6746-99mh-37fc` (`axios`, high, published
    2026-12-22). NuGet passes with no findings.
  - One affected `axios` copy is bundled inside `appium-windows-driver@6.3.1`, where npm overrides
    cannot reach it. The same is true of the two copies already excepted (`shell-quote`, critical;
    `follow-redirects`, high).
  - Those two exceptions are last valid on 2026-12-29. The next scheduled audit is Monday
    2026-12-28 at 06:00 UTC, and it will fail unless this work has merged.
  - A trial lockfile with `appium@4.1.0` and `appium-wincore-driver@6.2.5` has 0 npm vulnerabilities
    at every severity, with no overrides.
  - Appium 3.9.1 with WinCore 3.3.2 is not clean: 10 high findings before overrides.
  - `main` has no branch protection, so renaming a CI job breaks no required check.

**Not known yet.** No scenario has been run on WinCore. The trial resolved a lockfile only; it
installed and ran nothing.

**Acceptance**

  1. Ten of ten unchanged BDD scenarios pass on WinCore on a hosted runner, with three measured
     benchmark samples.
  2. The default gate passes at its new total of 98 tests, and FlaUI results do not change.
  3. Both audit stacks pass with `exceptions: []`.
  4. No live file installs, starts or requires WinAppDriver.

**Out of scope.** Feature files, step bindings, Screenplay code, the FlaUI adapter, the SUT (including
the accepted limit-price defect), TB-08B, and the P-13 Kanban board. Historical logs, reviews,
walkthroughs and the September benchmark evidence stay as written.

## Design and sequence

### Before and after

| | Now | After |
|---|---|---|
| Chain | Adapter, Appium 3.9.1, Windows driver 6.3.1, WinAppDriver 1.2.1 | Adapter, Appium 4.1.0, WinCore 6.2.5 |
| Servers and ports | Two: 4723 and 4724 | One: 4723, loopback only |
| Machine setup | MSI install and Developer Mode | None beyond Node 24.15 or later |
| .NET client | `Appium.WebDriver 9.0.0` | Unchanged |
| npm overrides | Seven | None |
| Audit exceptions | Two | None |

### Adapter changes

| Current behaviour | Change |
|---|---|
| `AutomationName = "Windows"`, `wadUrl` capability, second endpoint | `AutomationName = "Wincore"`; remove `wadUrl` and its constructor argument |
| Combo-box check reads `@Selection` from the XML tree | WinCore's reference does not list `Selection`, so this check is expected to fail. Confirm the choice through `SelectionItem.IsSelected` on the target option, or the combo's `Value` if the options close first. It must still fail when the wrong option is selected |
| Child searches are anchored by `RuntimeId` because WinAppDriver lost the parent scope | WinCore documents relative XPath and still exposes `RuntimeId`. Keep the anchor at first, then remove it only if the ten scenarios pass without it |
| Launch, process ownership, bounded waits, teardown | Keep. Recheck that session end and the owned-process fallback do not conflict, since WinCore closes the app window itself |

XPath moves from 1.0 to 2.0. The shared queries compare strings only, so no change is expected.

### Risks

| Risk | Handling |
|---|---|
| Scenarios fail for a reason the adapter cannot fix | Stop point after step 3 (see D2) |
| WinCore also bundles dependencies, so a future advisory could again be out of reach of overrides | It is actively released, so the remedy is a version bump. Record this in the parity document |
| WinCore 6.2.5 was published on 2026-12-22 | Exact pin and lockfile integrity hash; repeat the audit just before merge |
| WinCore lets any client of the Appium server run PowerShell | Server stays on `127.0.0.1`; the adapter still rejects other endpoints; no insecure features are enabled |
| `npm ci --ignore-scripts` skips `koffi`'s install script | Prebuilt Windows binaries arrive as an optional package, so this should work. If not, run that one script explicitly and record why |
| Timings are not comparable with the September evidence | Record a new, separately labelled observation |

### Ordered work

One branch, `maint/tb-07b-wincore-migration`, and one draft PR.

  1. **Record approval** here and in the index. Commit both before any other change.
  2. **Dependencies.** Move `tools/winappdriver/` to `tools/wincore/`, pin the two packages exactly,
     drop all overrides and regenerate the lockfile. Update the audit script and workflow paths.
     Set `exceptions` to `[]`: the audit also fails on exceptions that no longer match a finding.
  3. **Adapter and runner.** Rename to `TradeBlotter.Framework.WinCore` and `WinCoreDriverAdapter`,
     with driver name `wincore`. Apply the adapter changes. Update `DesktopSession.cs`,
     `EngineCatalog.cs`, `BenchmarkCommandLine.cs`, project references, `run-bdd.ps1`,
     `run-benchmarks.ps1`, `verify-ci.ps1` and the CI job. Remove `setup-winappdriver-ci.ps1`.
     Push and read the hosted result. **Stop point:** see D2.
  4. **Tests.** Four endpoint cases go with `wadUrl`. Two new unit tests check the session options:
     the automation name with no `wadUrl`, and the application path with its arguments. Framework
     tests go from 35 to 33, and the default gate from 100 to 98.
  5. **Documents.** Replace `docs/winappdriver-parity.md` with `docs/wincore-parity.md`, leaving a
     short pointer at the old path so historical links work. Update the README, project contract,
     Windows CI, benchmark harness, order-placement guide, plan template, ADR 0001 (dated
     addendum), decision register and changelog.
  6. **Close.** After merge and checks on `main`, a records-only PR closes the backlog item, this
     plan and the index, with an implementation log and walkthrough.

Removing `setup-winappdriver-ci.ps1` and the old names is part of what this plan asks the owner to
approve.

## Verification and rollback

| Check | Expected |
|---|---|
| `scripts/verify-ci.ps1`, hosted | 33 framework, 34 Screenplay, 10 BDD, 1 native, 20 benchmark; 3 FlaUI samples |
| `run-bdd.ps1 -Driver wincore -Benchmark`, hosted | 10 of 10; 3 WinCore samples; no SUT process left |
| Both audit stacks, on the PR and on `main` | Pass, no exceptions |
| `git diff` on features, steps, Screenplay, FlaUI and SUT paths | Empty |
| Search of live files for WinAppDriver | Only labelled history |

**Controls that must fail**

  - The audit against the old lockfile with `exceptions: []` exits 1.
  - `run-bdd.ps1 -Driver winappdriver` is rejected as an unknown driver.
  - With the combo-box choice deliberately altered to pick the wrong option, on a temporary commit,
    the hosted WinCore job fails. The commit is then reverted, and both runs are recorded.

**Rollback.** Revert the merge commit. That restores the old lane but also its failing audit, because
its exceptions expire. A lasting fallback would be a new plan to retire the lane.

## Owner decisions

| Decision | Options | Recommendation |
|---|---|---|
| D1. Naming | (a) rename the lane to WinCore throughout; (b) keep the `winappdriver` names to make the change smaller | (a): under (b), test evidence would name a tool that is no longer used |
| D2. If ten of ten is not reached | (a) stop, leave the audit red and bring back the evidence with a revised plan; (b) add a new time-limited exception while work continues | (a): a red audit is accurate, and the exposure is limited to test tooling on loopback |
| D3. Where desktop tests run | (a) hosted runners only; (b) also on this PC, where they take over the mouse and keyboard | (a) |
| D4. Publishing and merging | (a) approval covers pushing the branch and opening the draft PR in this public repository; the owner authorises each merge separately; (b) ask again before the first push | (a) |

Approval would also cover the two npm packages at the exact pins above.

## Owner authorisation

Gary Brooks approved v1 on 2026-12-24 in answer to: "Approve TB-07B plan v1 with D1 (a), D2 (a),
D3 (a) and D4 (a)?"

> Approve v1

This covers the exact pins, the removals named above, pushing the branch and opening the draft PR.
It does not cover any merge.

## Outcome

Delivered on 2026-12-24. The owner authorised the merge of [PR #25](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/pull/25)
the same day, and it merged at `852f5c1` with the exact files tested at `739ca3a`.

  - **On `main`:** [Windows desktop CI](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51661343412) passed with 10 of 10
    on WinCore and 98 of 98 in the default gate. The [dependency audit](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51661349524)
    passed for npm and NuGet with no findings and no exceptions.
  - **Records:** [implementation log](../implementation-logs/2026-12-24_tb-07b-wincore-migration.md) and
    [walkthrough](../walkthroughs/2026-12-24_tb-07b-wincore-migration.md).

  - **Parity:** 10 of 10 on WinCore at `d27c692`, with three measured samples
    ([run 51658926255](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51658926255)). The first run failed 0 of 10
    ([51658396798](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51658396798)).
  - **Default gate:** 98 of 98, with FlaUI unchanged. Both audit stacks pass with no exceptions.
  - **Controls:** the old lockfile without exceptions fails the audit (exit 1); the old driver name is
    rejected; the wrong combo-box option fails the hosted job
    ([51659493339](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51659493339)) and was reverted.
  - **Scope:** no change to features, steps, Screenplay code, the FlaUI adapter or the SUT.

**Adapter findings the design did not foresee.** All stay inside the adapter.

  - WinCore lists every titled window on the desktop and its id search skips the window itself, so
    window switching is limited to the owned process and matches a window by its own properties.
  - WinCore's XPath covers the raw tree, so results are limited to the control view.
  - The combo box is confirmed through its reported selected text, not `SelectionItem.IsSelected` or
    `Value`. It reads the same UI Automation selection and does not depend on the list staying open.
  - The `RuntimeId` anchor is kept. Removing it was optional and was not tried.
