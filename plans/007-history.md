# 007 — History: past entries by day, a tab bar, and adding a missed entry

## Goal
The user can look back. A tab bar switches between Log and a new History
screen that lists every entry by day, newest first, with each day's count
and "No movement" for days without one. From History an entry can be
opened, deleted with a swipe, or a missed one added for an earlier time.

## Milestone
M2 Details and history. Builds `S2-empty`, `S2-content` and `S3-new`, and
the tab bar. This plan finishes M2.

## Why
The record is for a doctor, who asks about weeks, not today. Days without a
movement matter as much as days with one, so they are shown, not skipped.
And a movement that wasn't logged at the time must be addable afterwards,
or the record has holes.

## Scope
The `Kakokite` app target and `KakokiteTests`. Read `DESIGN.md` and
`design/s2-history.jpg` first; the mockup shows intent, system components
win on detail. No stored model change, so no migration.

### 1. `Kakokite/KakokiteApp.swift` — tab bar
Replace the single `NavigationStack { LogView() }` with a `TabView` of two
tabs, each with its own `NavigationStack`:
- **Log** (`plus.circle`), `LogView`.
- **History** (`list.bullet`), `HistoryView`.

There is no Trends tab yet: it arrives with the Trends screen (M3). Use the
system tab bar as it comes; don't restyle it. `.modelContainer`, the
environment and `WindowAppearance` stay where they are, around the whole
`TabView`.

Debug only: a launch argument `-StartOnHistory` (parsed in
`AppEnvironment` next to the fixture arguments, ignored in Release) makes
the app open on the History tab, so screenshots don't depend on taps.

### 2. `Kakokite/History/HistoryDays.swift` (new) — pure grouping
`nonisolated`, no SwiftUI or SwiftData imports. Works on plain values so it
is testable without a store:

```swift
nonisolated struct HistoryDay: Equatable, Sendable, Identifiable {
    let day: Date          // start of the day; also the id
    let entryIDs: [UUID]   // newest first; empty for a day with no entry
}

nonisolated enum HistoryDays {
    /// One element per calendar day from the day of `now` back to the day
    /// of the oldest entry, newest day first, including days with no
    /// entry. Empty when there are no entries.
    static func days(of entries: [(id: UUID, date: Date)],
                     now: Date, calendar: Calendar = .current) -> [HistoryDay]

    /// "Today", "Yesterday", otherwise weekday, day and month
    /// ("Friday 11 December"), with the year added when it isn't the
    /// year of `now`.
    static func heading(for day: Date, now: Date,
                        calendar: Calendar = .current,
                        locale: Locale = .current) -> String
}
```
The exact shape may differ if something else reads better, as long as it
stays pure and has these two behaviours. Build day by day with
`calendar.date(byAdding:)`, never by adding 86,400 seconds (daylight
saving). "Today" and "Yesterday" go through the String Catalog; the dated
form uses `Date.FormatStyle`.

### 3. `Kakokite/Log/LogService.swift`
- `func allEntries() throws -> [Entry]`: every entry, newest first.
- `@discardableResult func add(_ draft: EntryDraft, now: Date = .now) throws -> Entry`:
  refuses a date later than `now` with `LogError.dateInFuture`, inserts an
  entry with the draft's values, saves, rolls back on failure.

### 4. `Kakokite/Log/EntryRow.swift` (new) — shared row
Move the entry row out of `LogView` (type image, title, details line, time,
chevron, the stacked layout at accessibility sizes, the combined
accessibility label and hint) into its own view, used by Log and History
unchanged in look. Log must look exactly as it does now.

### 5. `Kakokite/History/HistoryView.swift` (new) — `S2`
Navigation title "History" (large). A toolbar button with `plus`
(accessibility label "Add entry") opens the entry sheet in its new-entry
form.

- **`S2-content`**: a `List` (inset grouped, grouped background) with one
  section per `HistoryDay`. The section header has the day heading on the
  left (headline, primary colour, not upper-cased) and the count on the
  right (subheadline, secondary): "2 movements", "1 movement" (the existing
  plural string), or "No movement" for an empty day. An empty day is a
  header with no rows. VoiceOver reads a header as one element, for example
  "Yesterday, no movement", with the header trait.
- Rows are `EntryRow`; tapping one opens the entry sheet for it
  (`S3-edit`).
- Swiping a row left shows Delete (destructive, `allowsFullSwipe: false`),
  which asks first with the same wording as the sheet ("Delete this
  entry?", Delete / Cancel) and then deletes through `LogService.undo`.
  VoiceOver users get the same through the row's actions (that is what
  `swipeActions` gives; check it is there).
