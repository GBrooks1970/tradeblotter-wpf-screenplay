# TradeBlotter WPF

A C#/.NET 9 Windows desktop automation project built around a WPF trading blotter.
The repository contains the subject under test (SUT), a FlaUI.UIA3 feasibility
probe, a vendor-neutral driver contract with tested FlaUI and Appium WinCore adapters, and a
Screenplay core with trading and read-only auditing actors, and four Reqnroll
order-placement scenarios plus four cancellation/state examples and two ticker examples. A Windows CI workflow runs the complete verification
gate; [hosted acceptance evidence](docs/windows-ci.md) tracks TB-04 completion.

**Kanban board:** [backlog board](https://gbrooks1970.github.io/tradeblotter-wpf-screenplay/), generated from [`docs/backlog.md`](docs/backlog.md).

Start with the [SUT learning guide](src/TradeBlotter.Sut/README.md) for the
application's purpose, design, order flow, simulated behaviour and automation
support, illustrated with Mermaid diagrams and a guided exercise.

## Development Workflow

Backlog v20 parks TB-08B until a licensed Ranorex SDK is available and the owner resumes work.
Preserve the driver boundary and the historical implementation logs.

  - **What is authoritative now?** Read the [backlog](docs/backlog.md),
    [plan index](docs/implementation-plans/_index.md) and [local decisions](#local-decisions-and-checks).
    An older worklist or handover grants no new authority.
  - **Does the change need a plan?** Record the reason for routine inspection,
    planning, factual updates, handovers or corrections that preserve meaning.
    Existing checks still apply. For substantive work use the
    [plan template](docs/templates/implementation-plan.template.md), save and
    index the full proposal, present it and wait for explicit approval of that version.
  - **May work start or continue?** Record the owner, date, scope, version and
    merge authority. Commit the approved plan and index first. Recheck before
    starting, resuming, each loop and delegation. Stop on missing, stale,
    conflicting or withdrawn permission. When unattended, record the hold
    and next decision. For material changes preserve the old plan, link both
    versions and seek fresh approval.
  - **What proves delivery?** Run the checks below, including a failing control
    and recovery. Inspect [CI](.github/workflows/ci.yml) on the exact draft
    and integrated revisions. The owner decides each merge. Withdraw a failed
    draft or propose a reviewed revert and repeat affected checks.
  - **What remains?** Append commands, counts, skips, limitations, rollback
    and open decisions to Outcome. Verify integration and any deployment before
    dating delivery. Update the index and link [logs](docs/implementation-logs/)
    and handover evidence. Ask the maintainer for private records when needed.
    Keep public summaries role-based and usable from this checkout.

Track `approved` and `delivered` independently. Use `pending` before each starts,
`in-progress` during review or delivery and a quoted UTC date when achieved.
Stop on `blocked`, `deferred`, `rejected`, `cancelled` or `superseded`. Preserve
earned dates and record why work stopped. Recheck authority before continuing.
See the [workflow decision](docs/implementation-plans/2026-12-10_lifecycle-p7-b3-workflow.md).

### Local decisions and checks

Follow the [contract](docs/project-contract.md), [driver
decision](docs/adr/0001-driver-isolation-and-benchmark-evidence.md), [parking
log](docs/implementation-logs/2026-09-28_tb01-tb08a-delivery-and-parking.md) and [Windows CI
record](docs/windows-ci.md).

On Windows with .NET 9 run all six non-UI Release commands in the
[contract](docs/project-contract.md). Scan live documents for placeholders. Leave the SUT and
interactive probe stopped for local documentation checks. Inspect all three hosted jobs in
[CI](.github/workflows/ci.yml) and the weekly [dependency audit](.github/workflows/dependency-audit.yml).
Require `scripts/verify-ci.ps1` (including `Test-TrxEvidence.ps1` and `Test-DependencyAudit.ps1`)
and five fresh TRX reports (33 framework, 34 Screenplay, 10 BDD, one
native, 20 benchmark tests), verified FlaUI benchmark samples, native evidence, cleanup and the separate ten-scenario
[WinCore comparison](docs/wincore-parity.md). Label measured, simulated and
unavailable results separately.

## Prerequisites and build

Use Windows with the .NET 9 SDK. Run these commands from the repository root:

```powershell
dotnet build src/TradeBlotter.Sut/TradeBlotter.Sut.csproj --configuration Release
dotnet build probes/TradeBlotter.Probe/TradeBlotter.Probe.csproj --configuration Release
```

Builds restore NuGet dependencies as required. The probe pins FlaUI.UIA3 5.0.0.
These compile the SUT and historical probe. The [project contract](docs/project-contract.md)
also requires framework and Screenplay builds and in-memory unit tests.

To inspect the trading blotter interactively:

```powershell
dotnet run --project src/TradeBlotter.Sut/TradeBlotter.Sut.csproj --configuration Release --no-build
```

The probe source is in `probes/TradeBlotter.Probe/Program.cs`. Its current SUT path
discovery includes a portfolio-root-relative Debug build fallback; it is not yet
a portable repository-root smoke-test command. The recorded Phase 0 run does not
establish unattended or cloud CI support.

## Project records

- [Project contract](docs/project-contract.md): validation and working norms.
- [Backlog](docs/backlog.md): authoritative priorities and completion status.
- [Phase 0 implementation record](docs/implementation-logs/2026-09-18_phase-0-feasibility-probe-and-backlog-scaffolding.md): historical probe evidence.
- [Implementation-log template](docs/templates/implementation-log.template.md): reusable record for completed work.
- [Changelog](CHANGELOG.md): notable changes.

TB-01 delivers driver abstraction, TB-02 the Screenplay core and TB-03 order-placement
BDD. TB-04 adds Windows CI; the backlog governs its acceptance status and the
remaining Ranorex work with comparative
benchmarking. Some historical records link to sibling
portfolio documents; those links require the full portfolio workspace.

The project is registered in the portfolio and has a public landing entry.
See [driver usage and lifecycle](docs/driver-abstraction.md) for the TB-01 API.

See [Screenplay core and actor roles](docs/screenplay-core.md) for TB-02 usage.

See [order-placement BDD](docs/order-placement-bdd.md) for the four real-desktop scenarios and run command.

Run `./scripts/verify-ci.ps1` in PowerShell 7 on a Windows desktop to reproduce
the CI gate: the TRX and dependency-audit evidence tests, ten builds and 98 tests with TRX output and exact-count checks,
followed by verified FlaUI benchmark observations (3 measured PASS samples) and explicit mock/unavailable records.
A separate weekly [dependency-audit workflow](.github/workflows/dependency-audit.yml) audits `tools/wincore` npm packages and all ten `.NET` projects against `.github/dependency-audit-policy.json`.

See [benchmark harness and staged Ranorex delivery](docs/benchmark-harness.md)
for TB-08A commands, measurement definitions and the remaining TB-08B prerequisite.

See [order-cancellation BDD](docs/order-cancellation-bdd.md) for TB-05 selection safeguards and state-transition coverage.

See [price-ticker BDD](docs/price-ticker-bdd.md) for TB-06 deterministic cycles and bounded observation polling.

See [WinCore parity](docs/wincore-parity.md) for the optional Appium-backed driver and its hosted acceptance gate.

## Licence

Source code in this repository is licensed under the [MIT License](LICENSE).
This licence covers the original code and documentation authored here; it does
not grant rights to third-party packages (such as Appium and
`appium-wincore-driver`) or commercial third-party SDKs (such as Ranorex), which remain subject
to their respective terms.
