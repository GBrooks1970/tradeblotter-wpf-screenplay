# Changelog

Notable changes to TradeBlotter WPF are recorded here. No numbered release has
been published in this record.

## Unreleased

### Added

- P-13: an [implementation Kanban board](https://gbrooks1970.github.io/tradeblotter-wpf-screenplay/) generated from
  `docs/backlog.md`, with an Ubuntu CI job that fails when the two differ and a Pages workflow
  that publishes the board alone. Backlog v20 edits headings and status lines only, and scores
  the accepted limit-price defect so that it has a card.

### Changed

- TB-07B: the optional second driver lane moves from the deprecated `appium-windows-driver` and
  Microsoft WinAppDriver 1.2.1 to `appium-wincore-driver 6.2.5` on `appium 4.1.0`. The driver name,
  adapter, tools folder and CI job are now `wincore`. Both dependency-audit exceptions and all seven
  npm overrides are removed, as is `scripts/setup-winappdriver-ci.ps1`. Window switching is limited
  to windows the owned application process owns. Four cases for the removed second endpoint go and
  two session-option tests are added (framework unit suite `35 -> 33`, default CI gate `100 -> 98`).

### Added

- TB-MAINT-01 (Tranche 1 maintenance): root MIT `LICENSE` and README third-party boundary notice;
  direct `System.Text.Json 10.0.16` NuGet pin (0 NuGet advisories across all 10 projects);
  `tools/winappdriver` refresh (`appium 3.9.1`, `appium-windows-driver 6.3.1`, 7 targeted overrides
  eliminating all 28 non-bundled npm advisories) with two owner-approved 14-day policy exceptions
  (expiring `2026-12-29`) for upstream-deprecated bundled advisories tracked in `TB-07B`; weekly
  `.github/workflows/dependency-audit.yml` with `.github/dependency-audit-policy.json`,
  `scripts/DependencyAudit.psm1`, `scripts/invoke-dependency-audit.ps1`, 16 negative controls in
  `scripts/tests/Test-DependencyAudit.ps1`, and Node 24-compatible SHA-pinned GitHub Actions;
  teardown and process-discovery race fixes in `DesktopSession`, `NativeSession`,
  `WinAppDriverAdapter` (handle-leak fix and bounded `ERROR_PARTIAL_COPY` retry) and `run-bdd.ps1`
  with 6 new unit tests (framework unit suite `29 -> 35`, default CI gate `94 -> 100`); residual
  verdict-gate hardening (`Assert-BenchmarkSamples` for `flaui`, `Test-TrxEvidence.ps1` 18th case,
  explicit NUnit `TestCategory` filters, `git status` exit-code guard in `run-benchmarks.ps1`); and
  documentation/backlog reconciliation (Backlog v16, recording owner decision A7.1).

- TB-CAND-01 and TB-CAND-02 (P-15 negative controls): one shared TRX and benchmark-sample
  check (`scripts/TrxEvidence.psm1`) with a clear failure for each bad input, 17 script-level
  negative controls run first by `verify-ci.ps1`, and eight benchmark tests for the empty-sample
  exit code and the CLI guards. The default gate is now 94 tests.

- TB-08A: benchmark runner with native FlaUI/WinAppDriver routes, explicit
  in-memory mock, unavailable native Ranorex records, CSV/Markdown reports and
  environment/SUT provenance. Twelve harness tests extend the default gate to
  86 tests. Licensed native Ranorex and three-driver acceptance remain TB-08B.

- TB-07: optional Appium-backed WinAppDriver adapter, owned server lifecycle,
  driver selection and a separate unchanged-BDD parity CI job, verified with all ten scenarios passing.
  Thirteen endpoint/lifecycle cases extend the default gate to 74 tests.

- TB-06: symbol-specific ticker price questions, bounded Eventually observation
  polling, two repeating-cycle desktop scenarios and an expanded 61-test gate.

- TB-05: four cancellation/state BDD examples, verified row selection, guarded
  CancelOrder/SelectedOrder tasks and expanded 45-test CI gate.

- TB-04: Windows-hosted CI workflow, a reproducible 36-test gate with hang
  timeouts, exact-count checks, TRX artifacts and desktop diagnostics.
  Modal lookup now scopes AutomationId/name discovery to SUT windows to avoid
  desktop-wide UI Automation traversal.

- TB-03: four Reqnroll/NUnit desktop order-placement scenarios, PlaceOrder tasks,
  typed BlotterOrders observations and guarded combo-box selection.

- TB-02: Screenplay actor, ability, task and question contracts; desktop ability
  with guarded inspection; TommyTrader and AdamAuditor factories; core tasks,
  questions and 14 in-memory tests.

- TB-01: vendor-neutral driver/element contracts, locators, managed FlaUI.UIA3
  lifecycle, in-memory unit tests and an explicit native desktop smoke test.

- WPF trading blotter and FlaUI.UIA3 feasibility probe, delivered in commit
  `5ef2eb5` on 2026-09-18.
- Initial backlog and immutable Phase 0 implementation record, merged through PR #1.
- Onboarding README, project contract with explicit build gates, and reusable
  implementation-log template.

Additional driver adapters remain planned in
[the backlog](docs/backlog.md).
