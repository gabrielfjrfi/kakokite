# Response to 009-trends

## Status
Done — all ten acceptance criteria pass on the simulator; 74 tests pass; no open questions.

## Changes
- `Kakokite/Assets.xcassets/Fiber.colorset` (new) — `#2C6E91` light, `#7DB8D6` dark.
- `Kakokite/Assets.xcassets/AppRaised.colorset` (new) — `#FFFFFF` light, `#4A443E` dark.
- `Kakokite/Log/EntrySheet.swift` — the selected segment of `OptionalSegments` is filled with `AppRaised`; `raisedSegment` is removed. Nothing else in the sheet changed.
- `Kakokite/Trends/FiberSource.swift` (new) — `FiberAvailability`, the `FiberSource` protocol, `UnavailableFiberSource`, `AppEnvironment.makeFiberSource()` and the `fiberSource` environment value.
- `Kakokite/Model/FixtureFiber.swift` (new, `#if DEBUG`) — `FixtureFiberSource(mode:now:)`: whole grams from 12 to 34 for today and the 364 days before, every tenth day missing; `notConnected` becomes `data` after `connect()`.
- `Kakokite/AppEnvironment.swift` — `-FixtureNoHealth`, `-FixtureNoFiber`, `-StartOnTrends`; new `fixtureFiber` (nil for real data) and `startsOnTrends`; the `FixtureFiberMode` enum. All ignored in Release.
- `Kakokite/Trends/TrendsSummary.swift` (new) — `TrendsRange`, the pure `TrendsSummary` (days, weeks, averages, the two VoiceOver sentences) and `TrendsFormat` (one decimal, whole grams, day and month).
- `Kakokite/Trends/TrendsView.swift` (new) — the S4 screen: range control, movements chart, fiber chart or connect / no-fiber card, weekly table (stacked blocks at accessibility sizes), empty state.
- `Kakokite/Trends/FiberTargetSheet.swift` (new) — `FiberTarget` (key `fiberTargetGrams`, default 30, 5 to 80) and the Fiber target sheet with a stepper.
- `Kakokite/Log/LogService.swift` — `entries(in: DateInterval)`: from the start up to, not including, the end; oldest first.
- `Kakokite/KakokiteApp.swift` — third tab Trends (`chart.xyaxis.line`) with its own `NavigationStack`; the fiber source is made once at launch and put in the environment; `-StartOnTrends`.
- `Kakokite/Localizable.xcstrings` — 37 new strings, each with a comment; the comments of "Done", "Type" and "%lld movements" now also name their new use.
- `KakokiteTests/TrendsSummaryTests.swift`, `KakokiteTests/FixtureFiberTests.swift` (new); `AppEnvironmentTests.swift` and `LogServiceTests.swift` have new tests added at the end. No existing test was changed.

## Deviations from the plan
1. **The range control is the app's own `OptionalSegments`, not the system segmented control.** The system one draws its track and selected segment in system greys (glass on iOS 26), which breaks the colour rule in DESIGN.md that this plan says applies to everything here. `OptionalSegments` already has the palette colours (`AppTrack`, now `AppRaised`) and stacks at accessibility sizes. A second tap on the selected range does nothing, so a range is always chosen.
2. **`FiberSource` is declared `nonisolated protocol FiberSource: Sendable`.** The project isolates to the main actor by default; without `nonisolated` the protocol and every source would be tied to the main actor. The two requirements are exactly as in the plan. `FixtureFiberSource` is an `actor` so that `connect()` can change its mode safely.
3. **Text inside the charts stops growing at the `accessibility2` size, and a chart grows to at most 1.75 times its normal height.** At the largest size seven axis labels would need a chart about three screens tall. Headings, the target button and the table grow all the way; the table is the charts' text at every size.
4. **The empty state needs one extra fetch, only when the range holds no entry:** `allEntries()` is then asked whether anything older exists, to tell "no trends yet" from "nothing in these 4 weeks". Otherwise a load is one `entries(in:)` fetch. I did not add a new `LogService` method for it; see Suggestions.
5. **The target is stored as the stepper changes;** Done only closes the sheet. The plan did not say when it is stored.

Readings of the plan worth knowing:
- Table order: oldest first for 4 weeks and 3 months (as the mockup), newest first for 1 year (as the plan says).
- "Most often type": when two types are level, the lower number is named.
- Two movements of the same type on one day are drawn one just above the other (0.42 of a type step apart), so both show.
- `-StartOnHistory` wins if it is given together with `-StartOnTrends`.
- Extra strings the plan did not spell out: "No movements in 4 weeks." and "No fiber recorded in 4 weeks; target 30 g." for ranges with nothing in them; "no average type" and "no fiber value" in a spoken table row where the table shows "–"; "Changes your fiber target" as the target button's hint.
- `FixtureFiberMode` is declared outside `#if DEBUG` because `AppEnvironment.fixtureFiber` needs its type in Release too; in Release it is always nil.

