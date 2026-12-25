# Walkthrough: TB-07B, second driver lane on Appium WinCore

## Summary

The same ten BDD scenarios now run on FlaUI and on Appium WinCore. The deprecated WinAppDriver lane
and its two audit exceptions are gone. Merged on 2026-12-24 in [PR #25](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/pull/25)
at `852f5c1`, under [plan v1](../implementation-plans/2026-12-24_tb-07b-wincore-migration.md).

## What to look at

1. **The adapter:** `src/TradeBlotter.Framework.WinCore/WinCoreDriverAdapter.cs`. See
   `SessionOptions`, `SwitchToWindow` and `ControlView`.
2. **The runner:** `scripts/run-bdd.ps1` starts and stops one Appium server on `127.0.0.1:4723`.
3. **The audit policy:** `.github/dependency-audit-policy.json` has no exceptions.
4. **The guide:** [WinCore parity](../wincore-parity.md).

## Evidence from `main`

[Windows desktop CI run 51661343412](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51661343412):

```text
VERIFIED wincore: 10/10 unchanged BDD scenarios passed.
VERIFIED framework: 33/33 passed
VERIFIED screenplay: 34/34 passed
VERIFIED bdd: 10/10 passed
VERIFIED native: 1/1 passed
VERIFIED benchmarks: 20/20 passed
VERIFIED flaui benchmark: 3/3 measured PASS samples
```

[Dependency audit run 51661349524](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51661349524):

```text
Dependency audit: stack=nuget tool=nuget-audit status=pass findings=0 blocking=0 unexcepted=0
Dependency audit: stack=npm tool=npm-audit status=pass findings=0 blocking=0 unexcepted=0
```

## The failing control

Commit `699176c` picked the next combo-box option instead of the requested one.
[Run 51659493339](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51659493339) failed as intended. All four placement scenarios
stopped with "waiting for selected option", and the six scenarios with no combo box passed. Commit
`2b26741` reverted it.

## Limits

- Desktop tests ran on hosted runners only, as the plan required. They were not run on a local desktop.
- Benchmark figures describe single runs. They do not rank the engines.
- `TB-08B` (native Ranorex) stays blocked.
