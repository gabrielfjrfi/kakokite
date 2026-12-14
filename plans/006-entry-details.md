# 006 — Entry details: add details to an entry, correct it or delete it

## Goal
After logging, the user can say what it was like. Tapping an entry on Log,
or Add details in the confirmation, opens a sheet where the time and type
can be corrected, the optional details filled in (urgency, pain, blood,
colour, size, how long it took, a note), and the entry deleted. Entries on
Log show which details are filled in.

## Milestone
M2 Details and history. Builds `S3-edit`; completes `S1-content` (details
line, entries respond to taps) and `S1-logged` (Add details). `S3-new`,
History and the tab bar are the next plan.

## Why
One-tap logging records only type and time. The record is meant for a
doctor, who asks about pain, blood and urgency. The stored model already has
every detail field (schema V1), so this plan needs no migration.

## Scope
The `Kakokite` app target and `KakokiteTests`. Read `DESIGN.md` and
`design/s3-entry.jpg` first; the mockup shows intent, system components
win on detail.

### 1. `Kakokite/Model/EntryDetails.swift` (new)
Pure types, `nonisolated`, `String` raw values that are stored and never
change, each `CaseIterable, Sendable, Identifiable` with a
`title: LocalizedStringResource`:

- `Severity`: `none`, `mild`, `moderate`, `severe` ("None", "Mild",
  "Moderate", "Severe"). Used for urgency and pain.
- `StoolColour`: `brown`, `lightBrown`, `darkBrown`, `yellow`, `green`,
  `black`, `red`, `pale` ("Brown", "Light brown", "Dark brown", "Yellow",
  "Green", "Black", "Red", "Pale").
- `StoolSize`: `small`, `medium`, `large` ("Small", "Medium", "Large").

### 2. `Kakokite/Model/KakokiteSchema.swift`
No stored property changes. Add typed accessors to `Entry` next to
`stoolType`: `urgency: Severity?`, `pain: Severity?`,
`colour: StoolColour?`, `size: StoolSize?` (get and set through the raw
strings; an unknown stored string reads as nil), and a setter for
`stoolType`. Update the comment on the detail fields.

### 3. `Kakokite/Log/EntryDraft.swift` (new)
A pure value type the sheet edits, so nothing is written until Save:

```swift
nonisolated struct EntryDraft: Equatable, Sendable {
    var date: Date
    var stoolType: StoolType
    var urgency: Severity?
    var pain: Severity?
    var blood: Bool?
    var colour: StoolColour?
    var size: StoolSize?
    var durationMinutes: Int?   // 1...180, nil when unset
    var note: String            // "" when unset

    /// The note as stored: trimmed, nil when empty, at most 500 characters.
    var storedNote: String? { get }
}
```
`@MainActor` helpers: `init(entry: Entry)` and `func apply(to: Entry)`.

Also a pure function for the details line on a row:
`EntryDraft.summary(of:) -> [LocalizedStringResource]` or similar, giving
the parts in this order, only for what is set: urgency and pain when not
`none` ("Mild urgency", "Severe pain"), "Blood" when true, duration
("5 min"), "Note" when there is one. Colour and size are not in the line.

### 4. `Kakokite/Log/LogService.swift`
- `func update(_ entry: Entry, with draft: EntryDraft, now: Date = .now) throws`:
  refuses a date later than `now` by throwing `LogError.dateInFuture`,
  applies the draft, saves, rolls back on failure.
- Rename nothing; `undo` stays and is also what Delete uses.

### 5. `Kakokite/Log/EntrySheet.swift` (new) — `S3-edit`
A sheet with a `NavigationStack`, inline title "Entry details", Cancel
(leading) and Save (trailing, bold). A `Form`:
- **Time**: a `DatePicker` (date and time), range ending now.
- **Type**: the seven types as a row of equal buttons, each with the type
  image and its number; the selected one has an accent outline, a tinted
  background and a bold number (not colour alone). Under the row, one line
  with the selected title and summary. Each button's accessibility label is
  "Type N, summary", with the selected trait on the chosen one. At
  accessibility text sizes use a `Picker` (menu) instead of the row.