- **`S2-empty`**: `ContentUnavailableView` with the title "No entries yet"
  and the text "Entries appear here once you log a movement." The Add
  button is still there.
- Load with `allEntries()` when the screen appears, each time it appears
  (an entry may have been logged on the other tab), when the app becomes
  active, and after the sheet reports a change. A failed load shows the
  empty state; a failed delete shows the existing alert ("That couldn't be
  saved. Try again.").
- The list is long (every day back to the first entry). `List` is lazy;
  don't build all rows eagerly, and don't fetch inside row bodies.

### 6. `Kakokite/Log/EntrySheet.swift` — `S3-new`
The sheet gains a second form, new entry, next to the existing edit form
(for example an enum `Mode { case edit(Target), new }`; the call site in
`LogView` keeps working):
- Title "New entry". Time starts at now (range still ends now). No type is
  chosen: none of the seven buttons is selected, and the line under them
  says "Choose a type". At accessibility text sizes the Type menu starts on
  "Choose a type". Every detail starts unset.
- Save is disabled until a type is chosen. Save adds the entry through
  `LogService.add` and closes.
- No Delete entry button.
- Cancel asks "Discard changes?" only if something was chosen or typed;
  swipe-down is blocked in the same case.
- Keep `EntryDraft.stoolType` non-optional; hold the not-yet-chosen type in
  the sheet's own state. The edit form behaves exactly as before.

### 7. `Kakokite/Log/LogView.swift`
- Use `EntryRow`.
- Reload today's entries every time the Log tab appears, not only the
  first time (an entry may have been added, changed or deleted in
  History). The `-FixtureJustLogged` log still happens once.
- The confirmation bar must sit above the tab bar, not under or over it.

### 8. `Kakokite/Localizable.xcstrings`
Every new string, with a comment: "History", "Add entry", "New entry",
"Choose a type", "No movement", "Today" (exists), "Yesterday", "No entries
yet", "Entries appear here once you log a movement.", the header's
accessibility text. Reuse existing strings where the wording is the same.

## Must not change
The stored schema (`SchemaTests` passes unchanged). One-tap logging, Undo,
the type cards, the edit form of the entry sheet, Settings and the gear on
Log. Signing, bundle ID, entitlements, versions. No Trends tab or screen,
no search, no filters, no editing several entries at once.

## Acceptance criteria
1. The app shows a tab bar with Log and History; Log is selected at launch
   and looks and works as before (`S1-content` with `-FixtureData`).
2. With `-FixtureData`, History lists entries by day, newest first: Today
   with "2 movements", days with one entry say "1 movement", and days
   without an entry show as a heading with "No movement" (`S2-content`).
   Screenshots of the top of the list and of the list scrolled down a few
   weeks.
3. With `-FixtureEmpty`, History shows the empty message and the Add
   button (`S2-empty`).
4. Tapping an entry in History opens Entry details for it; changing its
   type and saving updates the row in History.
5. Swiping an entry shows Delete; Delete asks first; confirming removes
   the row and lowers that day's count (a day that loses its only entry
   becomes "No movement"). Screenshots of the swipe, the question and the
   list afterwards.
6. Add opens New entry with no type chosen and Save unavailable
   (`S3-new`). Choosing type 3, setting the date to yesterday and saving
   puts the entry under Yesterday in History with the count updated.
   Screenshots of the new sheet, the filled sheet and History afterwards.
7. An entry added in History for earlier today appears on Log when
   switching to the Log tab, and an entry logged on Log appears in History
   when switching back.
8. With `-FixtureJustLogged`, the confirmation bar sits above the tab bar
   and both are usable.
9. History, New entry and the tab bar in Dark Mode and at the largest
   accessibility text size, with nothing clipped or overlapping; every
   control has a label.

## Tests
- `HistoryDaysTests`: no entries gives no days; entries on today and three
  days ago give four days with the two in between empty; entries within a
  day are newest first; an entry at 23:59 and one at 00:01 the next day
  land on different days; a range across a daylight-saving change (use a
  calendar in a time zone that has one, fixed dates) has every day exactly
  once; `heading` gives "Today", "Yesterday", a dated form without the
  year in the same year and with it in another (fixed locale `en_AU`).
- `LogServiceTests`: `add` saves every field of the draft; a future date
  throws `dateInFuture` and adds nothing; `allEntries` is newest first.
- `AppEnvironmentTests`: `-StartOnHistory` is read in Debug.
- All 32 existing tests still pass unchanged.
