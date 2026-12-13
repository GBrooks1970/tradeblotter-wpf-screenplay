# Annex: Dependency, Security, Licence and Validation Ledger

[<- Back to Index](../00_CODE_REVIEW_Antigravity_Gemini_4_v1_20261213T2057Z.md)

**Reviewer:** AI assistant (Antigravity Gemini 4)
**Date:** 2026-12-13T20:57Z
**Commit Audited:** `b9bfbd7fc0391bda5a9bd94a6a8d02a8a7c01164` (`main` / `origin/main`)
**Local Environment:** Windows, .NET SDK `10.0.405` (targeting `net9.0-windows`), PowerShell `7.6.11`, npm `11.16.0`

---

## 1. Local Validation Commands Executed vs Skipped

Per [docs/project-contract.md](docs/project-contract.md) (lines 7-14) and unattended review rules, ONLY the six non-UI .NET Release gates plus read-only security/vulnerability audits were executed. No live WPF desktop windows, FlaUI UI sessions, or WinAppDriver servers were launched.

### Executed Commands

| # | Command | Result | Key Metrics |
|---|---|---|---|
| 1 | `dotnet build src/TradeBlotter.Sut/TradeBlotter.Sut.csproj --configuration Release` | PASS (exit 0) | 0 warnings, 0 errors (8.73 s) |
| 2 | `dotnet build probes/TradeBlotter.Probe/TradeBlotter.Probe.csproj --configuration Release` | PASS (exit 0) | 0 warnings, 0 errors (7.92 s) |
| 3 | `dotnet build src/TradeBlotter.Framework/TradeBlotter.Framework.csproj --configuration Release` | PASS (exit 0) | 0 warnings, 0 errors (7.65 s) |
| 4 | `dotnet test tests/TradeBlotter.Framework.Tests/TradeBlotter.Framework.Tests.csproj --configuration Release --filter FullyQualifiedName~DriverTests --logger "console;verbosity=normal"` | PASS (exit 0) | 29/29 passed, 0 failed, 0 skipped (6.7455 s) |
| 5 | `dotnet build src/TradeBlotter.Screenplay/TradeBlotter.Screenplay.csproj --configuration Release` | PASS (exit 0) | 0 warnings, 0 errors (5.76 s) |
| 6 | `dotnet test tests/TradeBlotter.Screenplay.Tests/TradeBlotter.Screenplay.Tests.csproj --configuration Release --logger "console;verbosity=normal"` | PASS (exit 0) | 34/34 passed, 0 failed, 0 skipped (4.7616 s) |
| 7 | `dotnet list <csproj> package --vulnerable --include-transitive` (all 10 `.csproj` files) | FINDINGS (exit 0 on all 10 after retry on transient MSBuild node crash in Benchmarks) | 5 clean; 5 report 2 High advisories on transitive `System.Text.Json 10.0.11` |
| 8 | `npm audit --package-lock-only --prefix tools/winappdriver` | FINDINGS (exit 1) | 18 vulnerabilities (2 critical, 9 high, 7 moderate) |
| 9 | `git grep -n -i -E "(password|secret|api[_-]?key|token|private[_-]?key|-----BEGIN|ghp_|gho_|AKIA)" -- . ':!tools/winappdriver/package-lock.json'` | PASS (clean) | 1 test-fixture URL match only (`WinAppDriverTests.cs:12`) |
| 10 | `gh repo view GBrooks1970/tradeblotter-wpf-screenplay --json licenseInfo,defaultBranchRef,visibility,isArchived` | OBSERVED | `visibility: PUBLIC`, `licenseInfo: null`, `isArchived: false` |
| 11 | `gh run view 49120024386 --json jobs,status,conclusion,headSha,createdAt` | OBSERVED | Latest `main` run (`b9bfbd7`, 2026-12-13T14:13:14Z): `success` on both `Build and verify WPF desktop` and `WinAppDriver BDD parity` |

### Intentionally Skipped Suites (Not Executed Locally)

- `tests/TradeBlotter.Specs/TradeBlotter.Specs.csproj` (10 Reqnroll real-WPF BDD scenarios -- desktop UI automation skipped).
- `tests/TradeBlotter.Framework.Tests/TradeBlotter.Framework.Tests.csproj --filter FullyQualifiedName~DesktopSmokeTests` (1 explicit native FlaUI smoke test -- desktop UI automation skipped).
- `probes/TradeBlotter.Probe/TradeBlotter.Probe.csproj` runtime execution (historical interactive Phase 0 UI probe -- skipped).
- `tests/TradeBlotter.Benchmarks.Tests/TradeBlotter.Benchmarks.Tests.csproj` (12 unit tests -- skipped to adhere strictly to the six non-UI commands in `docs/project-contract.md` `## Gates`).
- `./scripts/verify-ci.ps1`, `./scripts/run-bdd.ps1`, and `./scripts/run-benchmarks.ps1` (all launch live desktop UI automation -- skipped).

