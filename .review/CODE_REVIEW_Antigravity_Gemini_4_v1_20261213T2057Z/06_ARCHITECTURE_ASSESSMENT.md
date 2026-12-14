# Architecture Assessment

[<- Back to Index](00_CODE_REVIEW_Antigravity_Gemini_4_v1_20261213T2057Z.md) | [Next: Migration Plans ->](07_MIGRATION_PLANS.md)

**Reviewer:** AI assistant (Antigravity Gemini 4)
**Date:** 2026-12-13T20:57Z

---

## 1. Test Pyramid

- **Overall shape:** The repository achieves a well-proportioned test pyramid for a desktop UI automation showcase: **75 fast, in-memory unit tests** (29 framework + 34 Screenplay + 12 benchmark harness) form a wide, sub-second base; **1 focused native integration smoke test** ([DesktopSmokeTests.cs](tests/TradeBlotter.Framework.Tests/DesktopSmokeTests.cs)) verifies raw UIA3 mechanics; and **10 end-to-end desktop BDD scenarios** ([TradeBlotter.Specs](tests/TradeBlotter.Specs/)) verify business journeys across both FlaUI and WinAppDriver.
- **Strong isolation of fast vs slow layers:** [docs/project-contract.md](docs/project-contract.md) (lines 7-14) deliberately isolates six fast non-UI build/unit gates (63 tests executing in ~11.5 seconds locally) from the interactive desktop suites (running in ~2-6 minutes on hosted Windows CI).
- **Gaps in the pyramid base:**
  - `TradeBlotter.Sut` has zero unit tests because order validation and state transitions live inside WPF code-behind ([OrderEntryDialog.xaml.cs](src/TradeBlotter.Sut/OrderEntryDialog.xaml.cs) lines 31-70; [MainWindow.xaml.cs](src/TradeBlotter.Sut/MainWindow.xaml.cs) lines 93-114) rather than a decoupled domain/ViewModel service.
  - `PlaceOrder`, `BlotterOrders`, `ValidationMessage`, and `WinAppDriverAdapter` translation logic lack unit tests, pushing their sole verification up to slow E2E desktop runs.
  - PowerShell verdict scripts (`verify-ci.ps1`, `run-bdd.ps1`) sit outside any automated test tier (`TB-CAND-01`).

---

## 2. SOLID Principles

- **Single Responsibility Principle (SRP) -- Mostly strong, two weak spots:**
  - Strong: `By`, `DriverOptions`, `Actor`, `BrowseTheDesktop`, `Eventually<T>`, `TickerPrice`, `BenchmarkRunner`, `EngineCatalog`, and `Reports` each own one clear responsibility.
  - Weak: [TradeBlotter.Framework.csproj](src/TradeBlotter.Framework/TradeBlotter.Framework.csproj) combines vendor-neutral contracts and the FlaUI adapter in one deployable unit; [MainWindow.xaml.cs](src/TradeBlotter.Sut/MainWindow.xaml.cs) combines UI event wiring, seeding, order ID sequencing, cancellation rules, and ticker scheduling (deliberately kept compact for SUT pedagogy, as explained in [src/TradeBlotter.Sut/README.md](src/TradeBlotter.Sut/README.md) lines 46-50).
- **Open/Closed Principle (OCP) -- Good in Screenplay, rigid in composition switches:**
  - Strong: New tasks (`ITask`), questions (`IQuestion<T>`), abilities (`IAbility`), and driver adapters (`IWindowsAutomationDriver`) can be added without modifying `Actor` or existing step definitions.
  - Gap: Driver resolution uses hard-coded `switch` expressions in both [DesktopSession.cs](tests/TradeBlotter.Specs/Support/DesktopSession.cs) (lines 23-28) and [EngineCatalog.cs](tools/TradeBlotter.Benchmarks/EngineCatalog.cs) (lines 9-16) -- acceptable at 2-3 drivers, though adding TB-08B requires touching both locations.
- **Liskov Substitution Principle (LSP) -- Strong functionally, subtle contract divergence:**
  - Strong: `FlaUiDriverAdapter` and `WinAppDriverAdapter` are genuinely substitutable across all 10 unchanged BDD scenarios.
  - Subtle gaps: `WinAppDriverAdapter.SwitchToWindow` throws `NullReferenceException` instead of `ArgumentNullException` on a null locator ([WinAppDriverAdapter.cs](src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs) line 166 vs [FlaUiDriverAdapter.cs](src/TradeBlotter.Framework/FlaUI/FlaUiDriverAdapter.cs) line 53); `MockBenchmarkDriver` throws `NotSupportedException` for `Click`/`Type`/`Select`/`SwitchToWindow` ([MockBenchmarkDriver.cs](tools/TradeBlotter.Benchmarks/MockBenchmarkDriver.cs) lines 27-31), which is an intentional LSP break documented explicitly to forbid accidental BDD use.
