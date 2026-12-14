# 009 — Trends: movements and fiber side by side (with fake fiber)

## Goal
A third tab, Trends, shows how things have been: every movement plotted by
day and type, grams of fiber per day against a target the user sets, and
weekly averages of both, for the last 4 weeks, 3 months or year.

This plan builds the whole screen and its logic against a `FiberSource`
protocol with fake sources. Reading real fiber from Apple Health is the
next plan (010), which adds the capability. Until then the real app shows
the movement trends without any fiber card.

## Milestone
M3 Fiber alongside. Builds `S4-empty`, `S4-nohealth`, `S4-nofiber` and
`S4-content` with fixture data. M3 is done after plan 010.

## Why
The first question a doctor asks is whether you eat enough fiber. Seeing
fiber next to movements and types answers it at a glance, and the weekly
table is what the report (M4) will reuse.

## Scope
The `Kakokite` app target and `KakokiteTests`. Read `DESIGN.md` (the Colour
section's consistency rule applies to everything here),
`design/s4-trends.jpg` and `design/s4-trends-nohealth.jpg` first. The
mockups show intent; system components win on detail. Swift Charts
(`import Charts`, Apple's framework) is allowed. No stored model change.
No HealthKit import, capability, entitlement or Info.plist change in this
plan.

### 1. Colours (`Kakokite/Assets.xcassets`)
- `Fiber`: `#2C6E91` light, `#7DB8D6` dark. Fiber bars and the heart on
  the connect card only.
- `AppRaised`: `#FFFFFF` light, `#4A443E` dark. The selected segment in
  `OptionalSegments` uses it instead of `raisedSegment`; remove
  `raisedSegment`. This closes the last system grey in Dark Mode. Check
  the label on it is at least 4.5:1 in both modes and say the ratios.

### 2. `Kakokite/Trends/FiberSource.swift` (new)
```swift
/// What the app knows about fiber for a range of days.
nonisolated enum FiberAvailability: Equatable, Sendable {
    case unavailable      // no source in this build: show no fiber card
    case notConnected     // S4-nohealth
    case noData           // S4-nofiber (connected, nothing found, or denied)
    case available([Date: Double])   // grams per start-of-day
}

protocol FiberSource: Sendable {
    /// Daily totals for the days in `range`, keyed by start of day.
    func availability(for range: DateInterval, calendar: Calendar) async -> FiberAvailability
    /// Asks for read access. Does nothing in the fakes.
    func connect() async
}
```
Implementations in this plan:
- `UnavailableFiberSource`: always `.unavailable`. Used for real data until
  plan 010.
- Debug only (`#if DEBUG`), in `Kakokite/Model/FixtureFiber.swift`:
  `FixtureFiberSource(mode:)` with modes `data` (deterministic grams for
  every day of the last 365, between about 12 and 34 g, with roughly one
  day in ten missing), `notConnected` (becomes `data` after `connect()`,
  so the Connect button can be shown working) and `noData`.

The source is chosen once at launch from `AppEnvironment` and passed
through the environment, like `appEnvironment`.

### 3. `Kakokite/AppEnvironment.swift`
Debug only, ignored in Release:
- `-FixtureNoHealth`: entries as `-FixtureData`, fiber `notConnected`.
- `-FixtureNoFiber`: entries as `-FixtureData`, fiber `noData`.
- `-FixtureData` and `-FixtureJustLogged`: fiber `data`. `-FixtureEmpty`:
  fiber `data` too (the screen is empty because there are no entries).
- `-StartOnTrends`: opens on the Trends tab (like `-StartOnHistory`).

### 4. `Kakokite/Trends/TrendsSummary.swift` (new) — pure
`nonisolated`, Foundation only, fully tested. Inputs: entries as
`(date: Date, type: StoolType)`, fiber as `[Date: Double]?` (nil when not
available), a range, `now`, a calendar.

- `TrendsRange`: `fourWeeks` (28 days), `threeMonths` (91 days), `year`
  (364 days), `String` raw values that are stored. A range ends on the day
  of `now` and is made of whole 7-day weeks counted back from that day, so
  every week is complete and the newest week ends today. Weeks are counted
  in calendar days, never seconds.
- Per day: the day, the types logged that day (in time order), fiber grams
  or nil.
- Overall: movements per day (count / days in range, one decimal when
  shown).
- Per week, oldest first: first day ("Week of 16 Nov"), movements per day,
  average type (nil when the week has no movement), average fiber over the
  days that have a fiber value (nil when none has).
- A one-sentence text summary for VoiceOver on each chart, built here so
  it is tested, for example "38 movements in 4 weeks, 1.4 per day, most
  often type 1." and "Fiber averaged 26 g per day; target 30 g; 5 of 28
  days reached it."
- Entries or fiber outside the range are ignored.

### 5. `Kakokite/Trends/TrendsView.swift` (new) — `S4`
Navigation title "Trends" (large). A `ScrollView` of cards on
`AppBackground`, cards on `AppSurface`, radius 16, as on Log.

- **Range**: a segmented control "4 weeks", "3 months", "1 year", stored
  in UserDefaults (`trendsRange`, default 4 weeks).
- **Movements by type** card: heading, and "1.4 per day" on the right. A
  chart with one point per movement: x the day, y the type 1 to 7 (all
  seven always on the axis). Points in `AccentColor`; two on the same day
  and type must both be visible (offset or size). No colouring by good or
  bad. At 1 year the points may be smaller.
- **Fiber per day** card (only when fiber is `.available`): heading, and
  "Target 30 g" on the right as a button in the accent. Bars per day in
  `Fiber`, a dashed rule at the target with its value on the axis. Days
  without a value have no bar.
- **Weekly averages** card: a table with columns Week of, Per day, Avg
  type, Fiber (the Fiber column only when fiber is available). "–" for a
  missing value. This is the text equivalent of both charts. At
  accessibility text sizes each week becomes a small stacked block instead
  of a row. For 1 year show the 52 weeks, newest first.
- **`S4-nohealth`** (fiber `.notConnected`): instead of the fiber card, a
  card with a heart symbol, "See fiber next to your movements", the text
  "If a food app writes dietary fiber to Apple Health, Kakokite can show
  grams per day here. It only reads fiber and never writes anything.", and
  a prominent accent button "Connect Apple Health" that calls `connect()`
  and reloads.
- **`S4-nofiber`** (fiber `.noData`): a card "No fiber found" with the
  text "Kakokite found no dietary fiber in Apple Health. Check that a food
  app writes fiber to Apple Health, and that Kakokite may read it in
  Settings > Health > Data Access & Devices."
- Fiber `.unavailable`: no fiber card at all, no fiber column.
- **`S4-empty`** (no entries at all): `ContentUnavailableView`, "No trends
  yet", "Trends appear here once you log a movement."
- Each chart is one accessibility element with the summary sentence from
  `TrendsSummary` as its label; the table rows read as "Week of 16
  November, 1.1 per day, average type 1.5, fiber 27 grams".
- Load on appear (every time), when the range changes, when the app
  becomes active and after the target changes. Fetch entries once per load
  through `LogService` (add `entries(in: DateInterval)`), never in a row.
- No "Create report" button: it arrives with the report (M4).

### 6. Fiber target
Tapping "Target 30 g" opens a small sheet "Fiber target": a stepper or
wheel in grams per day, 5 to 80 in steps of 1, with Done. Stored in
UserDefaults (`fiberTargetGrams`, default 30). The footer says "Your own
daily target, in grams." No advice on what the target should be.

### 7. `Kakokite/KakokiteApp.swift`
Add the third tab **Trends** (`chart.xyaxis.line`) after History, with its
own `NavigationStack`.

### 8. Strings
Every new string in `Localizable.xcstrings` with a comment; plurals where
a count is shown. Numbers through format styles (one decimal for
averages, whole grams).

## Must not change
The stored schema. Log, History, the entry sheet (other than the selected
segment's colour) and Settings. Signing, bundle ID, entitlements,
Info.plist keys, versions. No HealthKit. No report.

## Acceptance criteria
1. The tab bar has Log, History and Trends; Log is selected at launch.
2. `-FixtureData -StartOnTrends`: movements chart, fiber chart with the
   target line, weekly table with a Fiber column (`S4-content`). Compare
   with `design/s4-trends.jpg`.
3. Switching to 3 months and to 1 year updates both charts and the table;
   the choice is still there after relaunch.
4. Tapping the target opens Fiber target; changing it to 25 moves the line
   and updates "Target 25 g"; it is remembered.
5. `-FixtureNoHealth -StartOnTrends`: the connect card, no fiber chart, no
   Fiber column (`S4-nohealth`); Connect Apple Health then shows the fiber
   chart (fake).
6. `-FixtureNoFiber -StartOnTrends`: the "No fiber found" card
   (`S4-nofiber`).
7. `-FixtureEmpty -StartOnTrends`: the empty message (`S4-empty`).
8. Without any fixture argument (real, empty or not): no fiber card and no
   Fiber column anywhere. Show it with a real-store run after logging one
   entry, then delete that entry.
9. Entry details in Dark Mode: the selected segment is the warm
   `AppRaised`, raised against the track.
10. Trends (content and no-health) in Dark Mode and at the largest
    accessibility text size: nothing clipped or overlapping, only palette
    colours, every control labelled, charts readable by VoiceOver as one
    sentence each.

## Tests
- `TrendsSummaryTests`: range lengths and week boundaries (newest week
  ends today; a range across a daylight-saving change has every day once);
  per-day types in time order; movements per day; weekly averages
  including a week with no movement (nil type) and a week with fiber on
  only some days (average over those days); entries and fiber outside the
  range ignored; nil fiber gives no fiber anywhere; the two summary
  sentences for a known input (locale `en_AU`).
- `FixtureFiberTests`: deterministic for a fixed `now`; values within the
  stated bounds; `notConnected` becomes `data` after `connect()`.
- `AppEnvironmentTests`: the new arguments in Debug.
- `LogServiceTests`: `entries(in:)` returns only entries in the interval,
  oldest first or newest first as you document.
- All 49 existing tests still pass unchanged.
