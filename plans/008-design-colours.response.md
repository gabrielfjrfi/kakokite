# Response to 008-design-colours

## Status
Done — every acceptance criterion passes; one open question on the selected segment's colour in Dark Mode.

## Changes
- `Kakokite/Assets.xcassets/AppBackground.colorset`, `AppSurface.colorset`, `AppSeparator.colorset`, `AppTrack.colorset`, `AccentTint.colorset` (new) — the five sRGB colour sets from the plan's table, each with an Any and a Dark appearance.
- `Kakokite/Log/LogView.swift` — screen background `AppBackground`; type cards and the Today card `AppSurface`; the hairline between Today's rows `AppSeparator`; the gear tinted with the accent.
- `Kakokite/History/HistoryView.swift` — list scroll background hidden with `AppBackground` behind; rows `AppSurface`; the empty state on `AppBackground`; the plus tinted with the accent.
- `Kakokite/Log/EntrySheet.swift` — form scroll background hidden with `AppBackground` behind; rows `AppSurface`; segment track `AppTrack`; selected type filled with `AccentTint`; the line under the type buttons in `Color(.label)`; Save is the prominent accent button.
- `Kakokite/Settings/SettingsView.swift` — form scroll background hidden with `AppBackground` behind; rows `AppSurface`.
- `Kakokite/KakokiteApp.swift` — the store error screen sits on `AppBackground`.

## Deviations from the plan
1. **The selected segment keeps `raisedSegment`; it was not removed.** The plan's wording suggested it would become unused. I tried `AppSurface` for the selected segment: in Light Mode it is identical (white), but in Dark Mode `AppSurface` (`#1E1C1A`) is darker than `AppTrack` (`#2B2825`), so the selected segment looks sunk, not raised ([what that looked like](008-design-colours/x1-not-used-segment-appsurface-dark.png)). The plan also says the segment "keeps its raised look", so I left the existing colour (white in light, system grey 2 in dark). See Open questions.
2. **Save's label has its own colour while Save is available:** `AppBackground` (near-white on the brown in light, near-black on the light brown in dark). The system's prominent button draws white text, which on the Dark Mode accent `#E3A676` is about 2.1:1. With `AppBackground` it is 4.9:1 in light and 9.0:1 in dark. While Save is unavailable (new entry, no type) the label is left to the system's dimmed style.
3. **Menus stay untinted.** The tick in the Colour, Size and duration menus and the pickers' current values draw in the label colours; iOS draws menus monochrome by design and nothing in the app overrides the tint. The date picker's chips are the system's grey. Left as they come, as the plan says. The Settings ticks, the selected tab, the gear, the plus and Save do show the accent.

Small reading of the plan: `AppSeparator` is used for the one hairline the app draws itself (between rows of Log's Today card). List and form separators are the system's and unchanged. The store error screen had no background set; it now has `AppBackground` as the plan lists it.

## Verification
- Build: succeeded on iPhone 18 Pro (iOS 27.2), with Xcode's `BuildProject` and with `xcodebuild`. Warnings in changed files: none.
- Release build: succeeded.
- App tests: 49 passed, 0 failed. None added or changed.
- Simulator checks (iPhone 18 Pro, iOS 27.2):
  1. Log, Light Mode: warm background, white cards, accent gear, accent selected tab — pass — [screenshot](008-design-colours/01-log-light.png)
  2. History: warm background, white day cards, accent plus — pass — [screenshot](008-design-colours/02-history-light.png)
  3. Entry details: warm background, white rows, `AppTrack` tracks, selected type on `AccentTint`, accent Save — pass — [top](008-design-colours/03a-entry-details-light.png), [scrolled](008-design-colours/03b-entry-details-light-scrolled.png); also [New entry with Save unavailable](008-design-colours/03c-new-entry-save-unavailable.png)
  4. Settings: warm background, white rows, accent tick — pass — [screenshot](008-design-colours/04-settings-light.png)
  5. Dark Mode, all four — pass — [Log](008-design-colours/05a-log-dark.png), [History](008-design-colours/05b-history-dark.png), [Entry details](008-design-colours/05c-entry-details-dark.png), [scrolled](008-design-colours/05d-entry-details-dark-scrolled.png), [Settings](008-design-colours/05e-settings-dark.png). Contrast pairs checked (WCAG ratio, dark): label on `AppBackground` 18.9, on `AppSurface` 17.0, on `AppTrack` 14.7, on `AccentTint` 14.5, on the raised segment 6.0; secondary label on `AppBackground` 6.3, on `AppSurface` 5.9; accent on `AppBackground` 9.0, on `AppSurface` 8.1; Save's label on the accent 9.0; Delete's red on `AppSurface` 5.0. All at least 4.5.
  6. Log and History at the largest accessibility text size still hold — pass — [Log](008-design-colours/06a-log-largest-text.png), [History](008-design-colours/06b-history-largest-text.png)
  7. No `systemGroupedBackground` or `secondarySystemGroupedBackground` left — pass — `grep -rn "GroupedBackground" Kakokite KakokiteTests` prints nothing (exit code 1).
- Accessibility: Dark Mode screenshots for all four screens above; largest text size for Log and History above, plus [Entry details](008-design-colours/06c-entry-details-largest-text.png) and [Settings](008-design-colours/06d-settings-largest-text.png). No control was added or lost its label; the gear ("Settings") and plus ("Add entry") keep theirs. Layout problems: none. Not checked on screen: the store error screen, which no launch argument reaches; its change is one background line.
- Strings: no new user-facing strings ("Save" is the existing key).

Simulator appearance, text size and status bar were reset afterwards.

## Open questions
1. In Dark Mode, should the selected segment stay the system's cool grey (as now, and as built: raised, 6.0:1 with its label), or do you want a warm raised colour added to DESIGN.md for it? `AppSurface` can't do it: it is darker than the track. Recommendation: keep it as built for this plan, and add a warm colour (something near `#4A443E`) in a later design pass if the grey bothers you in [the dark screenshot](008-design-colours/05c-entry-details-dark.png).

## Suggestions
- In Light Mode the system's secondary label is about 3.3:1 on `AppBackground` and 3.4:1 on white (times, counts, descriptions). That is the system colour and was the same before this plan, but it is under 4.5:1; a slightly darker app-defined secondary would fix it.
- Done in Settings is a plain button. If it should be the prominent accent button like Save, that is one line.
- `plans/008-design-colours/x1-not-used-segment-appsurface-dark.png` is evidence for deviation 1 only; it can be left out of the pull request.
