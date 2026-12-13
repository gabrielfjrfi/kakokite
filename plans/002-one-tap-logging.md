# 002 — One-tap logging

## Goal
The app opens on the Log screen: seven Bristol type buttons, and under them
the movements logged today. Tapping a type records a movement of that type at
the current time, with nothing else to fill in, and offers Undo. Entries are
stored on the device and are still there after the app is closed.

## Milestone
M1 One-tap logging (`ROADMAP.md`). Builds `SCREENS.md` states `S1-empty`,
`S1-content` and `S1-logged`. The entry sheet (S3) comes in M2, so in this
plan the confirmation offers only Undo and entries don't respond to taps.

## Why
Logging has to cost one tap, or it won't be done every time
(`PRODUCT.md`, must-have 1). Everything later (details, history, fiber,
report) reads the entries this plan stores.

## Scope
The `Kakokite` app target and `KakokiteTests`. No new targets, no project
setting changes, no entitlements, no HealthKit, no tab bar yet.

Use `DocumentationSearch` for SwiftData's `VersionedSchema`,
`SchemaMigrationPlan` and `ModelContainer` before writing them.

### 1. `Kakokite/Model/StoolType.swift` (new)
```swift
nonisolated enum StoolType: Int, CaseIterable, Sendable, Identifiable {
    case type1 = 1, type2, type3, type4, type5, type6, type7
    var id: Int { rawValue }
}
```
Plus, for the interface (String Catalog, see section 8):
- `title`: "Type 1" … "Type 7".
- `summary`, our own wording:
  1. Separate hard lumps
  2. Lumpy and sausage-shaped
  3. Sausage-shaped with cracks
  4. Smooth and soft
  5. Soft blobs with clear edges
  6. Mushy with ragged edges
  7. Watery, no solid pieces
- `symbolName`: the SF Symbol `"1.circle.fill"` … `"7.circle.fill"`.

The raw values 1 to 7 are what is stored. They never change.

### 2. `Kakokite/Model/KakokiteSchema.swift` (new)
- `enum KakokiteSchemaV1: VersionedSchema` with
  `versionIdentifier = Schema.Version(1, 0, 0)` and one model, `Entry`:

  | Property | Type | Notes |
  |---|---|---|
  | `id` | `UUID` | unique |
  | `date` | `Date` | when it happened |
  | `stoolTypeRaw` | `Int` | 1 to 7 |
  | `urgencyRaw` | `String?` | unused until M2 |
  | `painRaw` | `String?` | unused until M2 |
  | `blood` | `Bool?` | unused until M2 |
  | `colourRaw` | `String?` | unused until M2 |
  | `sizeRaw` | `String?` | unused until M2 |
  | `durationMinutes` | `Int?` | unused until M2 |
  | `note` | `String?` | unused until M2 |

  `init(id: UUID = UUID(), date: Date, stoolType: StoolType)` sets the
  optional details to nil. A computed `stoolType: StoolType` reads
  `stoolTypeRaw`, falling back to `.type4` for an out-of-range value rather
  than crashing.
- `enum KakokiteMigrationPlan: SchemaMigrationPlan` with
  `schemas = [KakokiteSchemaV1.self]` and no stages.
- `typealias Entry = KakokiteSchemaV1.Entry`.

The optional details are in the first schema version on purpose, so M2 needs
no migration. Nothing in this plan reads or writes them.

### 3. `Kakokite/Model/AppStore.swift` (new)
`enum AppStore` with
`static func makeContainer(for environment: AppEnvironment, now: Date = .now) throws -> ModelContainer`:
- `fixtureMode == .none`: the on-disk store at SwiftData's default location,
  created with `KakokiteMigrationPlan`.
- `.empty`: an in-memory store with no entries.
- `.data`: an in-memory store filled with `FixtureData.entries(now:)`.

And `static func makeContainer(at url: URL) throws -> ModelContainer` for an
on-disk store at a given URL, used by the default case and by tests.

Never delete or replace a store that fails to open.

