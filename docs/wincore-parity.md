# WinCore protocol parity (TB-07, TB-07B)

The optional adapter implements the same driver contract as FlaUI. Driver choice
is confined to the BDD fixture's composition boundary: feature files, bindings,
Screenplay tasks and questions are unchanged. The default remains FlaUI.

```mermaid
flowchart LR
    B[Ten unchanged BDD examples] --> S[Screenplay]
    S --> I[IWindowsAutomationDriver]
    I --> F[FlaUI UIA3]
    I --> W[WinCoreDriverAdapter]
    W --> C[Appium .NET 9.0.0]
    C --> A[Appium 4.1.0 / WinCore driver 6.2.5]
    F --> U[Owned WPF SUT]
    A --> U
```

[WinCore](https://github.com/appium/appium-wincore-driver) is the official replacement
for the deprecated Appium Windows driver. It talks to Windows UI Automation itself, so
it needs no Microsoft WinAppDriver, no second server and no Developer Mode. Both
engines therefore use UI Automation: the lane shows that the tests do not depend on
one client or protocol, not that they are independent of UI Automation.

## Running the suite

Use Windows, PowerShell 7, .NET 9 and Node 24.15 or later.

```powershell
npm ci --ignore-scripts --prefix tools/wincore
./scripts/run-bdd.ps1 --driver=flaui
./scripts/run-bdd.ps1 --driver=wincore
```

Run desktop suites sequentially. They take over the mouse and keyboard. The script
refuses an occupied port, registers the locked local driver in a fresh isolated Appium
home, starts its own Appium on `127.0.0.1:4723` and waits for its status endpoint. It
always stops its owned process tree, including on failure, and verifies that no
`TradeBlotter.Sut` process remains. It never attaches to or kills an existing server.

`TRADEBLOTTER_DRIVER` can also select the fixture for direct `dotnet test` runs; the
script sets and restores it. Unknown values fail immediately. Direct WinCore runs need
an Appium server provisioned separately.

## How the adapter behaves

- **Ownership.** The driver launches the SUT through the standard `app` capability. The
  adapter rejects an existing exact-path instance, tracks the new process and checks its
  identity against the session root. Teardown closes the session and the application,
  with a bounded forced exit fallback.
- **Windows.** WinCore lists every titled window on the desktop, and switching brings a
  window to the foreground. The adapter only switches to windows owned by its SUT process.
  It identifies a window by its own AutomationId or name, because WinCore's id search
  covers descendants and not the window itself.
- **Relative XPath.** `./` queries are anchored to the parent's native RuntimeId in the
  session tree, so they cannot match outside it.
- **Control view.** WinCore evaluates XPath over the raw UI Automation tree. In the
  blotter that adds a row header and a details presenter to each row's seven cells. The
  adapter keeps only control-view elements, which is what FlaUI returns.
- **Names.** Name locators use escaped XPath attributes, because Selenium turns its
  `By.Name` into CSS.
- **Combo boxes.** The adapter steps through the options from the keyboard, then checks
  the text WinCore reports from the combo box's UI Automation selection. That is the
  option actually selected, so a wrong choice fails.

Element wrappers reject use after their session closes. Disabled elements reject
interactions. Window and element lookup poll within bounded waits.

## Security and reproducibility

Both npm packages are pinned exactly in `tools/wincore/package.json` and locked with
integrity hashes. There are no overrides and no audit exceptions. A weekly
[dependency audit](../.github/workflows/dependency-audit.yml) checks npm and NuGet
against `.github/dependency-audit-policy.json` (`blockAtOrAbove: "high"`).

- WinCore ships some dependencies inside its package, where npm overrides cannot reach.
  The remedy for a future advisory there is a newer WinCore release.
- Any client that can reach the Appium server can ask WinCore to run PowerShell. The
  server listens on loopback only, the adapter rejects any other endpoint, and no
  optional insecure feature is enabled.

Each BDD invocation produces a new ignored `TestResults/<driver>/<run-id>/` directory.
Exactly ten discovered, executed and passed scenarios are required; skips or missing
reports fail the gate. The [separate CI job](../.github/workflows/ci.yml) runs on a fresh
GitHub-hosted Windows runner and keeps TRX, server logs, UI trees and screenshots for
seven days.

## Evidence

Hosted runs on 2026-12-24 for the TB-07B pull request:

| Run | Commit | WinCore result |
|---|---|---|
| [51658396798](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51658396798) | `d57522e` | Failed, 0 of 10: rows returned nine children, not seven. Led to the control-view rule |
| [51658926255](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51658926255) | `d27c692` | Passed, 10 of 10, with three measured samples |
| [51659493339](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/51659493339) | `699176c` | Failed on purpose, 6 of 10. With the wrong option picked, all four placement scenarios stopped at the selection check |

The control was then reverted. In the passing run the ten scenarios took 89 seconds
from TRX start to finish. That run's benchmark, one warmup and three measured
processes per adapter on the same runner, recorded these medians:

| Adapter | Startup ms | Lookup mean ms | SUT working set MiB |
|---|---:|---:|---:|
| FlaUI | 588.8671 | 81.8414 | 108.8945 |
| WinCore | 1291.1728 | 79.2989 | 110.6914 |

These describe one run. They are not a controlled ranking and must not be compared with
the September figures, which came from another runner image.

The WinAppDriver evidence from September 2026 is kept in the
[previous version of this page](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/blob/ce6f62c/docs/winappdriver-parity.md)
and the [benchmark archive](benchmark-harness.md#stage-a-acceptance-2026-09-21).