- **Interface Segregation Principle (ISP) -- Good:**
  - `IDesktopObservation` ([BrowseTheDesktop.cs](src/TradeBlotter.Screenplay/Abilities/BrowseTheDesktop.cs) lines 6-15) cleanly segregates read-only inspection from mutable `IAutomationElement` operations, preventing read-only consumers (`AdamAuditor`) from depending on click/type/select methods.
  - `IWindowsAutomationDriver` (9 members) and `IAutomationElement` (11 members) remain focused and lean without bloated browser-style APIs.
- **Dependency Inversion Principle (DIP) -- Met in source signatures, violated in package graph:**
  - High-level Screenplay and BDD specs depend only on `IWindowsAutomationDriver` and `By` in source code.
  - However, because `TradeBlotter.Framework.csproj` packages `FlaUI.UIA3` directly alongside `Abstractions/`, high-level modules still carry a transitive binary dependency on a concrete vendor library (Risk 3). Splitting `TradeBlotter.Framework.Abstractions` from `TradeBlotter.Framework.FlaUI` resolves this completely.

---

## 3. KISS (Keep It Simple, Stupid)

- **High simplicity score across core abstractions:** [Actor.cs](src/TradeBlotter.Screenplay/Actor.cs) is 50 lines, [By.cs](src/TradeBlotter.Framework/Abstractions/By.cs) is 22 lines, [Eventually.cs](src/TradeBlotter.Screenplay/Questions/Eventually.cs) is 43 lines, and [BenchmarkRunner.cs](tools/TradeBlotter.Benchmarks/BenchmarkRunner.cs) is 95 lines. There is no over-engineered DI container, custom reflection framework, or speculative abstraction layer.
- **Pragmatic desktop solutions:** Using Appium's Windows driver as a pinned local W3C proxy rather than reimplementing legacy JSONWP HTTP serialisation inside C# keeps [WinAppDriverAdapter.cs](src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs) concise (292 lines) and maintainable.
- **Avoidable complexity spots:** Duplicating `.csproj` build commands across 10 loop iterations in [verify-ci.ps1](scripts/verify-ci.ps1) instead of a `.sln`, and splitting initial blotter snapshot capture across three separate step classes instead of a shared scenario context.

---

## 4. YAGNI (You Aren't Gonna Need It)

- **Strong YAGNI discipline:** No speculative Ranorex adapter stubs, fake IPC bridges, Dockerfiles, or multi-target hacks were built ahead of licensed SDK availability (`TB-08B`). [ADR 0001](docs/adr/0001-driver-isolation-and-benchmark-evidence.md) (lines 30-31) explicitly documents deferring bridge vs multi-targeting decisions until real runtime evidence exists.
- **Minor unused surface:** [DesktopTasks.cs](src/TradeBlotter.Screenplay/Tasks/DesktopTasks.cs) defines `ClickElement`, `EnterText`, `SwitchWindow`, `SelectOption`, and `CloseApplication`, and [DesktopQuestions.cs](src/TradeBlotter.Screenplay/Questions/DesktopQuestions.cs) defines `TextOf` and `CountOf` -- only `LaunchApplication` is used by `TradeBlotter.Specs`, while the others are exercised only in `ScreenplayTests.cs` because `PlaceOrder`/`CancelOrder` bypass them. Either compose composite tasks from these atomic tasks or document them explicitly as the reusable foundation toolkit.

---

## 5. REST + OpenAPI

N/A - TradeBlotter WPF has no application REST API or OpenAPI contract; it automates a standalone Windows Presentation Foundation desktop executable through UIA3 (`FlaUI.UIA3`) and an optional local W3C WebDriver/Appium loopback proxy (`WinAppDriver`).

---

## 6. ISTQB Strategies

- **Equivalence Partitioning (EP) -- Partial:**
  - Covered: Valid `LIMIT` and `MARKET` order classes; invalid quantity (`0`) and non-numeric price (`"bad"`); two ticker symbols (`EUR/USD`, `GBP/USD`); local vs non-local WinAppDriver endpoints (`https`, non-loopback host, credentials, malformed URL).
  - Gaps: Negative integer quantities (`-100`), non-numeric quantities (`"abc"`), empty strings (`""`), `USD/JPY` and `USD/CHF` order entry, and zero/negative LIMIT prices (`0`, `-1.0850`).
