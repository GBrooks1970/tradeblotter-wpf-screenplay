# Code Review: TradeBlotter WPF (tradeblotter-wpf-screenplay)

**Reviewer:** AI assistant (Antigravity Gemini 4)
**Date:** 2026-12-13T20:57Z
**Repository:** `GBrooks1970/tradeblotter-wpf-screenplay` (`main` at `b9bfbd7`)
**Backlog Authority:** [backlog.md](docs/backlog.md) (Version 13, updated 2026-12-13)
**Scope:** Full single-repository code review covering SUT, driver abstraction, FlaUI and WinAppDriver adapters, Screenplay core, Reqnroll BDD specs, benchmark harness, PowerShell/CI gates, dependencies, security, licence, and documentation.

---

## Table of Contents

1. [Executive Summary](01_EXECUTIVE_SUMMARY.md) - High-level verdict on design quality, code quality, highlights, pedagogical value, backlog alignment, validation scope, and recorded owner questions.
2. [Risks and Issues](02_RISKS_AND_ISSUES.md) - Twelve prioritised risks (2 HIGH, 6 MEDIUM, 4 LOW) with exact file/line evidence, impact analysis, remediation strategies, and explicit backlog contradictions.
3. [Project Reviews](03_PROJECT_REVIEWS/PROJECT_001_TradeBlotter_WPF.md) - Deep-dive review of the single repository across architecture, runtime lifecycle, waits, isolation, data/endpoint assumptions, deferred TB-08B scope, and test quality.
4. [Cross-Project Analysis](04_CROSS_PROJECT_ANALYSIS.md) - Cross-cutting analysis across all nine template dimensions (tool/code agnosticism, single source of truth, Screenplay parity, script design, documentation, logging, and test metrics).
5. [Recommendations](05_RECOMMENDATIONS.md) - Prioritised refactors, immediate next steps respecting the parked/approval workflow, and long-term project ideas.
6. [Architecture Assessment](06_ARCHITECTURE_ASSESSMENT.md) - Evaluation against Test Pyramid, SOLID, KISS, YAGNI, REST + OpenAPI (N/A), ISTQB test design techniques, and pedagogical comments.
7. [Migration Plans](07_MIGRATION_PLANS.md) - Phased plans for abstraction/contract consolidation, containerisation applicability (N/A for WPF UIA3), and GitHub Actions CI/security hardening.
8. [Annex: Dependency, Security, Licence and Validation Ledger](ANNEX/DEPENDENCY_SECURITY_AND_LICENCE.md) - Full `npm audit` and `dotnet list package --vulnerable` results, NuGet/npm inventory, secret scan, licence verification, and executed-vs-skipped command ledger.

---

## Structure Summary

This review follows the portfolio single-repository customisation of `templates/code-review.template.md`. The directory contains this master index (`00_*`), seven numbered core analysis files (`01_*` through `07_*`, with `03_PROJECT_REVIEWS/` containing a single `PROJECT_001_TradeBlotter_WPF.md` file), and one supporting annex (`ANNEX/DEPENDENCY_SECURITY_AND_LICENCE.md`) carrying full security audit and validation command outputs.

Every finding is grounded in current repository files at commit `b9bfbd7` and live non-UI validation runs executed on Windows with .NET SDK `10.0.405` (building `net9.0-windows`), PowerShell `7.6.11`, and npm `11.16.0`. Desktop UI automation suites (`TradeBlotter.Specs`, `DesktopSmokeTests`, `TradeBlotter.Probe`, and live benchmarks) were intentionally skipped per review rules and are clearly distinguished from executed checks.

---

## Key Findings

