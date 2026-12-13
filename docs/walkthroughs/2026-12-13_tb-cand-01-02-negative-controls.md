# Walkthrough — TB-CAND-01 and TB-CAND-02: negative controls for the TRX gates and the benchmark runner

## Executive Summary

The CI evidence gates now fail with a message that names the suite and the cause for every bad TRX or `samples.csv` input, and 17 script-level negative controls prove it before any build. The benchmark CLI guards and the empty-sample exit code are tested. As found, no gate passed bad input: the gap was proof and readable failures. Approved 2026-12-13 as a scoped exception ([plan v1](../implementation-plans/2026-12-13_tb-cand-01-02-negative-controls.md)); TB-08B stays parked.

## 1. Changes Implemented

### Shared evidence check

`scripts/TrxEvidence.psm1` replaces two inline copies in `verify-ci.ps1` and `run-bdd.ps1`. It handles the namespace that `dotnet test` writes, and reports `<suite>: <cause> (<path>)`.

### Script-level negative controls

`scripts/tests/Test-TrxEvidence.ps1` feeds the check missing, empty, malformed, incomplete, duplicated, non-numeric and wrong-count TRX files, and missing, empty, short and column-less `samples.csv` files. `verify-ci.ps1` runs it first.

### Benchmark CLI and empty-sample tests

The CLI checks moved unchanged into `BenchmarkCommandLine`. Eight new tests take the benchmark suite from 12 to 20 and the default gate from 86 to 94.

## 2. Verification

| Check | Before the fix | After the fix |
|---|---|---|
| Script controls | 2 passed, 13 failed (incidental messages) | 17/17 |
| Benchmark tests | 12/12 | 20/20; removing two guards fails exactly their tests |
| Real namespaced TRX | read by PowerShell's XML adapter | read by local name; accepted and rejected correctly |

Hosted CI runs the desktop suites, the full `verify-ci.ps1` and the WinAppDriver job. Details: [implementation log](../implementation-logs/2026-12-13_tb-cand-01-02-negative-controls.md).

## 3. Out of Scope

TB-08B and the Ranorex lane, the SUT, drivers, Screenplay code, BDD scenarios, the WinAppDriver setup script and the workflow file are unchanged.