---

## 2. NuGet Package Inventory and Vulnerability Audit

No NuGet lockfile (`packages.lock.json`) or `Directory.Packages.props` exists. Direct package pins across all 10 `.csproj` files:

| Project | Direct Packages | Vulnerability Audit (`--include-transitive`) |
|---|---|---|
| [TradeBlotter.Sut.csproj](src/TradeBlotter.Sut/TradeBlotter.Sut.csproj) | None | Clean (0 vulnerabilities) |
| [TradeBlotter.Probe.csproj](probes/TradeBlotter.Probe/TradeBlotter.Probe.csproj) | `FlaUI.UIA3 5.0.0` | Clean (0 vulnerabilities) |
| [TradeBlotter.Framework.csproj](src/TradeBlotter.Framework/TradeBlotter.Framework.csproj) | `FlaUI.UIA3 5.0.0` | Clean (0 vulnerabilities) |
| [TradeBlotter.Screenplay.csproj](src/TradeBlotter.Screenplay/TradeBlotter.Screenplay.csproj) | None (refs `Framework`) | Clean (0 vulnerabilities) |
| [TradeBlotter.Screenplay.Tests.csproj](tests/TradeBlotter.Screenplay.Tests/TradeBlotter.Screenplay.Tests.csproj) | `Microsoft.NET.Test.Sdk 17.14.1`, `NUnit 4.2.2`, `NUnit3TestAdapter 5.0.0` | Clean (0 vulnerabilities) |
| [TradeBlotter.Framework.WinAppDriver.csproj](src/TradeBlotter.Framework.WinAppDriver/TradeBlotter.Framework.WinAppDriver.csproj) | `Appium.WebDriver 9.0.0` | **2 High** (`System.Text.Json 10.0.11`) |
| [TradeBlotter.Framework.Tests.csproj](tests/TradeBlotter.Framework.Tests/TradeBlotter.Framework.Tests.csproj) | `Microsoft.NET.Test.Sdk 17.14.1`, `NUnit 4.2.2`, `NUnit3TestAdapter 5.0.0` (refs `WinAppDriver`) | **2 High** (`System.Text.Json 10.0.11`) |
| [TradeBlotter.Specs.csproj](tests/TradeBlotter.Specs/TradeBlotter.Specs.csproj) | `Microsoft.NET.Test.Sdk 17.14.1`, `NUnit 4.2.2`, `NUnit3TestAdapter 5.0.0`, `Reqnroll.NUnit 3.3.4` (refs `WinAppDriver`) | **2 High** (`System.Text.Json 10.0.11`) |
| [TradeBlotter.Benchmarks.csproj](tools/TradeBlotter.Benchmarks/TradeBlotter.Benchmarks.csproj) | None (refs `WinAppDriver`) | **2 High** (`System.Text.Json 10.0.11`) |
| [TradeBlotter.Benchmarks.Tests.csproj](tests/TradeBlotter.Benchmarks.Tests/TradeBlotter.Benchmarks.Tests.csproj) | `Microsoft.NET.Test.Sdk 17.14.1`, `NUnit 4.2.2`, `NUnit3TestAdapter 5.0.0` (refs `Benchmarks`) | **2 High** (`System.Text.Json 10.0.11`) |

Advisories reported by `dotnet list ... package --vulnerable --include-transitive`:
- `System.Text.Json 10.0.11` (High): `https://github.com/advisories/GHSA-jhxf-6qff-p2jg`
- `System.Text.Json 10.0.11` (High): `https://github.com/advisories/GHSA-mr7c-36pq-2g89`

---

## 3. npm Dependency Inventory and Vulnerability Audit (`tools/winappdriver/`)

Manifest: [tools/winappdriver/package.json](tools/winappdriver/package.json) (lines 10-16) pins `appium 3.7.0`, `appium-windows-driver 6.3.0`, and override `morgan 1.12.0` (`engines: node >=24.0.0, npm >=10`).
Lockfile: [tools/winappdriver/package-lock.json](tools/winappdriver/package-lock.json) (last refreshed 2026-09-21).

Live `npm audit --package-lock-only --prefix tools/winappdriver` output summary (**18 vulnerabilities: 2 critical, 9 high, 7 moderate**, exit code 1):

