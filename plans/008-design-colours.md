# 008 — Colours: the warm background and the accent from the mockups (lite)

## Goal
The app looks like the approved mockups in colour. Today it shows the
system's cool grey background and almost none of the accent brown.

## Why
`DESIGN.md` named system colours for backgrounds, but the approved mockups
use a warm off-white and a warm near-black, and show the accent on the main
controls. The owner noticed the difference. `DESIGN.md` is corrected in
this plan's commit; build to it.

## Scope
The `Kakokite` app target. Colour only: no layout, wording or behaviour
changes.

### 1. Colour sets in `Kakokite/Assets.xcassets` (new)
sRGB, each with an Any and a Dark appearance:

| Name | Light | Dark | Used for |
|---|---|---|---|
| `AppBackground` | `#F6F4F1` | `#121110` | Screen and sheet backgrounds |
| `AppSurface` | `#FFFFFF` | `#1E1C1A` | Cards, list and form rows, type buttons |
| `AppSeparator` | `#E4DFD9` | `#34302C` | Hairlines inside cards, where the app draws its own |
| `AppTrack` | `#E9E5E0` | `#2B2825` | The track behind the urgency, pain and blood segments |
| `AccentTint` | `#F3E7DC` | `#33271D` | Background of a selected option |

`AccentColor` is unchanged (`#9A5B2E` / `#E3A676`). Text keeps the system
label colours. Use the generated asset symbols (`Color(.appBackground)`),
not strings.

### 2. Use them everywhere
- Replace every `systemGroupedBackground` with `AppBackground` and every
  `secondarySystemGroupedBackground` with `AppSurface` (Log, History, the
  entry sheet, Settings, the store error screen, the empty state).
- `List` and `Form` screens (History, Entry details, New entry, Settings):
  hide the system scroll background and put `AppBackground` behind; rows
  use `AppSurface` (`listRowBackground`).
- Segments: track `AppTrack`; the selected segment keeps its raised look
  and bold text. Remove the now unused `raisedSegment` colour only if
  nothing else uses it.
- The selected type in the entry sheet: fill `AccentTint` (instead of the
  accent at 15% opacity), outline and bold number as now.

### 3. Show the accent where the mockups do
- The whole app is tinted with the accent (it already is through
  `AccentColor`; check nothing overrides it): the selected tab, pickers,
  menus, the date picker and the ticks in Settings.
- Toolbar buttons: the gear on Log and the plus on History draw in the
  accent. Save in the entry sheet is the prominent accent button; Cancel
  stays plain.
- The line under the type buttons in the entry sheet ("Type 2 · Lumpy and
  sausage-shaped") uses `Color(.label)`: inside a footer `.primary`
  renders grey.
- Do not colour anything as good or bad, and do not tint the type images,
  entry titles, times or counts. Delete stays system red. The confirmation
  bar on Log stays as it is.

If iOS draws a control without the tint by design (for example glass
toolbar buttons), try `.tint(.accentColor)` on that control; if the system
still declines, leave it, say so in the response, and don't fake it with a
custom control.

## Must not change
Layout, text, behaviour, the stored schema, tests' expectations, signing,
bundle ID, entitlements, versions. `AccentColor`, the type images and the
app icon.

## Acceptance criteria
1. Log with `-FixtureData` in Light Mode: warm background, white cards,
   accent gear, accent selected tab. Screenshot beside nothing else: it is
   compared with `design/s1-log.jpg`.
2. History with `-FixtureData -StartOnHistory`: warm background, white day
   cards, accent plus (compare `design/s2-history.jpg`).
3. Entry details: warm background, white rows, `AppTrack` segment tracks,
   the selected type on `AccentTint`, accent Save (compare
   `design/s3-entry.jpg`).
4. Settings: warm background, white rows, accent tick.
5. Each of the four in Dark Mode: near-black warm background, `AppSurface`
   cards, light accent; text contrast stays at least 4.5:1 for body text
   (state the pairs you checked).
6. Log and History at the largest accessibility text size still hold.
7. No `systemGroupedBackground` or `secondarySystemGroupedBackground` left
   in the app target (show the search result).

## Tests
No new tests (colour only). All 49 existing tests pass unchanged.
