# 004 — The approved design on the Log screen

## Goal
The Log screen looks like the approved mockup: the seven type characters on
the buttons and in today's list, type buttons in a two-column grid on a
grouped background, and the warm accent colour. The app has its real icon,
a smiling kite.

## Milestone
D1 Design. Restyles `S1-empty`, `S1-content` and `S1-logged`. No new screen
states and no new behaviour.

## Why
The owner approved the design on 14 December 2026 (`DESIGN.md`, mockups in
`design/`). The coordinator has already committed the artwork and colours:
image sets `Type1` … `Type7` (SVG, vector preserved), the `AccentColor`
colour set (light `#9A5B2E`, dark `#E3A676`) and the new
`AppIcon-1024.png`. This plan makes the code use them. It also removes
three build settings left over from a multi-platform template, which the
owner approved removing after plan 003's report.

## Scope
The `Kakokite` app target and `KakokiteTests`. Read `DESIGN.md` and look at
`design/s1-log.jpg`, `design/s1-log-empty.jpg` and `design/s1-log-dark.jpg`
first. The mockups show a tab bar, chevrons on entry rows, an "Add details"
link and detail lines under entries: those belong to M2 and are **not**
part of this plan.

### 1. `Kakokite/Model/StoolType.swift`
Replace `symbolName` with the name of the type's image set:

```swift
/// The asset catalog image for the type ("Type1" … "Type7").
var imageName: String { "Type\(rawValue)" }
```

### 2. `Kakokite/Log/LogView.swift`
- Screen background: `Color(.systemGroupedBackground)`, edge to edge.
- Type buttons: a two-column grid with 8 pt gaps; type 7 spans the full
  width. Each button is a card: `Color(.secondarySystemGroupedBackground)`
  with corner radius 16, the type image at 36 pt (scaled with
  `@ScaledMetric`, decorative, hidden from accessibility), then the title
  (headline, primary) over the summary (footnote, secondary), leading
  aligned. Minimum height 68 pt. The pressed state must be visible (a
  custom `ButtonStyle` that dims the card is fine). At accessibility text
  sizes the grid becomes one column. Keep the accessibility label and hint
  exactly as they are.
- Today: the entries sit in one card of the same surface colour and radius,
  separated by dividers. Each row: the type image at 30 pt, the title
  (headline), and the time trailing (subheadline, secondary, monospaced
  digits). At accessibility text sizes the time goes under the title. Drop
  the summary line from the row. The row stays one combined accessibility
  element that reads the time and the type.
- The empty line ("Nothing logged today") keeps its wording.
- Confirmation bar: keep its behaviour and wording; give it the look of the
  mockup if that is simple (dark bar, Undo as a plain bold button), and
  make sure it still passes contrast in Light and Dark Mode. Otherwise
  leave it as it is and say so.
- No hard-coded colours: the accent comes from `AccentColor` through the
  default tint.

### 3. `Kakokite.xcodeproj`
Remove `ENABLE_APP_SANDBOX`, `ENABLE_USER_SELECTED_FILES` and
`REGISTER_APP_GROUPS` from the `Kakokite` app target (every configuration
that has them). Confirm `ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME`
is `AccentColor` for the app target; add it if it is missing. Nothing else
in the project changes.

## Must not change
Signing, bundle ID, team, entitlements files, versions. The artwork (SVGs,
app icon, colour values): if Xcode rejects or misrenders an SVG, stop and
describe it under Open questions instead of redrawing it. `LogService`, the
model and the schema. User-facing wording. `DESIGN.md` and `design/`.

## Acceptance criteria
1. With `-FixtureEmpty`, Log shows the seven type cards in two columns with
   their characters, type 7 full width, and "Nothing logged today"
   (`S1-empty`).
2. With `-FixtureData`, today's entries are in one card, each with its
   character, title and time (`S1-content`).
3. With `-FixtureJustLogged`, the confirmation bar shows and Undo removes
   the entry (`S1-logged`); screenshots before and after Undo.
4. Tapping a type card in `-FixtureEmpty` logs it, as before (screenshot
   after the tap).
5. Each of criteria 1 to 3 also in Dark Mode and at the largest
   accessibility text size, with nothing clipped or overlapping.
6. The simulator's Home Screen shows the kite icon.
7. The three settings are gone from `project.xcproj`, and the built app's
   entitlements are the same as before the change (show
   `codesign -d --entitlements -` of the simulator build before and after,
   or explain why they are identical).

## Tests
- `StoolTypeTests.everyTypeHasAnImage`: for every case,
  `UIImage(named: type.imageName)` is not nil. If the test bundle can't
  see the app's asset catalog, stop with an open question rather than
  weakening the test.
- All 16 existing tests still pass unchanged.
