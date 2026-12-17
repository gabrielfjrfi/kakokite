# Response to 014-size-chips-and-duration-slider

## Status
Done — Entry details has Size chips above Urgency, a duration slider and one row of colour swatches; each takes one gesture and is saved. The black swatch that was faint in Dark Mode now shows, with the new `SwatchOutline` colour.

## Changes
- `Kakokite/Log/EntrySheet.swift` — Size section with `OptionalSegments` before Urgency; duration slider and colour swatch sections after Blood; the last card holds only Note. The three menu pickers and `durationOptions` are gone.
- `Kakokite/Log/DurationStops.swift` (new) — the slider's stops: `count`, `minutes(at:)`, `index(of:)`, built with `init(existing:)`.
- `Kakokite/Assets.xcassets/Stool*.colorset` (new) — the eight swatch colours from `DESIGN.md`, one value for both modes.
- `Kakokite/Localizable.xcstrings` — new "%lld minutes" with singular and plural; translator comments of "%lld min", "Colour", "How long it took", "Not set" and "Size" updated because they described menus. No existing text changed.
- `KakokiteTests/DurationStopsTests.swift` (new) — tests for the stops.
- `plans/014-size-chips-and-duration-slider/` — 14 screenshots and the VoiceOver element dump.

## Deviations from the plan
- None in behaviour. Choices the plan left open:
  - The duration and colour values sit on the header line, right-aligned; at accessibility text sizes they go under the header.
  - The unfilled part of the slider track stays the system's fill grey, and the thumb the system's white: SwiftUI's `Slider` has no setting for either. The filled part is the accent colour.
  - On iPhone 17e the circles are about 32 pt, not 36, to leave room for the ring in an equal eighth of the row. Each tap area is about 43 pt wide and 44 pt tall.
  - An index that isn't a stop returns nil from `minutes(at:)`.

## Verification
- Build: succeeded on iPhone 18 Pro (iOS 27.2) with Xcode, and on iPhone 17e with `xcodebuild`. Warnings in changed files: none. `xcodebuild` prints only the existing `appintentsmetadataprocessor` note.
- After the `SwatchOutline` change: built again for iPhone 17e with `xcodebuild` (succeeded, no new warnings) and all app tests run again (127 passed, 0 failed, counting each parameterised case). The Release build was not repeated.
- Release build: succeeded (before the `SwatchOutline` change).
- App tests: all passed, 0 failed, on the final code (124 tests; 127 counting each parameterised case). No existing test changed. Added `DurationStopsTests`: `firstStopIsNotSet`, `everyStandardChoiceMapsBothWays`, `anotherExistingValueIsInsertedInOrder` (4, 12 and 90), `standardExistingValueAddsNoStop`, `unknownIndexIsNil`.
- Simulator checks (iPhone 17e, iOS 27.2, the narrowest iPhone installed):
  1. Size chips above Urgency; second tap clears; Save stores — pass — [Medium selected](014-size-chips-and-duration-slider/01a-size-chips-medium-selected.png), [reopened after Save](014-size-chips-and-duration-slider/01b-reopened-size-saved.png), [cleared by second tap](014-size-chips-and-duration-slider/01c-size-cleared-by-second-tap.png). Today's fixture entries have no size, so I chose Medium and saved it to show a stored size. I didn't save the cleared state; `EntryDraftTests/roundTripKeepsUnsetFieldsUnset` covers writing unset values.
  2. Slider shows the value, follows the drag and is saved — pass — [5 min](014-size-chips-and-duration-slider/02a-duration-5-min-colour-not-set.png), [60 min](014-size-chips-and-duration-slider/02b-duration-60-min-green-selected.png), [Not set](014-size-chips-and-duration-slider/02c-duration-not-set-colour-cleared.png), [15 min, reopened after Save](014-size-chips-and-duration-slider/02d-reopened-duration-and-colour-saved.png)
  3. A duration that isn't a standard choice keeps its value — pass — [the fixtures' 12 min entry](014-size-chips-and-duration-slider/03-duration-12-min-not-a-standard-stop.png), and `DurationStopsTests`
  4. New entry: Size unset, duration and Colour Not set — pass — [top](014-size-chips-and-duration-slider/04a-new-entry-size-unset.png), [bottom](014-size-chips-and-duration-slider/04b-new-entry-duration-and-colour-not-set.png)
  - 4b. Green shows its name, ring and checkmark; second tap clears; Save stores; eight swatches in one row — pass — [selected](014-size-chips-and-duration-slider/02b-duration-60-min-green-selected.png), [cleared](014-size-chips-and-duration-slider/02c-duration-not-set-colour-cleared.png), [reopened after Save](014-size-chips-and-duration-slider/02d-reopened-duration-and-colour-saved.png)
  5. Light, Dark and largest text — pass — Light: the shots above. Dark: [top](014-size-chips-and-duration-slider/05a-dark-top.png), [bottom, Black selected](014-size-chips-and-duration-slider/05b-dark-black-selected.png), [bottom, no colour chosen](014-size-chips-and-duration-slider/05e-dark-colour-not-set.png). Largest text: [size](014-size-chips-and-duration-slider/05c-largest-text-size.png), [duration and colour](014-size-chips-and-duration-slider/05d-largest-text-duration-colour.png)
     - Swatches with the new outline, unselected: black, dark brown and pale are clearly visible in both modes. In Light, black and dark brown stand out by their fill, and pale by its fill and outline. In Dark, pale stands out by its fill, and dark brown by its outline and, less strongly, its fill. Black's fill still matches the card, so it reads as a clear ring with a dark centre; the outline's contrast with the card is 3.6:1 (it was 1.3:1).
     - Retaken with the new outline: 02b, 05a and the new 05e. The other shots that show swatches (02a, 02c, 02d, 03, 04b, 05b, 05d) still have the old outline.
  6. VoiceOver dump — pass — [dump](014-size-chips-and-duration-slider/06-voiceover-element-dump.txt): "How long it took", "5 minutes", adjustable; eight buttons named by colour, Green selected. A throwaway test (deleted) ran the adjust action and it moved one stop at a time, stopping at both ends. Checked through the accessibility tree, not by listening to VoiceOver.
- Accessibility: largest text and Dark Mode shots under criterion 5. Missing labels: none. Layout problems: none. Contrast: the black swatch in Dark Mode, fixed with `SwatchOutline` (criterion 5).
- Strings: all new user-facing strings in the String Catalog: yes.

## Open questions
None. The faint black swatch in Dark Mode is answered by `SwatchOutline`.

## Suggestions
- `store/screenshots/02-entry-details.png` and `design/s3-entry.jpg` show the old menus; retake the store screenshot before release.
