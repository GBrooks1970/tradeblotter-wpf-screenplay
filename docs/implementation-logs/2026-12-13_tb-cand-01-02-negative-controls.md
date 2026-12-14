<!--
  AUDIENCE: Engineers and AI agents reviewing development session history.
  PURPOSE:  Record what was built, what was decided, what broke, and what was learned
            during a development session. Immutable once written — append only.
  LOCATION: docs/implementation-logs/YYYY-MM-DD_[topic].md
  TEMPLATE: docs/templates/implementation-log.template.md
-->

# TB-CAND-01 and TB-CAND-02: Negative Controls for the TRX Gates and the Benchmark Runner — 2026-12-13

## Session Summary

Implemented the owner-approved [plan v1](../implementation-plans/2026-12-13_tb-cand-01-02-negative-controls.md) (approved 2026-12-13, D1 to D5 as recommended; a scoped exception while TB-08B stays parked) on branch `fix/tb-cand-01-02-negative-controls`, stacked on the plan branch `docs/tb-cand-01-02-plan` (PR #19), from `main` `b9bfbd7`. Tests were written against logic moved without behaviour change, and run before any fix.

---

## Objectives

1. ✅ Install the .NET 9 SDK (D4): `winget install Microsoft.DotNet.SDK.9` installed 9.0.321 beside 10.0.405. Local runs pin it with an uncommitted `global.json`.
2. ✅ Baseline on `main`: the six non-UI contract commands succeed; 29 framework, 34 Screenplay and 12 benchmark tests pass.
3. ✅ Move the TRX and sample checks into `scripts/TrxEvidence.psm1`, and the CLI checks into `BenchmarkCommandLine`, without changing behaviour.
4. ✅ Write the negative controls, record the must-fail run, then fix.
5. ✅ Update the expected counts and the documents that state them.
6. ⏸️ The desktop suites (BDD, native smoke), the full `verify-ci.ps1` and the WinAppDriver job are verified by hosted CI only; they drive the WPF application on the interactive desktop.

---

## Test Results

### Must-fail run: script-level controls against the moved, unchanged checks

`pwsh -NoProfile -File scripts/tests/Test-TrxEvidence.ps1` exited 1: **2 passed, 13 failed, 15 total**. The two passes were the good-file controls. Every bad input already failed, but not with a message naming the suite and the cause:

| Case | Failure from the unchanged check |
|---|---|
| TRX missing | `Cannot find path '…\case2.trx' because it does not exist.` |
| TRX empty | `The property 'TestRun' cannot be found on this object.` |
| TRX malformed XML | `Cannot convert value "<TestRun><ResultSummary>" to type "System.Xml.XmlDocument".` |
| TRX no `Counters` | `The property 'Counters' cannot be found on this object.` |
| TRX two `Counters` | `Cannot convert the "System.Object[]" value … to type "System.Int32".` |
| TRX `Counters` without counts | `The property 'total' cannot be found on this object.` |
| TRX non-numeric count | `Cannot convert value "ten" to type "System.Int32".` |
| TRX wrong count | `suite-x: expected 10 executed and passed; got <Counters total="9" … />` (only the message format differed) |
| samples missing | `Could not find file '…\case11.csv'.` |
| samples empty, header only, two rows | `Expected three native benchmark samples for flaui.` (no count or path) |
| samples missing `status` column | `The property 'status' cannot be found on this object.` |

These match a probe of the original inline check, run before planning, case for case. That confirms the move preserved behaviour.

A first run of the test reported the "missing" cases as empty-file errors. The cause was the test helper: a `[string]` parameter turns `$null` into `''`, so it wrote an empty file. The helper now takes `[object]`. The table above is from the corrected run.

Two namespaced TRX cases (the format `dotnet test` writes) were added after the must-fail run. The final count is 17.

### Must-fail: benchmark controls (TB-CAND-02)

All eight new tests passed against the unchanged guards, as the plan expected; they are controls, not fixes. To show they detect regressions, two guards were removed temporarily and the suite run again: `EmptySampleListFailsWhetherOrNotUnavailableIsAllowed` and `ExistingOutputDirectoryIsNeverOverwritten` failed (exit 1), and no other test did. Both files were restored.

### After the fix

| Check | Result |
|---|---|
| `scripts/tests/Test-TrxEvidence.ps1` | 17 passed, 0 failed, exit 0 |
| Real TRX from `dotnet test` (namespaced), expected 20 | accepted |
| Same file, expected 12 | `benchmarks: expected 12 executed and passed; got total=20 executed=20 passed=20 (…)` |
| Real TRX with 2 failures, expected 20 | `benchmarks: expected 20 executed and passed; got total=20 executed=20 passed=18 (…)` |
| Benchmark tests (SDK 9.0.321) | 20/20 passed |

Final local results are in the PR description and the plan's Outcome.

---

## Changes Implemented

### 1. Shared evidence check (TB-CAND-01)

`scripts/TrxEvidence.psm1` exports `Assert-TrxCounts` and `Assert-BenchmarkSamples`. Checks run in order: file exists, not empty, valid XML, exactly one `TestRun/ResultSummary/Counters` (matched by local name, so the TeamTest namespace is handled), whole-number counts, then the expected count. Each failure reads `<suite>: <cause> (<path>)`. The module sets its own strict mode and error preference, because a module does not inherit the caller's. `verify-ci.ps1` and `run-bdd.ps1` import it in place of their inline copies, and `verify-ci.ps1` runs `scripts/tests/Test-TrxEvidence.ps1` before any build.

### 2. Benchmark CLI guards (TB-CAND-02)

`tools/TradeBlotter.Benchmarks/BenchmarkCommandLine.cs` holds the argument and path checks from `Program.cs` unchanged, and returns a `BenchmarkCommand`. `Program.cs` calls it, then creates the output directory as before. Eight NUnit tests in `BenchmarkTests`: the empty sample list, three malformed-argument cases, duplicate drivers, a missing SUT, an existing output directory, and a positive control that parses valid arguments without creating evidence.

### 3. Counts

The benchmark suite count rises from 12 to 20, and the default gate from 86 to 94, in `verify-ci.ps1` and in the live documents that state them.

---

## Technical Decisions

- **D2 (a):** a plain PowerShell test script; no Pester dependency.
- **D3 (a):** extract the CLI checks rather than launching the executable from tests.
- **Messages carry the path,** so a CI log shows which file failed without opening the artefact.

---

## Documentation Updates

- `docs/project-contract.md`, `docs/windows-ci.md`, `README.md` and the plan template: counts, and the evidence check tests.
- `CHANGELOG.md`: an Unreleased entry.
- `docs/backlog.md`: v14.
- Historical records keep their original counts (86 tests): the TB-08A changelog entry, backlog evidence, the benchmark-harness run and the LIFECYCLE-P7-B3 plan.

---

## Lessons Learned

- A must-fail run needs the test harness checked too: the first run's "missing file" cases were really empty files.
- Moving PowerShell checks into a module can quietly change behaviour, because strict mode and error preference do not cross the module boundary. Setting both in the module, then comparing with the original probe, confirmed the move was neutral.

---

## Recommendations / Next Steps

- Owner: merge PR #19 (plan), then the implementation PR. Then record exact-main CI and the Outcome.
