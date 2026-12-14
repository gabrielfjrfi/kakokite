# Response to 006-entry-details

## Status
Done — tapping an entry on Log, or Add details in the confirmation, opens Entry details, where time, type and every detail can be changed and the entry deleted; rows show their details line and Today shows the count. Four visible deviations from the mockup and plan are listed below.

## Changes
- `Kakokite/Model/EntryDetails.swift` (new) — `Severity`, `StoolColour`, `StoolSize` as in the plan (stable `String` raw values, `title`). `Severity` also has `urgencySummary` and `painSummary` ("Mild urgency", "Severe pain"; nil for `none`) for the details line.
- `Kakokite/Model/KakokiteSchema.swift` — no stored property changed. `stoolType` gained a setter; new accessors `urgency`, `pain`, `colour`, `size` over the raw strings (unknown string reads as nil). Comment on the detail fields updated.
- `Kakokite/Log/EntryDraft.swift` (new) — `EntryDraft` as in the plan, `storedNote`, `init(entry:)`, `apply(to:)`, `summary(of:)` (the parts, in order) and `summaryLine(of:)` (the parts joined with " · ", nil when empty).
- `Kakokite/Log/LogService.swift` — `LogError.dateInFuture` (new enum) and `update(_:with:now:)`: refuses a future date, applies, saves, rolls back on failure. `undo` unchanged.
- `Kakokite/Log/EntrySheet.swift` (new) — the sheet `S3-edit`, and the reusable `OptionalSegments` control. `EntrySheet.Target` carries the entry and a copy of its values taken when the sheet opens.
- `Kakokite/Log/LogView.swift` — rows are buttons with the details line and a chevron; count beside Today; Add details in the confirmation; the sheet; reload after Save or Delete.
- `Kakokite/Model/FixtureData.swift` — details on fixture entries: today's type 2 has mild urgency and 5 min; in the pattern, type 1 has severe pain, blood and 12 min, type 6 a note, type 3 and type 7 a colour and a size, type 7 severe urgency and 2 min, one type 4 has pain None and blood No. Dates, types and counts are unchanged.
- `Kakokite/Localizable.xcstrings` — 47 new strings with comments; "%lld min" and "%lld movements" use plural variations. Comments of two existing strings ("%@, %@" and the save-failed alert) now mention their new uses; their text is unchanged.
- `KakokiteTests/EntryDetailsTests.swift`, `KakokiteTests/EntryDraftTests.swift` (new), `KakokiteTests/LogServiceTests.swift`, `KakokiteTests/FixtureDataTests.swift` — 12 new tests; no existing test touched.
- `plans/006-entry-details/` — 27 screenshots (all PNG, the largest 0.7 MB).

## Deviations from the plan
- **The type buttons sit together in one white card, not as seven separate tiles.** A `Form` row on iOS 27 is clipped to the row's large rounded corners, which cut into the first and last tile and into the selection outline. Inside one standard row nothing is clipped. The selected type still has the accent outline, tinted background and bold number. See [02a](006-entry-details/02a-entry-details-top.png).
- **The segments are capsule-shaped**, like iOS 27's own segmented control, for the same clipping reason (the mockup has 12 pt corners). Stacked at accessibility sizes they are rounded rectangles.
- **The line under the type row ("Type 2 · Lumpy and sausage-shaped") is the section footer**, so it is in the secondary colour rather than primary.
- **The two questions show only the title and the destructive button.** On iOS 27 a confirmation dialog on iPhone is a small popover from the button that opened it; the system leaves out the cancel button, and tapping anywhere else cancels. "Cancel" (delete) and "Keep editing" (discard) are in the code and the String Catalog for where the system does show them. "Keep editing" is a string the plan didn't name.
- **Swipe-down is blocked while there are changes; it doesn't ask.** That is what `interactiveDismissDisabled` does, as the plan names it. Cancel asks.
- **At accessibility text sizes the Type menu row shows only "Type 2"**, with the description as the footer; the full "Type 2, Lumpy and sausage-shaped" was truncated to "Type…aped" in the row. The menu options keep the full text.
- **Opening the sheet from a row also dismisses the confirmation if it is for that same entry** (the plan says so only for Add details). Otherwise Undo could act on an entry just deleted in the sheet.
- The sheet tells Log about a save or delete through a callback before it closes, rather than Log reloading when the sheet has closed, so Log never draws a deleted entry.
- `apply(to:)` clamps a duration to 1...180. The row's VoiceOver label joins type, time and details with the system list format ("Type 2, 09:28, Mild urgency, 5 min"), so it needs no new format string. The " · " between the parts of the details line is a constant in `EntryDraft`, not a catalog string.

## Verification
- Build: succeeded on iPhone 18 Pro (iOS 27.2), with Xcode's `BuildProject` and a clean `xcodebuild -configuration Debug -derivedDataPath build/`. Warnings in changed files: none. Xcode's build log has no warnings; the only "warning" text from `xcodebuild` is the existing `appintentsmetadataprocessor` note.
- Release build: succeeded (`xcodebuild -scheme Kakokite -configuration Release` for the same simulator), same single note.
- App tests: 32 passed, 0 failed (`RunAllTests`, test plan `Kakokite`, on the final code). The 20 existing tests pass unchanged, `SchemaTests` included. Added:
  - `EntryDetailsTests`: `rawValuesAreStable`, `accessorsReadAndWriteTheRawStrings`, `unknownStoredStringReadsAsNil`
  - `EntryDraftTests`: `roundTripKeepsEveryField`, `roundTripKeepsUnsetFieldsUnset`, `storedNoteTrimsEmptiesAndCuts`, `summaryGivesThePartsInOrder`, `summaryLeavesOutNoneFalseAndUnset`
  - `LogServiceTests`: `updateSavesEveryField`, `updateRefusesAFutureDateAndChangesNothing`, `updateMovingAnEntryToYesterdayRemovesItFromToday`
  - `FixtureDataTests`: `everyDetailIsSetAtLeastOnce`
