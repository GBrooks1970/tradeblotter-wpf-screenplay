# WinAppDriver protocol parity (TB-07)

The optional adapter implements the same driver contract as FlaUI. Driver choice
is confined to the BDD fixture's composition boundary: feature files, bindings,
Screenplay tasks and questions are unchanged. The default remains FlaUI.

```mermaid
flowchart LR
    B[Ten unchanged BDD examples] --> S[Screenplay]
    S --> I[IWindowsAutomationDriver]
    I --> F[FlaUI UIA3]
    I --> W[WinAppDriverAdapter]
    W --> C[Appium .NET 9.0.0]
    C --> A[Appium 3.9.1 / Windows driver 6.3.1]
    A --> M[Microsoft WinAppDriver 1.2.1]
    F --> U[Owned WPF SUT]
    M --> U
```

Modern [Appium .NET](https://github.com/appium/dotnet-client#winappdriver-notice)
uses W3C WebDriver. WinAppDriver's legacy protocol requires the
[Appium Windows proxy](https://github.com/appium/appium-windows-driver).
This verifies interoperability through that proxy; it does not claim that the
Microsoft server itself implements modern W3C WebDriver. Microsoft WinAppDriver
is no longer actively maintained, so FlaUI remains the default.

## Running the suite

Use Windows, PowerShell 7 and .NET 9. For WinAppDriver additionally install Node 24,
[Microsoft WinAppDriver 1.2.1](https://github.com/microsoft/WinAppDriver/releases/tag/v1.2.1)
at its default location and enable Windows Developer Mode. These machine settings
are manual prerequisites on personal workstations.

```powershell
npm ci --ignore-scripts --prefix tools/winappdriver
./scripts/run-bdd.ps1 --driver=flaui
./scripts/run-bdd.ps1 --driver=winappdriver
```

Run desktop suites sequentially. The script refuses occupied ports, starts its
own WinAppDriver on `127.0.0.1:4724` and Appium on `127.0.0.1:4723`, registers the
locked local Windows driver in a fresh isolated Appium home, and waits for both
status endpoints. It always stops its owned process trees, including on failure, and verifies that
no `TradeBlotter.Sut` process remains. It never attaches to or kills an existing
automation server.

Each scenario asks WinAppDriver to launch its SUT using the standard `app`
capability. The adapter rejects an existing exact-path instance, tracks the newly
launched process and checks its identity against the session root. Desktop suites
must run serially; multiple matching processes are an ownership error. Teardown closes the session and the owned application,
with a bounded forced exit fallback. Element wrappers reject use after their
session closes. Disabled elements reject interactions. Scenario teardown checks
that the owned SUT exited. Window and element lookup poll within bounded waits.

The earlier HWND-attachment approach left later SUT windows behind the runner
console despite reported focus. Application creation now belongs to WinAppDriver;
the adapter does not alter topmost flags or join another application's input queue.

Element-relative XPath is anchored to the element's native RuntimeId in the
session tree. Passing the shared `./*` expressions directly to WinAppDriver's
element endpoint returned no blotter rows, despite successful grid discovery.
The translation preserves the caller's scope without changing the shared queries.

Name locators use escaped XPath attributes because Selenium translates its
browser-oriented `By.Name` into CSS for element-scoped searches. Combo boxes use
keyboard navigation through the discovered option order: WPF logical item clicks
can return successfully without changing selection. The adapter verifies the
selected item's RuntimeId against `Selection` in the XML tree. WinAppDriver's
attribute endpoint returns null for that UIA pattern property, even when its
page source contains the selected identity.

`TRADEBLOTTER_DRIVER` can also select the fixture for direct `dotnet test` runs;
the script sets and restores it automatically. Unknown values fail immediately.
Direct WinAppDriver runs require both servers to be provisioned separately.

## Reproducibility and evidence

The [separate CI job](../.github/workflows/ci.yml) uses a fresh GitHub-hosted Windows
runner. Its [setup script](../scripts/setup-winappdriver-ci.ps1) refuses personal
or self-hosted environments, verifies the Microsoft MSI SHA-256 and signature,
installs it, and enables Developer Mode only on that disposable machine.
MSI SHA-256: `A76A8F4E44B29BAD331ACF6B6C248FCC65324F502F28826AD2ACD5F3C80857FE`.

NuGet and npm direct versions are pinned (`Appium.WebDriver 9.0.0` with a direct
`System.Text.Json 10.0.16` pin in `TradeBlotter.Framework.WinAppDriver.csproj`;
`appium 3.9.1` and `appium-windows-driver 6.3.1` with targeted overrides in
`tools/winappdriver/package.json`). A weekly [dependency-audit workflow](../.github/workflows/dependency-audit.yml)
audits both stacks against `.github/dependency-audit-policy.json` (`blockAtOrAbove: "high"`),
blocking all NuGet and non-bundled npm advisories. Because upstream
`appium-windows-driver@6.3.1` is deprecated and ships `bundleDependencies`
(`inBundle: true`), two owner-approved 14-day policy exceptions (expiring
`2026-12-29`) cover its bundled `shell-quote` and `follow-redirects` advisories
while follow-up item `TB-07B` tracks migration or retirement of the legacy proxy.
The proxy only listens on loopback.

Each BDD invocation produces a new ignored `TestResults/<driver>/<run-id>/`
directory. Exactly ten discovered, executed and passed scenarios are required;
skips or missing reports fail the gate. CI retains TRX and server logs for seven
days, including per-session UI trees and screenshots captured before teardown.
At the historical TB-07 baseline, the default FlaUI gate executed thirteen non-UI
WinAppDriver endpoint and lifecycle cases, bringing its total to 74 tests; see the
[project contract](project-contract.md) for current gate totals.

Hosted acceptance passed on 2026-09-21 at commit
`154486b6375f356cc964c0f4e22cc19cab5d6bb1` in both
[push run 35575448743](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/35575448743)
and [PR run 35575453754](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/35575453754).
The PR run records:

| Gate | Passed | Runner-reported test duration |
|---|---:|---:|
| Framework | 29/29 | 1.2168 seconds |
| Screenplay | 34/34 | 1.0231 seconds |
| FlaUI BDD | 10/10 | 28.2997 seconds |
| FlaUI native smoke | 1/1 | 7.2037 seconds |
| WinAppDriver BDD | 10/10 | 6.9040 minutes |

The parity TRX records total/executed/passed = 10, failed/notExecuted = 0.
Its UTC start and finish are `07:59:46.4047029` and `08:06:40.6898179`.
The suite covers four placement, four cancellation and two ticker scenarios.
Feature files, step bindings, Screenplay code and the SUT have no changes relative
to the TB-06 baseline. These timings describe this run, not a controlled benchmark.

Local Developer Mode was unavailable; local validation covers compilation,
endpoint/lifecycle tests and FlaUI regression. Native WinAppDriver acceptance
comes from the disposable hosted runners, not a local execution claim.

The initial hosted runs exposed relative XPath behaviour and console occlusion.
[Run 35526425875](https://github.com/GBrooks1970/tradeblotter-wpf-screenplay/actions/runs/35526425875)
passed the first native scenario but failed the other nine; its screenshots
distinguished console occlusion from an element-location or assertion error.
These failed runs are diagnostic evidence, not acceptance evidence.
