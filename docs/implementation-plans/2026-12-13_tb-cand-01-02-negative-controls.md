---
version: 2
created: 2026-12-13T21:38Z
updated: 2026-12-14T08:20Z
project: tradeblotter-wpf-screenplay
type: implementation-plan
item: TB-CAND-01, TB-CAND-02
status: implemented
approved: "2026-12-13"
approved-by: project owner
merge-authority: owner
delivered: "2026-12-14"
delivered-by: pull-request
pull-request: 20
merge-commit: ebf50d0
language: en-GB
---

# Negative controls for the TRX count gates and the benchmark runner · v1

Read the [workflow](../../README.md#development-workflow) and [backlog](../backlog.md).

## Goal and evidence

  - **Reopening.** The project is parked at TB-08B until a licensed Ranorex SDK is available.
    These two items are the project's P-15 candidates (backlog v13), not TB-08B work. They need
    the owner's decision to proceed as a scoped exception while TB-08B stays parked (D1).
  - **Goal.** Prove that the CI evidence gates and the benchmark runner fail on missing, empty or
    malformed input, with messages that name the cause, and test the guards that are untested today.
  - **Out of scope:** TB-08B and the Ranorex lane, the SUT, drivers, Screenplay code, BDD
    scenarios, the WinAppDriver setup script and the workflow file.

Read on 13 December 2026 at `main` `b9bfbd7`, in a separate worktree. No project file was changed.

| Finding | Consequence for the plan |
|---|---|
| `scripts/verify-ci.ps1` (five suites: 29/34/10/1/12) and `scripts/run-bdd.ps1` (BDD 10/10/10) each repeat the same inline TRX check: cast the file to `[xml]`, read `TestRun.ResultSummary.Counters`, and throw unless total, executed and passed equal the expected count. Neither script has a test. | Move the check into one shared function that both scripts call, and test that function. |
| A probe copied the inline check exactly and fed it nine TRX files. A good file passed. All eight bad ones failed: missing file, empty file, malformed XML, no `Counters`, `Counters` without attributes, a wrong count, a non-numeric count, and two `Counters` elements. Only the wrong count failed through the gate's own message. The other seven failed through `Set-StrictMode`, the `[xml]` cast or the `[int]` cast, with messages such as "The property 'TestRun' cannot be found on this object" that do not name the suite. | TB-CAND-01 is not a live false green. The gap is that nothing proves the gate fails, and its failures are hard to read. The fix gives each case a clear message naming the suite and the cause, with a test per case. |
| `run-bdd.ps1 -Benchmark` throws unless `samples.csv` has exactly three measured PASS rows for the selected driver. By reading: a missing file throws from `Import-Csv`, and an empty file gives zero rows and throws. Not probed. | Include it in the shared function and tests. |
| `BenchmarkRunner.ExitCode` returns 1 for an empty sample list. Tests cover the ERROR and UNAVAILABLE rows only. | One unit test for the empty list. |
| `tools/TradeBlotter.Benchmarks/Program.cs` uses top-level statements. It rejects unknown, duplicate or malformed arguments, duplicate drivers, a missing SUT executable and an existing output directory. Tests cover only invalid options and an unknown driver. | The guards cannot be called from a test as written. D3 chooses how to make them testable. |
| `verify-ci.ps1` hard-codes 12 benchmark tests and prints "PASS: 86 tests". The [contract](../project-contract.md) says to update the expected counts when adding tests. | Update the count, the PASS line, the contract, [Windows CI](../windows-ci.md) and this plan's verification to the new number. |
| This PC has the .NET 10 SDK and runtime only. The projects target `net9.0-windows`, and CI installs `9.0.x`. Pester 3.4.0 ships with Windows PowerShell; PowerShell is 7.7.1. | D2 chooses the script test runner. D4 chooses how to verify locally. |

## Design and sequence

1. **Commit this plan and its index row** before presenting it.
2. After approval, on a branch from `main`, **tests first**:
   - **No-behaviour extractions,** so tests can call the code:
     - `scripts/TrxEvidence.psm1`, holding the TRX check exactly as it is inline today. Both
       scripts import it in place of their inline copies.
     - Under D3 (a), a `BenchmarkCommandLine` class in `tools/TradeBlotter.Benchmarks` that
       holds today's argument and path checks. `Program.cs` calls it.
   - **Script tests** under D2 (a): `scripts/tests/Test-TrxEvidence.ps1`, a plain PowerShell
     script with no module dependency. It creates the eight bad TRX files from the probe, plus a
     good one, in a temporary folder. It expects each bad file to throw a message naming the suite
     and the cause, and the good file to pass. It does the same for `samples.csv`: missing,
     empty, two rows, a missing column and a good file. It exits 1 on any mismatch and prints a
     summary.
   - **Benchmark unit tests:**
     - `ExitCode` returns 1 for an empty sample list.
     - One test per untested CLI guard: unknown, duplicate and malformed arguments; duplicate
       drivers; a missing SUT; an existing output directory. Plus one positive control: the
       default arguments parse.
   - **Must-fail run** against the extracted, unchanged logic, recorded in the implementation
     log:
     - The script tests fail on the message assertions for the seven incidental cases.
     - The new benchmark tests compile and pass where the guard already works. A passing guard
       test is kept as a control and recorded as such; it is not counted as a failure.
3. **Fix** `Assert-TrxCounts` and `Assert-BenchmarkSamples` in `TrxEvidence.psm1`:
   - Check in order: the file exists and is non-empty; it parses as XML; exactly one
     `Counters` element; total, executed and passed are integers; the counts match.
   - Each check throws `<suite>: <cause> (<path>)`.
4. **Wire the script tests in:** `verify-ci.ps1` runs `Test-TrxEvidence.ps1` first, before
   any build, so a broken gate fails in seconds.
5. **Counts and records:**
   - The benchmark count from 12 to the new number, the PASS line in `verify-ci.ps1`, the
     [contract](../project-contract.md), [Windows CI](../windows-ci.md) and the template's
     verification text.
   - Backlog v14: TB-CAND-01 and TB-CAND-02 done, still parked for TB-08B.
   - An implementation log and a walkthrough.
6. **Open one PR** (D5) for the owner to merge.

## Verification and rollback

  - **Must-fail:** each new script test is run against the unchanged logic first. The log
    records the command, which cases failed and why. For TB-CAND-02, a guard that already works
    is reported as a passing control, not a failure.
  - **Local checks** (Windows, under D4):
    - `scripts/tests/Test-TrxEvidence.ps1` exits 0 after the fix.
    - The six non-UI Release commands in the [contract](../project-contract.md).
    - The benchmark tests, at the new count.
    - The desktop suites (BDD, native smoke) and the full `verify-ci.ps1` are not run on this
      PC: they drive the WPF application on the interactive desktop. They are verified by
      hosted CI.
  - **Hosted CI:** both jobs pass on the PR and on exact `main`.
    - `verify-ci.ps1`: five fresh TRX reports (29 framework, 34 Screenplay, 10 BDD, 1 native,
      and the new benchmark count) and the script tests.
    - The WinAppDriver job: 10/10 BDD and three native samples, through the shared function.
  - **Rollback:** revert the PR. The change is limited to two scripts, one new module, one test
    script, one extracted class, tests and documentation.

## Owner decisions

| Decision | Options | Recommended |
|---|---|---|
| D1. Reopen the project for these two items? | (a) Yes, as a scoped exception; TB-08B stays parked and the project stays parked afterwards. (b) No; wait until the Ranorex lane resumes. | (a): the work does not touch the Ranorex lane, and it protects the gates that every later TB change relies on |
| D2. Script test runner for TB-CAND-01 | (a) A plain PowerShell test script, no new dependency. (b) Pester 5, which needs installing locally and pinning in CI. (c) Pester 3.4, which ships with Windows PowerShell 5.1 only. | (a): about 15 cases do not justify a new tool, and it runs the same way locally and in CI |
| D3. Making the CLI guards testable (TB-CAND-02) | (a) Extract them into a `BenchmarkCommandLine` class with no behaviour change, and unit-test it. (b) Leave `Program.cs` as it is, and test by launching the built executable as a process. | (a): fast and precise. (b) is slower and depends on build output paths. |
| D4. Local verification | (a) Install the .NET 9 SDK with winget, matching the contract and CI. (b) Run locally on .NET 10 with `DOTNET_ROLL_FORWARD=Major`, with hosted CI as the authority. (c) Hosted CI only. | (a): the contract names .NET 9. It is a Microsoft download, and choosing (a) is your OK for it. |
| D5. Delivery | (a) One PR for both items. (b) One PR each. | (a): small, and both change the benchmark count in `verify-ci.ps1` |

  - **Implementation:** Claude Code, after approval.
  - **Merges:** each PR, this plan's included, waits for the owner's instruction.

## Owner authorisation

Approved on 2026-12-13 by the project owner:

> Approve as recommended

  - **Scope:** plan v1 as written, with D1 (a) to D5 (a). TB-CAND-01 and TB-CAND-02 go ahead as a
    scoped exception; TB-08B and the project stay parked.
  - **D4 (a)** is the owner's OK to install the .NET 9 SDK with winget on this PC.
  - **Merge authority:** not given. Each PR, this plan's included, waits for the owner's
    instruction to merge.

## Outcome

| Item | Pull request | Merge commit | Result |
|---|---|---|---|
| Plan and approval | #19 | `382185b` | Merged by the owner's instruction on 2026-12-14 |
| TB-CAND-01, TB-CAND-02 | #20 | `ebf50d0` | Merged by the owner's instruction on 2026-12-14 |

  - **TB-CAND-01.** `scripts/TrxEvidence.psm1` is the one TRX and benchmark-sample check for both
    CI scripts. `scripts/tests/Test-TrxEvidence.ps1` (17 cases) runs first in `verify-ci.ps1`.
  - **TB-CAND-02.** `BenchmarkCommandLine` holds the unchanged CLI guards; eight new tests take the
    benchmark suite from 12 to 20 and the default gate from 86 to 94 tests.
  - **Hosted CI on #20.** Run 49168420809: evidence tests 17/17; framework 29/29, Screenplay 34/34,
    BDD 10/10, native 1/1, benchmarks 20/20; WinAppDriver BDD 10/10.
  - **Main CI at `ebf50d0`.** Run 49241849727 passed both jobs: evidence tests 17/17, the default gate 94 tests (benchmarks 20/20), WinAppDriver BDD 10/10.
  - Evidence: [implementation log](../implementation-logs/2026-12-13_tb-cand-01-02-negative-controls.md).
