---
version: 1
created: 2026-12-09T18:15Z
updated: 2026-12-10T20:03Z
project: tradeblotter-wpf-screenplay
type: implementation-plan
item: LIFECYCLE-P7-B3
status: implemented
approved: "2026-12-10"
approved-by: project owner
merge-authority: owner
delivered: "2026-12-10"
delivered-by: Codex under owner authority
pull-request: https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/pull/15
merge-commit: 9032db464d9dd6e482fce55daf436496cdd68836
local-edition-created: 2026-12-10T18:41Z
language: en-GB
---

# TradeBlotter WPF development workflow · v1

**Goal.** A contributor with this checkout alone can identify the current
decision, obtain approval for a change, verify it and leave a usable handover.

## Starting evidence

At `656620d` the [backlog](../backlog.md) and existing decisions were
available. The checkout lacked a plan index and a reusable plan template.
Backlog v12 parks TB-08B until a licensed Ranorex SDK is available and the owner resumes work. Preserve the driver boundary and the historical implementation logs.

Follow the [contract](../../docs/project-contract.md), [driver decision](../../docs/adr/0001-driver-isolation-and-benchmark-evidence.md), [parking log](../../docs/implementation-logs/2026-09-28_tb01-tb08a-delivery-and-parking.md) and [Windows CI record](../../docs/windows-ci.md).

## Design and order

  1. Commit this approved local edition and its [index](_index.md) first
     on `codex/lifecycle-p7-b3`. Keep the design date and record when
     this edition was written. The maintainer holds the original decision.
  2. Add five questions to the [README](../../README.md) under Development
     Workflow. Link local authority, approval, verification and handover
     records. A single entry keeps instructions discoverable in a fresh clone.
  3. Add the [plan template](../templates/implementation-plan.template.md).
     Keep logs as historical evidence. A second decision register would
     split authority. Leave code, dependency pins, tests, CI, licences,
     backlog priorities and releases unchanged.
  4. Verify the exact branch tree and submit a draft. The owner decides
     each merge. After integration repeat acceptance on main and record
     the revision, results, publication where applicable and any gaps
     here and in the index through review. Preserve the existing project state.

## Acceptance

  - Export the Git tree alone. Resolve the workflow links by exact case,
    check anchors, metadata, privacy, unchanged implementation and
    `git diff --check`. Separately remove the heading and break the index
    link. Require both failures and recovery when restored.
  - Rehearse a proposal, reciprocal replacement and broken reverse link.
    Missing, withdrawn or superseded approval must stop new, resumed and
    delegated edits. Identify manual exercises and their limits.
  - Inspect the [CI jobs](../../.github/workflows/ci.yml), evidence and skips.
    On Windows with .NET 9 run all six non-UI Release commands in the [contract](../../docs/project-contract.md). Scan live documents for placeholders. Leave the SUT and interactive probe stopped for local documentation checks. Inspect both hosted jobs. Require `scripts/verify-ci.ps1` and five fresh TRX reports (29 framework, 34 Screenplay, 10 BDD, one native, 12 benchmark tests), native evidence, cleanup and the separate ten-scenario [WinAppDriver comparison](../../docs/winappdriver-parity.md). Label measured, simulated and unavailable results separately.

## Decisions and authority

On 10 December 2026 the project owner approved version 1 of this design.
This public edition records the decisions by role. Approval is limited to
the documentation above, scoped commits, publication and draft review.

  - **Location.** Use one README route and a local index. Avoid a dependency
    on another checkout or a second list of plans.
  - **Scope.** Document the existing state. Reopening product work needs
    its own decision.
  - **Review.** Keep the merge with the owner. Return for fresh approval
    if the design changes materially.

## Rollback

Withdraw an unmerged draft. After integration propose a reviewed revert,
retain the decision history, repair navigation and repeat affected checks.
Warn the maintainer if a previously recorded adoption becomes invalid.

## Outcome

Verified on 10 December 2026. The owner authorised the merge of
[PR 15](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/pull/15). It merged at 19:53:11 UTC. The integrated tree
matched the reviewed head `50e86ef` exactly. The [main checks](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/48633428624) passed.

  - **Scope.** The approved plan and index preceded guidance. Only four
    documentation files changed. The public decision above summarises the
    approved scope by role. The maintainer retains the original wording.
  - **Navigation.** The merged export resolved 34 references with exact case
    and anchors. Removing the heading or breaking the index link failed.
    Restoration passed. Tracked files stayed unchanged in the test exports.
  - **Authority rehearsal.** On the identical reviewed tree, fixtures covered
    a proposal, a reciprocal replacement and rejection of a broken reverse
    link. Missing, withdrawn and superseded authority stopped simulated
    starts, resumes, loops and delegation. This tested the written procedure
    using examples. No autonomous agent run was exercised.
  - **TradeBlotter.** All six local non-UI Release commands passed on Windows
    with .NET SDK 9.0.321. The driver and Screenplay suites passed 29 and
    34 tests respectively with no skips. Local checks left the SUT and
    interactive probe stopped. The 22 live and historical non-template
    Markdown files passed the placeholder scan on this tree.
  - **Hosted desktop.** Both Windows jobs passed. The five desktop TRX reports
    contained 29 framework, 34 Screenplay, ten BDD, one native application
    and 12 benchmark passes. The job checked for leftover application processes.
    WinAppDriver passed the same ten named scenarios and reported server
    cleanup. Both evidence archive hashes matched GitHub.
  - **Limits.** The comparison recorded three passing measured iterations
    for each of FlaUI and WinAppDriver. Ranorex mock observations were
    simulated. Native Ranorex was unavailable. TB-08B stays parked.
    This workflow has no site deployment.

The owner decides the separate review of this record. Recheck links after
integration and preserve this evidence if later work changes the site or checks.