- **Urgency** and **Pain**: segmented choices None, Mild, Moderate, Severe.
  Tapping the selected segment again clears it (unset). A system segmented
  `Picker` cannot do that, so build a small reusable `OptionalSegments`
  control (buttons in a rounded track, selected one raised and bold, with
  the selected trait). At accessibility text sizes it stacks vertically.
- **Blood**: the same control with No and Yes.
- **Colour**, **Size**: menu pickers with "Not set" first.
- **How long it took**: a menu picker with "Not set", then 1, 2, 3, 5, 10,
  15, 20, 30, 45, 60 minutes ("5 min"). If the entry holds another value,
  show it as an extra option.
- **Note**: a multi-line `TextField` (placeholder "Note"), limited to 500
  characters.
- **Delete entry**: a destructive button that asks first
  (confirmation dialog: "Delete this entry?", Delete / Cancel).

Save applies the draft through `LogService.update` and dismisses. Cancel
dismisses; if the draft differs from the entry it asks "Discard changes?"
first (also on swipe-down: `interactiveDismissDisabled` while changed).
A failed save shows the existing alert wording ("That couldn't be saved.
Try again.").

### 6. `Kakokite/Log/LogView.swift`
- Each today row is a button that opens the sheet for that entry. Add the
  details line under the title (footnote, secondary) when the summary is
  not empty, and a chevron. The combined accessibility element reads type,
  time and details, with the hint "Opens entry details".
- The confirmation bar gets an "Add details" button before Undo, same
  style; it opens the sheet for the entry just logged and dismisses the
  bar. At accessibility text sizes the two buttons stack under the text.
- After the sheet closes, reload today's entries (a changed time can move
  an entry to another day; a deleted one disappears).
- Beside the Today heading, show the count ("2 movements", "1 movement")
  when there are entries.

### 7. `Kakokite/Model/FixtureData.swift`
Give some fixture entries details, deterministically, so every detail
appears at least once in the 90 days: today's type 2 entry gets mild
urgency and 5 minutes; among the pattern days include severe pain with
blood and 12 minutes, a note, a colour and a size. `-FixtureJustLogged` is
unchanged.

### 8. `Kakokite/Localizable.xcstrings`
Every new string, with a comment. Plurals for "%lld movements" and
"%lld min" use the catalog's plural variations.

## Must not change
The stored schema (no new or renamed stored properties; `SchemaTests` must
pass unchanged). One-tap logging and Undo. The type cards. Settings.
Signing, bundle ID, entitlements, versions. No History screen, tab bar or
`S3-new` in this plan.

## Acceptance criteria
1. With `-FixtureData`, today's rows show their details line (the type 2
   entry reads "Mild urgency · 5 min") and "2 movements" beside Today
   (`S1-content`).
2. Tapping a row opens Entry details with that entry's time, type and
   details filled in (`S3-edit`).
3. Changing the type and setting pain to Severe, blood to Yes, a colour, a
   size and a note, then Save, updates the row on Log (screenshots of the
   filled sheet and of Log after Save).
4. Tapping a selected urgency segment again clears it; after Save the row
   no longer shows urgency.
5. With `-FixtureJustLogged`, the confirmation shows Add details and Undo;
   Add details opens the sheet for the new entry (`S1-logged`).
6. Delete entry asks first, and Delete removes the entry from Log.
7. Cancel after a change asks "Discard changes?"; Discard leaves the entry
   unchanged.
8. The time cannot be set later than now.
9. Entry details and Log in Dark Mode and at the largest accessibility text
   size, with nothing clipped or overlapping; every control has a label.

## Tests
- `EntryDetailsTests`: raw values of `Severity`, `StoolColour` and
  `StoolSize` are stable; an unknown stored string reads as nil through the
  `Entry` accessors.
- `EntryDraftTests`: round trip `init(entry:)` then `apply(to:)` keeps
  every field; `storedNote` trims, turns empty into nil and cuts at 500;
  `summary` gives the parts in order and leaves out `none`, false and
  unset.
- `LogServiceTests`: `update` saves every field; a future date throws
  `dateInFuture` and changes nothing; moving an entry to yesterday removes
  it from `entries(onDayOf: today)`.
- `FixtureDataTests`: the fixture contains at least one entry with each
  detail set. Existing assertions stay as they are.
- All 20 existing tests still pass unchanged.