| Package | Vulnerable Range | Severity | Advisory URLs (Representative) | Fix Path |
|---|---|---|---|---|
| `shell-quote` (2 paths) | `1.8.4 - 1.10.0` | **Critical** | `GHSA-pqg4-j6r4-53mv` (command injection) | `npm audit fix` |
| `axios` (via `appium`, `@appium/*`) | `1.0.0 - 1.19.0` | **High** | 12 advisories incl. `GHSA-vh66-26gq-q6x8`, `GHSA-9fr6-4gfg-395g`, `GHSA-r4gj-5m52-g5wh` | `appium@3.9.1` (`--force` / upgrade pin) |
| `ws` (via `appium`) | `8.0.0 - 8.22.2` | **High** | `GHSA-37g9-w4hg-h9qr` (DoS) | `appium@3.9.1` |
| `sharp` | `<0.35.5` | **High** | `GHSA-wq5f-xc86-pv6w` (librsvg CVE-2026-96889) | `npm audit fix` |
| `body-parser` | `2.0.0 - 2.3.0` | **High** | `GHSA-27r3-jxmh-p828` (DoS) | `npm audit fix` |
| `follow-redirects` (2 paths) | `1.16.0 - 1.16.1` | **High** | `GHSA-q3jh-wrc6-jgq8`, `GHSA-8r9p-f939-6h3c`, `GHSA-mrwp-f3q8-3g9p` | `npm audit fix` |
| `morgan` | `<1.12.1` | **Moderate** | `GHSA-9f6g-j8ch-79g4` (log injection; supersedes `1.12.0` override) | `npm audit fix` / bump override |
| `fast-uri` | `3.0.0 - 3.1.8` | **Moderate** | `GHSA-w74x-v6f9-j3xg`, `GHSA-xhq7-xmqj-769h`, `GHSA-wjr9-j795-jxcr`, `GHSA-333x-w4r6-6crp` | `npm audit fix` |
| `glob` | `<=14.0.5` | **Moderate** | `GHSA-3g3m-2fjr-6pw4`, `GHSA-qxr8-q827-836c`, `GHSA-c6wh-w8c3-cv3g` | `npm audit fix` |
| `minimatch` (via `readdir-glob`/`archiver`) | `7.0.0 - 11.0.7` | **Moderate** | `GHSA-g3hv-75wg-m249`, `GHSA-c859-jr93-m5j4` | `npm audit fix` |
| `qs` | `6.7.0 - 6.16.0` | **Moderate** | `GHSA-6pq8-jhm2-2vcw` | `npm audit fix` |

---

## 4. Secret, Injection Surface, and Licence Audit

- **Secrets committed to tree:** None detected. The sole secret-pattern hit in tracked source/docs is the negative unit-test fixture `"http://user:secret@127.0.0.1:4723"` in [WinAppDriverTests.cs](tests/TradeBlotter.Framework.Tests/WinAppDriverTests.cs) (line 12).
- **Unsafe-input and injection surfaces:**
  - `WinAppDriverAdapter` properly escapes Name strings via `XPathLiteral` ([WinAppDriverAdapter.cs](src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs) lines 110-115), validates `RuntimeId` characters strictly to ASCII digits, dots, and hyphens before interpolating into XPath (line 145), and enforces credential-free `http://127.0.0.1` loopback URLs (lines 28-34).
  - `Reports.cs` escapes quotes in CSV and pipe/newline characters in Markdown ([Reports.cs](tools/TradeBlotter.Benchmarks/Reports.cs) lines 9-10).
  - `scripts/setup-winappdriver-ci.ps1` restricts execution to disposable GitHub-hosted runners and validates both SHA-256 and Authenticode signatures before installing the external MSI (lines 4-10).
  - `.github/workflows/ci.yml` runs `npm ci --ignore-scripts` (line 64), disables persisted checkout credentials (`persist-credentials: false`), pins all actions to full commit SHAs, and grants least-privilege `contents: read`.
  - Residual external-input risk: `By.XPath` passes caller-provided XPath expressions directly to UIA/WinAppDriver (expected by design for test authors, not exposed to untrusted external users); `shell-quote` critical advisory resides in transitive Appium proxy dependencies (see Section 3).
- **Declared licence:** **NONE.** No `LICENSE` file exists in the repository, GitHub `licenseInfo` is `null`, and neither `README.md` nor any `.csproj` declares a licence. Note also that Microsoft WinAppDriver 1.2.1 is an external binary (unmaintained upstream) and Ranorex (`TB-08B`) is a commercial licensed SDK.

---

[<- Previous: Migration Plans](../07_MIGRATION_PLANS.md) | [Back to Index](../00_CODE_REVIEW_Antigravity_Gemini_4_v1_20261213T2057Z.md)
