# 010 — Real fiber: read dietary fiber from Apple Health

## Goal
With real data, Trends shows the user's own fiber. The first time, a card
offers to connect Apple Health; after the user allows it, the fiber chart,
the target and the Fiber column show grams per day read from Apple Health.
Nothing is ever written to Apple Health and fiber is never stored.

## Milestone
M3 Fiber alongside. Makes `S4-nohealth`, `S4-nofiber` and `S4-content`
real. This plan finishes M3.

## Why
Plan 009 built Trends against fake fiber. A food app already writes the
owner's fiber to Apple Health; reading it is what makes "movements and
fiber side by side" true.

## Capability change (approved by the owner on 14 December 2026)
This plan **adds the HealthKit capability** to the app target. That is an
entitlement and signing-related change, allowed here and only here:
- A new `Kakokite/Kakokite.entitlements` with
  `com.apple.developer.healthkit` = true and nothing else (no
  `healthkit.access` array, no background delivery, no clinical records).
  `CODE_SIGN_ENTITLEMENTS` points at it for the app target, Debug and
  Release. Prefer adding the capability through Xcode's own project tools
  if they offer it, so the project file stays in Xcode's format.
- `INFOPLIST_KEY_NSHealthShareUsageDescription` on the app target:
  "Kakokite reads your dietary fiber from Apple Health to show it next to
  your movements. It never writes to Apple Health."
- No `NSHealthUpdateUsageDescription`: the app requests no write access.
- Link `HealthKit.framework` as needed.

Do not change the team, bundle ID, signing style, provisioning settings,
versions or any other entitlement. If automatic signing needs something
done in the developer account that you cannot do, stop and say exactly
what, with status Blocked for that part only.

## Scope
The `Kakokite` app target and `KakokiteTests`.

### 1. `Kakokite/Trends/HealthKitFiberSource.swift` (new)
A `FiberSource` backed by `HKHealthStore`. The only file that imports
HealthKit.
- Type: `HKQuantityType(.dietaryFiber)`, read only. Share set is empty.
- `availability(for:calendar:)`:
  - `HKHealthStore.isHealthDataAvailable()` false: `.unavailable`.
  - `statusForAuthorizationRequest(toShare: [], read: [fiber])` is
    `shouldRequest` (or `unknown`): `.notConnected`.
  - Otherwise run a statistics collection query for daily sums
    (`cumulativeSum`, one-day interval anchored at the calendar's start of
    day, grams) over the range. No day with a value: `.noData`. Otherwise
    `.available` keyed by start of day.
  - Any error: `.noData`. Never log or surface the values or the error
    text.
- `connect()`: `requestAuthorization(toShare: [], read: [fiber])`. Apple
  Health does not reveal whether read access was denied, so denied and no
  data are both `.noData` (S4-nofiber explains both).
- Keep the decision in a small pure function so it is tested without
  HealthKit, for example
  `FiberAvailability.resolve(healthAvailable:needsRequest:dailyGrams:)`.

### 2. `AppEnvironment.makeFiberSource()`
Real data (`fixtureFiber == nil`) returns `HealthKitFiberSource`. Fixture
arguments keep their fakes and never touch Apple Health.
`UnavailableFiberSource` stays for previews and tests.

### 3. `Kakokite/Trends/TrendsView.swift`
- After Connect Apple Health returns, reload. Reload when the app becomes
  active (already there): the user may have changed access in Settings.
- **1 year range: the fiber chart shows one bar per week** (the week's
  average grams per day over days with a value) instead of 364 daily
  bars, which are too thin to read. Heading for that range: "Fiber per
  day, weekly average". The target line and the summary sentence are
  unchanged. 4 weeks and 3 months stay daily.
- Give both charts the same leading axis width so their days line up.

### 4. `Kakokite/Log/LogService.swift`
`func hasEntries() throws -> Bool` (a fetch count with limit 1). Trends
uses it instead of `allEntries()` to tell "no trends yet" from "nothing in
this range".

### 5. `Kakokite/PrivacyInfo.xcprivacy`
No change expected: fiber is read on the device, not collected. Confirm,
and say so in the response.

## Must not change
The stored schema. The fake sources and their launch arguments. Log,
History, the entry sheet, Settings. Team, bundle ID, signing style,
versions. No writing to Apple Health, no other Health data types, no
background delivery.

## Acceptance criteria
1. Real store on the simulator (no fixture argument), at least one entry
   logged: Trends shows the Connect Apple Health card (`S4-nohealth`).
2. Tapping Connect Apple Health shows the system's Health access sheet,
   listing only dietary fiber, read only, with the purpose text.
   Screenshot.
3. After allowing, with no fiber in Health: the "No fiber found" card
   (`S4-nofiber`).
4. After adding dietary fiber samples for several days in the simulator's
   Health app (Browse > Nutrition > Dietary Fiber > Add Data) and
   returning to Kakokite: the fiber chart, the target and the Fiber column
   show those values (`S4-content`). State the values you entered and
   show they match. If the simulator's Health app cannot be driven, say
   exactly what was tried; criteria 3 and 4 are then Blocked and the
   owner checks them on his iPhone.
5. `-FixtureData -StartOnTrends` still shows the fake fiber and never
   shows a Health sheet; `-FixtureNoHealth` and `-FixtureNoFiber` as
   before.
6. 1 year with `-FixtureData`: weekly fiber bars, readable; the two
   charts' days line up.
7. The built app's entitlements contain only what was there before plus
   `com.apple.developer.healthkit` (show `codesign -d --entitlements -`
   output for the simulator build, before and after), and the built
   Info.plist has the purpose string.
8. Dark Mode and the largest accessibility text size for whatever changed
   on Trends (1 year chart); only palette colours.
9. Afterwards, remove the test fiber samples and the test entry from the
   simulator, or say what was left.

## Tests
- `FiberAvailabilityTests`: the pure resolve function for every
  combination (not available; needs request; allowed with no values;
  allowed with values).
- `TrendsSummaryTests`: weekly fiber averages used by the 1 year chart
  (already covered if the existing week averages are reused; add a test
  only if new logic is added).
- `LogServiceTests`: `hasEntries` false on an empty store, true after one
  entry.
- All 74 existing tests still pass unchanged. No test may call HealthKit.