### 4. `Kakokite/Model/FixtureData.swift` (new, whole file inside `#if DEBUG`)
`static func entries(now: Date, calendar: Calendar = .current) -> [Entry]`,
deterministic (no randomness), made-up data only:
- Two entries today: type 4 at 30 minutes before `now` and type 2 at 3 hours
  before `now`. Drop either one if it would fall on the previous day.
- For each of the 90 days before today: zero, one or two entries following a
  fixed repeating pattern that uses all seven types and leaves some days
  empty.
- No entry is ever later than `now`.

### 5. `Kakokite/AppEnvironment.swift`
Add `-FixtureJustLogged`:
- `let startsJustLogged: Bool`, true only in Debug when the argument is
  present.
- When it is present, `fixtureMode` is `.data` (unless `-FixtureEmpty` is
  also present, which still wins and makes `startsJustLogged` false).
- The existing behaviour and tests stay as they are.

### 6. `Kakokite/Log/LogService.swift` (new)
```swift
@MainActor struct LogService {
    let context: ModelContext
    @discardableResult func log(_ type: StoolType, at date: Date = .now) throws -> Entry
    func undo(_ entry: Entry) throws
    func entries(onDayOf date: Date, calendar: Calendar = .current) throws -> [Entry]
}
```
- `log` inserts one entry and saves.
- `undo` deletes that entry and saves.
- `entries(onDayOf:)` returns that calendar day's entries, newest first.