- Simulator checks (iPhone 18 Pro, iOS 27.2):
  1. With `-FixtureData`, the type 2 row reads "Mild urgency · 5 min" and Today shows "2 movements" — pass — [screenshot](006-entry-details/01-log-details-line-and-count.png)
  2. Tapping the row opens Entry details with its time, type 2, Mild urgency and 5 min filled in — pass — [top](006-entry-details/02a-entry-details-top.png), [bottom](006-entry-details/02b-entry-details-bottom.png)
  3. Type changed to 1, pain Severe, blood Yes, colour Dark brown, size Large and a note, then Save: the row becomes Type 1 with "Mild urgency · Severe pain · Blood · 5 min · Note" — pass — [sheet, top](006-entry-details/03a-filled-sheet-type-changed.png), [sheet, details](006-entry-details/03b-filled-sheet-details.png), [Log after Save](006-entry-details/03c-log-after-save.png)
  4. Tapping the selected Mild again clears urgency; after Save the row no longer shows it — pass — [before](006-entry-details/04a-urgency-mild-selected.png), [cleared](006-entry-details/04b-urgency-cleared-by-second-tap.png), [Log](006-entry-details/04c-log-row-without-urgency.png)
  5. With `-FixtureJustLogged`, the confirmation shows Add details and Undo; Add details opens the sheet for the new type 4 entry and the bar goes away — pass — [bar](006-entry-details/05a-just-logged-add-details-and-undo.png), [sheet](006-entry-details/05b-add-details-opens-sheet-for-new-entry.png), [Log afterwards](006-entry-details/05c-bar-dismissed-after-sheet.png)
  6. Delete entry asks "Delete this entry?"; Delete removes it and Today shows "1 movement" — pass — [question](006-entry-details/06a-delete-asks-first.png), [Log](006-entry-details/06b-log-after-delete.png)
  7. Cancel after changing the type asks "Discard changes?"; Discard leaves the entry as it was — pass — [question](006-entry-details/07a-cancel-asks-discard-changes.png), [Log](006-entry-details/07b-after-discard-entry-unchanged.png)
  8. The time cannot be later than now: later days are dimmed and tapping the 15th does nothing; the time wheel scrolled past now snaps back to the current minute — pass — [calendar](006-entry-details/08a-later-days-unavailable-after-tapping-15.png), [time wheel](006-entry-details/08b-time-wheel-snaps-back-to-now.png)
  9. Dark Mode and largest text, nothing clipped or overlapping — pass — Dark: [Log](006-entry-details/09a-log-dark-just-logged.png), [sheet top](006-entry-details/09b-entry-details-dark-top.png), [sheet bottom](006-entry-details/09c-entry-details-dark-bottom.png). Largest text: [Log, confirmation](006-entry-details/09d-log-largest-text-just-logged.png), [Log, Today](006-entry-details/09e-log-largest-text-today.png), sheet [1](006-entry-details/09f-entry-details-largest-text-1-time-type.png), [2](006-entry-details/09g-entry-details-largest-text-2-urgency.png), [3](006-entry-details/09h-entry-details-largest-text-3-pain-blood.png), [4](006-entry-details/09i-entry-details-largest-text-4-menus-note-delete.png)
  - The screenshots for criteria 1 and 3 to 8 were taken before the last change to the code, which only affects the Type menu at accessibility text sizes; 02a, 02b and 09f to 09i are from the final build.
  - Reset afterwards: Light Mode, default text size, status bar override cleared, app stopped.
- Accessibility: largest text size and Dark Mode screenshots for both screens (criterion 9). Every control in the sheet has visible text; the type buttons are labelled "Type N, summary" and they and the segments carry the selected trait; each segment group is labelled Urgency, Pain or Blood; rows on Log read type, time and details with the hint "Opens entry details"; type images and chevrons are hidden from VoiceOver. Selection never relies on colour alone (outline and bold number; raised and bold segment). Labels were checked in code, not with VoiceOver running. Missing labels or layout problems: none. As in earlier plans, Dark Mode was shot at the default text size and the largest text in Light Mode.
- Strings: all new user-facing strings in the String Catalog: yes. The fixture note ("After a late dinner") is Debug-only fake data and is not localised.

## Open questions
None.

## Suggestions
- `SCREENS.md` S1 still says "Until S3 exists (M2), the confirmation offers only Undo and entries don't respond to taps". That sentence is now out of date.
- The confirmation bar at the largest text size, with its two stacked buttons, covers about a third of the screen ([09d](006-entry-details/09d-log-largest-text-just-logged.png)). It goes away after six seconds as before; putting the two buttons side by side would make it shorter.
- If the separate type tiles of the mockup matter, they can be had by leaving `Form` for a custom scroll view, at the cost of rebuilding the system rows (date picker, menus) by hand.