## Verification
- Build: succeeded on iPhone 18 Pro (iOS 27.2), with Xcode's `BuildProject` and with `xcodebuild`. Warnings in changed files: none.
- Release build: succeeded.
- App tests: 74 passed, 0 failed (49 existing, unchanged, and 25 new). Added: `TrendsSummaryTests` (13), `FixtureFiberTests` (6), `AppEnvironmentTests` (5: `noHealthArgument`, `noFiberArgument`, `otherFixturesHaveMadeUpFiber`, `realDataHasNoFiberSource`, `startOnTrendsArgument`), `LogServiceTests` (1: `entriesInIntervalAreThoseOnlyOldestFirst`).
- Simulator checks (iPhone 18 Pro, iOS 27.2):
  1. Tab bar has Log, History and Trends; Log selected at launch — pass — [screenshot](009-trends/01-tab-bar-log-selected.png)
  2. `-FixtureData -StartOnTrends`: movements chart, fiber chart with the target line, weekly table with a Fiber column — pass — [top](009-trends/02a-trends-content.png), [table](009-trends/02b-trends-content-weekly-table.png). Against `design/s4-trends.jpg`: same layout and hierarchy; differences are the missing Create report button (as planned), the system tab bar, and a taller fiber heading row because the target is a 44 pt button.
  3. 3 months and 1 year update both charts and the table; still 1 year after relaunch — pass — [3 months](009-trends/03a-three-months.png), [1 year](009-trends/03b-one-year.png), [after relaunch](009-trends/03c-one-year-after-relaunch.png)
  4. Tapping the target opens Fiber target; 25 moves the line and shows "Target 25 g"; remembered after relaunch — pass — [sheet](009-trends/04a-fiber-target-sheet.png), [25 in the sheet](009-trends/04b-fiber-target-25.png), [line moved](009-trends/04c-target-25-line-moved.png), [after relaunch](009-trends/04d-target-25-after-relaunch.png)
  5. `-FixtureNoHealth -StartOnTrends`: connect card, no fiber chart, no Fiber column; Connect Apple Health then shows the fiber chart — pass — [connect card](009-trends/05a-nohealth-connect-card.png), [after Connect](009-trends/05b-nohealth-after-connect.png)
  6. `-FixtureNoFiber -StartOnTrends`: "No fiber found" card — pass — [screenshot](009-trends/06-nofiber.png)
  7. `-FixtureEmpty -StartOnTrends`: the empty message — pass — [screenshot](009-trends/07-empty.png)
  8. No fixture argument: no fiber card, no Fiber column — pass — [real store](009-trends/08a-real-store-no-fiber-card.png). The simulator's real store already held one entry from an earlier run (type 4 at 07:52 today); I left it. I logged one more type 4, took the screenshot (it also shows two same-type movements on one day, both visible), then deleted mine: [Log afterwards](009-trends/08b-real-store-entry-deleted-again.png).
  9. Entry details in Dark Mode: the selected segment is `AppRaised`, raised against the track — pass — [screenshot](009-trends/09-entry-details-dark-selected-segment.png). Label on `AppRaised`: 21:1 in Light Mode (label black on `#FFFFFF`), 9.6:1 in Dark Mode (label white on `#4A443E`).
  10. Trends in Dark Mode and at the largest accessibility text size — pass — Dark: [content](009-trends/10a-trends-content-dark.png), [no health](009-trends/10b-trends-nohealth-dark.png), [no fiber](009-trends/10c-trends-nofiber-dark.png), [empty](009-trends/10d-trends-empty-dark.png), [Fiber target](009-trends/10e-fiber-target-dark.png). Largest text: content [top](009-trends/10f-trends-content-largest-text-1.png), [fiber](009-trends/10g-trends-content-largest-text-2.png), [stacked weeks](009-trends/10h-trends-content-largest-text-3.png); no health [card](009-trends/10i-trends-nohealth-largest-text-1.png), [button](009-trends/10j-trends-nohealth-largest-text-2.png); [Fiber target](009-trends/10k-fiber-target-largest-text.png). Nothing clipped or overlapping.
- Accessibility: largest text size and Dark Mode screenshots above. Read from the accessibility hierarchy of the running app (Xcode's device interaction dump): the range control is "Range" with buttons "4 weeks" (selected), "3 months", "1 year"; the movements chart is one image element, "29 movements in 4 weeks, 1.0 per day, most often type 4."; the fiber chart is one image element, "Fiber averaged 23 g per day; target 30 g; 6 of 28 days reached it."; the target is a button "Target 30 g"; table rows read "Week of 17 November, 1.0 per day, average type 4.0, fiber 24 grams" (without the fiber part when there is no fiber); "Connect Apple Health" is a labelled button; the heart is hidden. Missing labels: none. Not confirmed: I could not run VoiceOver itself. The dump still lists Swift Charts' own mark elements underneath each chart's labelled element; an element with a label should stop VoiceOver from going inside it, but that rests on the system, not on something I heard.
- Colours: only palette colours on the screen and the sheet (`AppBackground`, `AppSurface`, `AppSeparator` for grid lines and table rules, `AppTrack`, `AppRaised`, `AccentColor`, `Fiber`, label colours). The stepper's minus and plus buttons are the system's. `grep -rn "systemGray\|raisedSegment\|GroupedBackground" Kakokite` prints nothing.
- Strings: all new user-facing strings in the String Catalog: yes. The number of movements uses the existing plural "%lld movements"; averages use one decimal and grams use whole numbers, both through format styles.

Simulator appearance, text size and status bar were reset afterwards; the range and target on the simulator are back to 4 weeks and 30 g.

## Open questions
None.

## Suggestions
- At 1 year the fiber chart has 364 bars in about 320 points: they are hairlines and read as a pale band ([screenshot](009-trends/03b-one-year.png)). Weekly average bars for the 1 year range would read better.
- The fixture entries cover 90 days, so the 1 year movements chart is three-quarters empty. Extending `FixtureData` to a year would show the screen fuller; that changes an existing fixture, so it needs a plan.
- A `LogService.hasEntries()` (a fetch count) would replace the `allEntries()` fallback in deviation 4.
- The two charts' plot areas don't line up exactly on the left ("7" is narrower than "30" on the axis). A fixed axis width would align the days of both charts.
- Done in the Fiber target sheet is a plain button, as in Settings; not the accent.
- Plan 010: `HealthKitFiberSource` only has to conform to `FiberSource` and be returned from `AppEnvironment.makeFiberSource()` when `fixtureFiber` is nil.