- **HIGH - Unpatched critical and high dependency vulnerabilities (contradicts docs and backlog):** `npm audit --package-lock-only --prefix tools/winappdriver` reports **18 vulnerabilities (2 critical, 9 high, 7 moderate)** including `shell-quote` command injection and superseded `morgan 1.12.0`; `dotnet list ... package --vulnerable --include-transitive` reports **2 high advisories** on transitive `System.Text.Json 10.0.11` across five projects referencing `Appium.WebDriver 9.0.0`. This directly contradicts [winappdriver-parity.md](docs/winappdriver-parity.md) (line 84) ("zero vulnerabilities") and [backlog.md](docs/backlog.md) (line 39, 345) ("0 HIGH-priority risks"). See [Risk 1](02_RISKS_AND_ISSUES.md#risk-1-unpatched-critical-and-high-dependency-vulnerabilities-in-npm-and-nuget-toolchains-high).
- **HIGH - Missing open-source licence on a public showcase repository:** The repository is public on GitHub (`licenseInfo: null`) with no root `LICENSE` file or licence declaration in [README.md](README.md) or `.csproj` manifests, leaving reuse rights undefined. See [Risk 2](02_RISKS_AND_ISSUES.md#risk-2-no-declared-open-source-licence-in-public-repository-high).
- **MEDIUM - Transitive FlaUI vendor coupling in the abstraction assembly:** [TradeBlotter.Framework.csproj](src/TradeBlotter.Framework/TradeBlotter.Framework.csproj) (line 8) bundles `FlaUI.UIA3 5.0.0` alongside `TradeBlotter.Framework.Abstractions`, pulling FlaUI transitively into Screenplay and WinAppDriver assemblies despite public-signature reflection checks. See [Risk 3](02_RISKS_AND_ISSUES.md#risk-3-abstraction-assembly-couples-consumers-transitively-to-flauiuia3-medium).
- **MEDIUM - Teardown and process-discovery race conditions:** [DesktopSession.cs](tests/TradeBlotter.Specs/Support/DesktopSession.cs) (line 38) calls `Process.GetProcessById` before `driver.Dispose()`, leaking driver/Appium sessions if the SUT exits early; [NativeSession.cs](src/TradeBlotter.Framework/FlaUI/NativeSession.cs) (lines 65-67) and [WinAppDriverAdapter.cs](src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs) (lines 76-89) contain related TOCTOU/handle-leak hazards. See [Risk 4](02_RISKS_AND_ISSUES.md#risk-4-teardown-and-process-discovery-race-conditions-can-leak-drivers-or-abort-cleanup-medium).
- **MEDIUM - Unverified verdict/benchmark gates and Screenplay/adapter testing gaps:** Hard-coded TRX counts and substring test filters lack negative-control proof (reinforcing unauthorised candidates `TB-CAND-01` and `TB-CAND-02`), [verify-ci.ps1](scripts/verify-ci.ps1) (line 66) omits the `samples.csv` native-row check enforced in [run-bdd.ps1](scripts/run-bdd.ps1) (lines 69-72), `WinAppDriverAdapter` lacks `DriverOptions` and unit tests for its XPath/selection logic, and `ValidationMessage` bakes expected text into its locator. See [Risks 5-7](02_RISKS_AND_ISSUES.md#risk-5-unverified-verdict-and-benchmark-gates-with-brittle-substring-filters-medium).

---

## Navigation Guide

- **Hiring managers and technical leads:** Start with [Executive Summary](01_EXECUTIVE_SUMMARY.md) and [Architecture Assessment](06_ARCHITECTURE_ASSESSMENT.md) for overall quality, engineering judgement, and Screenplay/CI credibility.
- **Engineers planning maintenance or unparking work:** Read [Risks and Issues](02_RISKS_AND_ISSUES.md) alongside [Recommendations](05_RECOMMENDATIONS.md) and [Migration Plans](07_MIGRATION_PLANS.md); cross-reference [Annex: Dependency, Security, Licence and Validation Ledger](ANNEX/DEPENDENCY_SECURITY_AND_LICENCE.md) for exact vulnerability advisories and command evidence.
- **QA automation engineers evaluating the codebase:** Read [Project Reviews](03_PROJECT_REVIEWS/PROJECT_001_TradeBlotter_WPF.md) and [Cross-Project Analysis](04_CROSS_PROJECT_ANALYSIS.md) for detailed review of Screenplay fidelity, desktop wait strategies, dual-driver parity, and ISTQB coverage gaps.

---

[Next: Executive Summary ->](01_EXECUTIVE_SUMMARY.md)
