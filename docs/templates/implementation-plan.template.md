---
version: 1
created: YYYY-MM-DDTHH:MMZ
updated: YYYY-MM-DDTHH:MMZ
project: tradeblotter-wpf-screenplay
type: implementation-plan
item: item-reference
status: proposed
approved: in-progress
delivered: pending
language: en-GB
---

<!--
Copy to docs/implementation-plans/YYYY-MM-DD_item-description.md.
Replace prompts and timestamps. Use UTC and en-GB. Remove this note.
Index each version in _index.md. Update its row and bump the index version
on transitions. Preserve the approved design and append evidence.

The defaults describe presentation. Start a draft with both milestones pending.
Record each separately as pending, in-progress or a quoted achievement date.
After approval set status to approved, add approved-by and merge-authority,
and commit the plan and index before implementation. At start set status and
delivered to in-progress. On verified integration set status to implemented,
date delivery and add delivered-by, pull-request and merge-commit as applicable.

Pause on blocked, deferred, rejected, cancelled or superseded. Keep earned
dates, reset inactive undated milestones to pending and record the reason.
For a material revision preserve v1, create an adjacent _v2.md, increment
version, explain changes, reset approval and delivery and seek fresh approval.
Set superseded-by on the old file and supersedes on the new one using exact
adjacent filenames. Link both ways in prose. Check both links and the latest
decision before proceeding. A replacement inherits no permission.
-->

# Item and proposed change

Read the [workflow](../../README.md#development-workflow) and [backlog](../backlog.md).

## Goal and evidence

  - What owner decision permits reopening this work?
  - What was observed, on which revision, and what remains uncertain?
  - Which outcomes are required and what stays outside scope?

## Design and sequence

Describe current behaviour, options, trade-offs, risks, trust boundaries and
the chosen approach. Identify specification and decision changes first.
List ordered edits by path, prerequisites, pins, dependencies and stop points.

Follow the [contract](../../docs/project-contract.md), [driver
decision](../../docs/adr/0001-driver-isolation-and-benchmark-evidence.md), [parking
log](../../docs/implementation-logs/2026-09-28_tb01-tb08a-delivery-and-parking.md) and
[Windows CI record](../../docs/windows-ci.md).

## Verification and rollback

On Windows with .NET 9 run all six non-UI Release commands in the
[contract](../../docs/project-contract.md). Scan live documents for placeholders. Leave the
SUT and interactive probe stopped for local documentation checks. Inspect both hosted jobs.
Require `scripts/verify-ci.ps1` (including `Test-TrxEvidence.ps1` and
`Test-DependencyAudit.ps1`), five fresh TRX reports (35 framework, 34 Screenplay, 10
BDD, one native, 20 benchmark tests), verified FlaUI benchmark samples, native evidence,
cleanup, the weekly [dependency audit](../../.github/workflows/dependency-audit.yml), and
the separate ten-scenario [WinAppDriver comparison](../../docs/winappdriver-parity.md). Label measured, simulated and
unavailable results separately.

Name expected counts, a failing control, recovery, evidence locations and
unavailable checks. Explain withdrawal or a reviewed revert, retained history
and how to verify recovery.

## Owner decisions

  - Which scope and alternative do you recommend, and why?
  - Which checks, risks and rollback does the owner accept?
  - Who may implement, publish and decide each merge?

Present the complete indexed version. Wait for explicit approval. Record
the date, identity, exact version, scope and decision. Keep private wording
with the maintainer and an authorised summary here. Recheck on resume,
each loop and before delegation. Stop and record any missing authority.

## Outcome

Append actual changes, decisions, deviations, remaining work and handover.
Link logs, draft reviews, integration commits, dates, checks and publication
evidence. Record failures and skips. Explain missing fields. Update the index.