- **Boundary Value Analysis (BVA) -- Weak on SUT inputs, strong on framework options:**
  - Strong on framework/harness options: [DriverTests.cs](tests/TradeBlotter.Framework.Tests/DriverTests.cs) (lines 202-203) tests `TimeSpan.Zero` and `> int.MaxValue ms`; [TickerScreenplayTests.cs](tests/TradeBlotter.Screenplay.Tests/TickerScreenplayTests.cs) (lines 87-91) tests `0` and `-1` ms timing boundaries; [BenchmarkTests.cs](tests/TradeBlotter.Benchmarks.Tests/BenchmarkTests.cs) (lines 73-77) tests `Repetitions=0`, `Lookups=0`, `Warmups=-1` (though upper bounds `101`, `1001`, `11` are untested).
  - Weak on SUT domain boundaries: `Quantity = 1` (minimum valid), `Quantity = 0` (tested), `Quantity = -1` (untested), `Quantity = int.MaxValue` / overflow (untested), and `LimitPrice = 0` / `-0.0001` (untested and currently accepted by [OrderEntryDialog.xaml.cs](src/TradeBlotter.Sut/OrderEntryDialog.xaml.cs) lines 45-50).
- **Decision Table Testing -- Implicit in order validation and benchmark exit codes:**
  - `BenchmarkRunner.ExitCode` has a crisp 3-condition decision table (`empty`, `ERROR`, `UNAVAILABLE` x `allowUnavailable`), though the `empty` branch is currently untested (`TB-CAND-02`).
  - Order submission (`OrderType` x `Quantity validity` x `LimitPrice validity`) is partially covered; missing `MARKET` with disabled/empty price edge check confirming disabled `TxtLimitPrice` is truly ignored and read-only.
- **State Transition Testing -- Strongest ISTQB technique in the suite:**
  - [OrderCancellation.feature](tests/TradeBlotter.Specs/Features/OrderCancellation.feature) (lines 12-17) covers all four seeded states (`PENDING -> CANCELLED`, `PARTIAL -> CANCELLED`, `FILLED -> FILLED`, `CANCELLED -> CANCELLED`), verifies filled-quantity preservation, verifies full-blotter invariance, and tests repeated idempotent cancellation transitions.
  - [DriverTests.cs](tests/TradeBlotter.Framework.Tests/DriverTests.cs) (lines 153-180) tests driver lifecycle states (`Unlaunched -> Launched -> Closed -> Relaunched -> Disposed`) and stale-element invalidation across sessions.
- **Use Case Testing -- Good:**
  - End-to-end trader and auditor journeys cover realistic workflows (submit order -> audit blotter -> reject invalid -> dismiss modal -> verify unchanged blotter; select order -> cancel -> audit; monitor live ticker -> confirm desktop responsiveness).

---

## 7. Pedagogical Comments

- **High-value "why" comments in tricky infrastructure code:**
  - [NativeSession.cs](src/TradeBlotter.Framework/FlaUI/NativeSession.cs) (lines 42-43) clearly explains why window discovery avoids desktop-wide UIA scans.
  - [WinAppDriverAdapter.cs](src/TradeBlotter.Framework.WinAppDriver/WinAppDriverAdapter.cs) (lines 65-66, 136-141, 277-281) concisely documents Selenium Name-to-CSS pitfalls, `RuntimeId` XPath anchoring, WPF logical ComboBox selection quirks, and XML `Selection` attribute behaviour.
  - [Eventually.cs](src/TradeBlotter.Screenplay/Questions/Eventually.cs) (line 39) explains keeping UIA calls on the caller thread.
  - [run-bdd.ps1](scripts/run-bdd.ps1) (lines 67-68) and [Reports.cs](tools/TradeBlotter.Benchmarks/Reports.cs) (line 32) explain fail-closed evidence invariants.
- **Outstanding companion prose:** [src/TradeBlotter.Sut/README.md](src/TradeBlotter.Sut/README.md) is exemplary pedagogical engineering documentation for mid-level QA and software engineers.
- **Opportunities to improve:** Public Screenplay tasks/questions (`PlaceOrder`, `CancelOrder`, `BlotterOrders`, `DesktopTasks`, `DesktopQuestions`) and `IWindowsAutomationDriver` members have sparse XML doc comments (`/// <summary>`), leaving method-level behavioural contracts (for example, whether `Select` waits or throws on missing items) documented only in external Markdown files rather than IDE tooltips.

---

[<- Previous: Recommendations](05_RECOMMENDATIONS.md) | [Back to Index](00_CODE_REVIEW_Antigravity_Gemini_4_v1_20261213T2057Z.md) | [Next: Migration Plans ->](07_MIGRATION_PLANS.md)
