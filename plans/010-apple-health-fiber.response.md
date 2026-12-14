# Response to 010-apple-health-fiber

## Status
Done — all nine acceptance criteria pass on the simulator, including real fiber read from the simulator's Health app; 79 tests pass; no open questions.

## Changes
- `Kakokite/Kakokite.entitlements` (new, made by Xcode's `AddEntitlement` tool) — `com.apple.developer.healthkit` = true and nothing else.
- `Kakokite.xcodeproj/project.xcproj` — two new build settings on the `Kakokite` target, both written by Xcode's own tools: `CODE_SIGN_ENTITLEMENTS = Kakokite/Kakokite.entitlements` (no configuration condition, so Debug and Release) and `INFOPLIST_KEY_NSHealthShareUsageDescription` with the plan's text. Nothing else in the file changed: team, bundle ID, signing style and versions are as they were. HealthKit links automatically from `import HealthKit`; no framework entry was needed.
- `Kakokite/Trends/HealthKitFiberSource.swift` (new) — `HealthKitFiberSource`, the only file that imports HealthKit. Reads `dietaryFiber` daily sums with a statistics collection query (one-day interval anchored at the calendar's start of day, grams); share set is empty; errors become `.noData` and are never logged.
- `Kakokite/Trends/FiberSource.swift` — the pure `FiberAvailability.resolve(healthAvailable:needsRequest:dailyGrams:)`; `makeFiberSource()` returns `HealthKitFiberSource` for real data; comments brought up to date. `UnavailableFiberSource` stays.
- `Kakokite/Trends/TrendsView.swift` — `hasEntries()` instead of `allEntries()`; for 1 year the fiber chart has one bar per week (the existing weekly average) under the heading "Fiber per day, weekly average"; both charts' leading axis numbers sit in a space two digits wide, so the plots start at the same place; new private `FiberBar`.
- `Kakokite/Log/LogService.swift` — `hasEntries()`: a fetch count with limit 1.
- `Kakokite/Localizable.xcstrings` — one new string, "Fiber per day, weekly average", with a comment.
- `KakokiteTests/FiberAvailabilityTests.swift` (new, 4 tests); `KakokiteTests/LogServiceTests.swift` — one test added at the end. No existing test was changed.
- `Kakokite/PrivacyInfo.xcprivacy` — confirmed, not changed: fiber is read on the device and goes nowhere, so there is still no collected data, and HealthKit is not one of the "required reason" APIs.

## Deviations from the plan
1. **The fiber bars are drawn with `RectangleMark` (from 0 up to the value, as wide as the day or week less a small gap), not `BarMark`.** A weekly bar has to span seven days of the same time axis as the movements chart, and `BarMark` with a start and end on x has no form that also runs from zero on y. Daily bars use the same mark so the two cases share one code path. They look as before: same colour, square corners.
2. **`AppEnvironmentTests.realDataHasNoFiberSource` keeps its name** although real data now has a source. It only asserts `fixtureFiber == nil`, which is still true; I did not rename it because existing tests stay unchanged.

Readings of the plan worth knowing:
- A day whose samples add up to 0 g counts as a day with a value; only days with no sample are left out.
- A failed authorization-status request is `.noData`, like any other error.
- "After Connect Apple Health returns, reload" and "reload when the app becomes active" were both already in `TrendsView`; I confirmed them on the simulator and changed nothing there.
- No test for weekly fiber averages was added: the 1 year chart reuses `TrendsSummary.Week.averageFiber`, already covered by `weeklyAverages()`.

## Verification
- Build: succeeded on iPhone 18 Pro (iOS 27.2), with Xcode's `BuildProject` and with `xcodebuild`. Warnings in changed files: none.
- Release build: succeeded. A device build (`generic/platform=iOS`, Debug) also signs with automatic signing as it is: nothing had to be done in the developer account.
- App tests: 79 passed, 0 failed (74 existing, unchanged, and 5 new). Added: `FiberAvailabilityTests` (4: `noAppleHealthIsUnavailableWhateverElse`, `needingARequestIsNotConnectedWhateverTheValues`, `askedWithNoValuesIsNoData`, `askedWithValuesIsAvailableWithThoseValues`) and `LogServiceTests.hasEntriesIsFalseOnAnEmptyStoreAndTrueAfterOneEntry`. No test calls HealthKit.
- Simulator checks (iPhone 18 Pro, iOS 27.2):
  1. Real store, one entry logged: Trends shows the Connect Apple Health card — pass — [screenshot](010-apple-health-fiber/01-real-store-connect-card.png). The entry is the type 4 from this morning that plan 009 left in the simulator's store; I logged nothing.
  2. Connect Apple Health shows the system sheet: one topic, Fibre, under Read Access, with the purpose text — pass — [screenshot](010-apple-health-fiber/02-health-access-sheet.png). iOS 27 then asks how much data to share, [30 days or everything](010-apple-health-fiber/02b-health-access-how-much-data.png); I chose everything. (The simulator's region spells it "Fibre".)
  3. After allowing, with no fiber in Health: "No fiber found" — pass — [screenshot](010-apple-health-fiber/03-no-fiber-found.png)
  4. Fiber added in the simulator's Health app, then back to Kakokite — pass — [Health, month view](010-apple-health-fiber/04a-health-app-fiber-entered.png), [the samples](010-apple-health-fiber/04d-health-app-samples-entered.png), [Kakokite chart](010-apple-health-fiber/04b-real-fiber-chart.png), [Kakokite table](010-apple-health-fiber/04c-real-fiber-table.png). Entered: 14 Dec 31 g; 13 Dec 18 g; 12 Dec 25 g; 10 Dec 12 g and 9 g (two samples, to check the daily sum); 11 Dec nothing. Kakokite shows four bars of 21, 25, 18 and 31 with a gap on the 11th, the 31 just over the target line at 30, and "24 g" for the week of 8 Dec (the average of the four days is 23.75; Health's own average says 23.8). The Health app's first-run screens had to be gone through first; I left every Health detail blank and declined its notifications.
  5. `-FixtureData -StartOnTrends` shows the fake fiber and no Health sheet; `-FixtureNoHealth` and `-FixtureNoFiber` as before — pass — [fake fiber](010-apple-health-fiber/05a-fixture-data-fake-fiber.png), [no health](010-apple-health-fiber/05b-fixture-nohealth.png), [no fiber](010-apple-health-fiber/05c-fixture-nofiber.png). The fake fiber's values (12 to 34 g, every tenth day missing) are not what was in Health at the time.
  6. 1 year with `-FixtureData`: 52 weekly bars, readable; both plots start at the same place and their days line up — pass — [1 year](010-apple-health-fiber/06a-one-year-weekly-bars.png); for comparison [3 months, daily](010-apple-health-fiber/06b-three-months-daily-bars.png). In 04b the bar for 14 Dec sits exactly under that day's movement dot.
  7. Entitlements and purpose string — pass. On a simulator build `codesign -d --entitlements -` prints nothing before and an empty `[Dict]` after, because the simulator keeps entitlements in the binary's `__TEXT,__entitlements` section instead of the signature. That section (`segedit Kakokite.app/Kakokite -extract __TEXT __entitlements`), built from the commit before this plan and from the working tree:
     - before: `application-identifier` only.
     - after: `application-identifier` and `com.apple.developer.healthkit` = true.
     The signed device build has the same two plus the usual `com.apple.developer.team-identifier` and `get-task-allow`. Built Info.plist: `NSHealthShareUsageDescription` = "Kakokite reads your dietary fiber from Apple Health to show it next to your movements. It never writes to Apple Health."; there is no `NSHealthUpdateUsageDescription`.
  8. 1 year chart in Dark Mode and at the largest accessibility text size — pass — [Dark](010-apple-health-fiber/08a-one-year-dark.png), largest text [top](010-apple-health-fiber/08b-one-year-largest-text-1.png) and [fiber card](010-apple-health-fiber/08c-one-year-largest-text-2-fiber.png). The longer heading wraps onto two lines (three at the largest size) and nothing is clipped. Only palette colours: the bars are `Fiber`, as before.
  9. Clean-up — the five fiber samples are deleted: [Health afterwards](010-apple-health-fiber/09-health-samples-removed.png). There was no test entry of mine to remove. Left on the simulator: this morning's type 4 entry from plan 009, Kakokite's read access to fiber (allowed), and the Health app past its first-run screens. Appearance, text size and the status bar are reset; the range is still 4 weeks (the 1 year shots used a launch argument, not the stored setting).
- Accessibility: largest text size and Dark Mode screenshots above. This plan adds no control; the fiber chart is still one element read by the unchanged sentence ("Fiber averaged … per day; target …; … of 364 days reached it."), and the new heading is a header. Missing labels or layout problems: none. Not confirmed with VoiceOver itself.
- Strings: all new user-facing strings in the String Catalog: yes (one). The purpose string is a build setting, in English only, like the rest of the app.

## Open questions
None.

## Suggestions
- **"Past 30 days" hides older fiber.** If the owner picks "Past 30 Days and Future Data" on iOS 27's second screen, 3 months and 1 year show fiber for the last month only, with no explanation. A line on the connect card or under the chart could say so; that is wording for SCREENS.md, so a plan of its own.
- Xcode's tool staged `Kakokite/Kakokite.entitlements` in git when it created the file (`A` in `git status`). I committed nothing; the other new files are unstaged.
- `KakokiteApp.swift` still says the fiber source is "otherwise none until the app can read Apple Health", and the test name `realDataHasNoFiberSource` is out of date. Both are one-line tidy-ups.
- `LogService.allEntries()` is now used only by History and tests; nothing to do, just noting Trends no longer loads every entry.
- The Health sheet says "Fibre" where the app says "fiber" on a device set to a British region. That is the system's wording; the app is English (US) only for v1.