### 7. `Kakokite/Log/LogView.swift` (new) and `Kakokite/KakokiteApp.swift`
`KakokiteApp` builds the container once with `AppStore.makeContainer`, and
shows `LogView` inside a `NavigationStack` with the model container attached.
If the container can't be created, it shows a plain full-screen message
instead ("Your log couldn't be opened." and, underneath, "Your entries have
not been deleted. Try restarting your iPhone.") and nothing else.
Delete `ContentView.swift`; the placeholder and its "Fake data" text go.

`LogView`, navigation title "Log", one vertical `ScrollView`:
- **Type buttons.** Seven full-width buttons in a column, in order 1 to 7.
  Each shows the numbered symbol, the title and the summary. System button
  styling, at least 44 points tall, text wraps rather than truncates.
  Accessibility label "Type 4, Smooth and soft"; hint "Logs a movement now".
- **Today.** A "Today" heading, then today's entries, newest first. Each row
  shows the time (short time style, respecting the device's 12 or 24 hour
  setting), the type's title and its summary. With no entries today, the text
  "Nothing logged today" (`S1-empty`).
- **Tapping a type** calls `LogService.log`, plays the success sensory
  feedback, and shows the confirmation (`S1-logged`).
- **Confirmation.** A bar pinned above the bottom safe area: "Logged type 4
  at 09:41" (the type and time of the entry just logged) and an Undo button.
  It disappears after 6 seconds, or when Undo is tapped, or is replaced when
  another type is tapped. It is announced to VoiceOver when it appears. With
  `startsJustLogged` it never disappears on its own.
- **Undo** calls `LogService.undo` for that entry and removes the bar.
- **`startsJustLogged`:** on first appearance, log one type 4 entry at the
  current time through the same code path as a tap, so the screen opens in
  `S1-logged`.
- "Today" follows the calendar day: when the app becomes active again on a
  later day, the list shows the new day's entries.
- If `log` or `undo` throws, show an alert, "That couldn't be saved. Try
  again.", with an OK button.
- No colour carries meaning. Semantic colours and system text styles only.
  Everything must hold at the largest accessibility text size.

### 8. `Kakokite/Localizable.xcstrings`
Every string above, including the seven titles and summaries, the
accessibility labels and hints, the confirmation ("Logged type %lld at %@"
or equivalent), "Today", "Nothing logged today", "Undo", "Log", "OK" and the
two error messages. Remove "Fake data" and, if unused, "Kakokite".

## Must not change
- `Kakokite.xcodeproj` (the new files live in the `Kakokite/` and
  `KakokiteTests/` folders, which already belong to their targets), the
  bundle ID, signing, entitlements, versions.
- The meaning of `-FixtureData` and `-FixtureEmpty`, and the five existing
  `AppEnvironmentTests`.
- `CLAUDE.md`, `plans/README.md`, and the product docs (`PRODUCT.md`,
  `SCREENS.md`, `ROADMAP.md`, `ARCHITECTURE.md`, `RELEASE.md`,
  `CHANGELOG.md`). The coordinator has already updated them for this plan.
- No third-party dependency. No History, entry sheet, Trends or tab bar.

## Acceptance criteria
1. With `-FixtureEmpty`, the Log screen shows the seven type buttons, each
   with number, title and summary, and "Nothing logged today" (`S1-empty`).
2. With `-FixtureData`, it shows the seven type buttons and, under "Today",
   two entries, newest first, each with its time and type (`S1-content`).
   (Run it after 03:00 local time so both of today's entries exist.)
3. With `-FixtureJustLogged`, a new type 4 entry with the current time is
   the first row under "Today", and the confirmation bar with Undo is visible
   (`S1-logged`).
4. With `-FixtureData`, at the largest accessibility text size nothing is
   truncated or overlapping: one screenshot at the top of the screen and one
   scrolled to "Today". With `-FixtureJustLogged` at the largest size, the
   confirmation bar and Undo are fully readable.
5. With `-FixtureData` in Dark Mode, the screen is fully readable.
6. Entries survive a relaunch: shown by the test
   `entriesPersistAcrossContainers`, no screenshot needed.
7. Debug and Release builds succeed with no warnings in the files this plan
   adds or changes, and testing the `Kakokite` scheme passes every test.

Screenshots go in `plans/002-one-tap-logging/`. If the tools let you tap in
the simulator, also add one screenshot taken after really tapping a type
with `-FixtureEmpty`; if they don't, say so in the response and don't count
it as a skipped check.

## Tests
Swift Testing, each with its own in-memory container unless stated.

`LogServiceTests`:
- `logInsertsEntryWithTypeAndDate` — after `log(.type3, at: d)`, exactly one
  entry exists with `stoolType == .type3` and `date == d`, all details nil.
- `undoRemovesOnlyThatEntry` — log two, undo the second, the first remains.
- `entriesOnDayAreThatDayOnlyNewestFirst` — entries yesterday at 23:59,
  today at 00:00, 08:00 and 20:00, and tomorrow at 00:00, with a fixed
  calendar and time zone: today returns the three, newest first.
- `entriesPersistAcrossContainers` — with `AppStore.makeContainer(at:)` on a
  temporary file URL: log an entry, discard the container, open a new one at
  the same URL, and the entry is there with the same id, date and type.
  Remove the temporary files afterwards.

`StoolTypeTests`:
- `rawValuesAreOneToSeven` — `allCases.map(\.rawValue) == [1,2,3,4,5,6,7]`.
- `outOfRangeRawValueFallsBack` — an `Entry` whose `stoolTypeRaw` is set to
  99 reports `.type4`.

`SchemaTests`:
- `schemaVersionIsOne` — `KakokiteSchemaV1.versionIdentifier` is 1.0.0 and
  the migration plan lists exactly that schema.

`FixtureDataTests`:
- `coversAllTypesAndNeverTheFuture` — with `now` fixed at 12:00, every type
  appears, no date is later than `now`, exactly two entries are today, and
  two calls return the same dates and types.
- `emptyFixtureHasNoEntries` — `AppStore.makeContainer` for `-FixtureEmpty`
  holds no entries; for `-FixtureData` it holds `FixtureData`'s count.

`AppEnvironmentTests` (add):
- `justLoggedArgument` — `["Kakokite", "-FixtureJustLogged"]` gives `.data`
  and `startsJustLogged == true`.
- `justLoggedLosesToEmpty` — with `-FixtureEmpty` as well: `.empty` and
  `startsJustLogged == false`.
