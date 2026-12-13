# Response to 005-appearance-setting

## Status
Done — Log has a gear button that opens Settings with Appearance (System, Light, Dark); the choice applies at once, including to the open sheet, and is remembered. One deviation in how the choice is applied (below).

## Changes
- `Kakokite/Settings/Appearance.swift` (new) — the `Appearance` enum exactly as in the plan: raw values `system`, `light`, `dark`, `storageKey`, `title`, `colorScheme`, `init(storedValue:)`.
- `Kakokite/Settings/SettingsView.swift` (new) — the sheet S6: `NavigationStack`, inline title "Settings", a `Form` with one section holding the inline `Picker` over `Appearance.allCases` (checkmark on the selection), the footer, and Done in the toolbar. Reads and writes the choice with `@AppStorage(Appearance.storageKey)`.
- `Kakokite/KakokiteApp.swift` — reads the choice with `@AppStorage(Appearance.storageKey)` and applies it to the root content (the normal content and `StoreErrorView`) through a small private `WindowAppearance` view that sets the window's `overrideUserInterfaceStyle`.
- `Kakokite/Log/LogView.swift` — a top-trailing toolbar button (`gearshape`, accessibility label "Settings") that presents `SettingsView` as a sheet. Nothing else on the screen changed.
- `Kakokite/Localizable.xcstrings` — the seven new strings, each with a comment. The catalog is now sorted the way Xcode sorts it, which moved two existing keys ("Log", "Sausage-shaped with cracks") without changing them.
- `KakokiteTests/AppearanceTests.swift` (new) — `rawValuesAreStable`, `colorSchemes`, `unknownStoredValueFallsBackToSystem`.
- `plans/005-appearance-setting/` — 13 screenshots.

## Deviations from the plan
- **The choice is applied to the window, not with `.preferredColorScheme`.** I implemented the plan's way first and it failed criteria 4 and 5 on iOS 27.2: with `.preferredColorScheme` on the root only, a sheet opened while Light was chosen stayed light after choosing Dark (Log behind it went dark); with the modifier also inside `SettingsView` (the plan's fallback), choosing System left the sheet stuck in the previous scheme, because a sheet doesn't take `nil` back. Setting `overrideUserInterfaceStyle` on the window, from a 20-line `UIViewRepresentable` in `KakokiteApp.swift`, makes everything in the window follow at once: screens, the open sheet and alerts, and `.unspecified` follows the iPhone again. `Appearance.colorScheme` is still what feeds it. `SettingsView` needs no modifier of its own.
- **"Appearance" is the section header, not a row.** An inline `Picker` inside a `Section` shows its label as a first row that looks like a fourth option. The picker keeps the label "Appearance" (hidden with `.labelsHidden()`), and the section header shows the same string.
- `@AppStorage` holds an optional `String`; `Appearance(storedValue:)` turns it into the choice, so an unknown stored value reads as System in both places.

## Verification
- Build: succeeded on iPhone 18 Pro (iOS 27.2), through Xcode's `BuildProject` and `xcodebuild -configuration Debug -derivedDataPath build/`. Warnings in changed files: none. Xcode's build log has no warnings or errors; the only "warning" text in the `xcodebuild` output is the existing `appintentsmetadataprocessor` note "Metadata extraction skipped, no AppIntents.framework dependency found".
- Release build: succeeded (`xcodebuild -scheme Kakokite -configuration Release -destination 'platform=iOS Simulator,id=<iPhone 18 Pro, iOS 27.2>' -derivedDataPath build/ build`), same single note.
- App tests: 20 passed, 0 failed (`RunAllTests`, test plan `Kakokite`). Added: `AppearanceTests/rawValuesAreStable`, `colorSchemes`, `unknownStoredValueFallsBackToSystem`. The 17 existing tests pass unchanged.
- Simulator checks (iPhone 18 Pro, iOS 27.2), all with `-FixtureData` and no `-appearance` argument, on the final build:
  1. Log shows a gear button; tapping it opens Settings with Appearance and three options, System selected — pass — [Log](005-appearance-setting/01a-log-gear-button.png), [Settings](005-appearance-setting/01b-settings-system-selected.png)
  2. Simulator in Dark Mode, choosing Light turns the sheet and Log light at once — pass — [before, sheet dark](005-appearance-setting/02a-simulator-dark-settings-system.png), [chose Light, sheet light](005-appearance-setting/02b-simulator-dark-chose-light-sheet.png), [Log after Done](005-appearance-setting/02c-simulator-dark-log-light-after-done.png)
  3. After quitting and relaunching, still light with the simulator in Dark Mode — pass — [screenshot](005-appearance-setting/03-relaunched-still-light-simulator-dark.png)
  4. Simulator in Light Mode, choosing Dark turns the app dark — pass — [sheet](005-appearance-setting/04a-simulator-light-chose-dark-sheet.png), [Log after Done](005-appearance-setting/04b-simulator-light-log-dark-after-done.png)
  5. Choosing System again follows the simulator — pass — [chose System, simulator light](005-appearance-setting/05a-chose-system-simulator-light-sheet-light.png), [simulator switched to dark, sheet follows](005-appearance-setting/05b-system-simulator-dark-sheet-dark.png), [Log on System, simulator dark](005-appearance-setting/05c-system-log-follows-simulator-dark.png)
  6. Settings at the largest accessibility text size, nothing clipped; the gear button has the accessibility label "Settings" (`.accessibilityLabel(Text("Settings"))` in `LogView`) — pass — [Settings](005-appearance-setting/06a-settings-largest-text.png), [Log with the gear](005-appearance-setting/06b-log-largest-text-gear.png)
  - Also checked: launching with `-FixtureData -appearance dark` on a light simulator opens the app dark, so the argument override works for screenshots.
  - Reset afterwards: the simulator is back in Light Mode at the default text size, and the stored `appearance` value was removed from the app's preferences.
- Accessibility: largest text size — Settings (06a) and Log (06b); Dark Mode — Settings (02a, 04a, 05b) and Log (04b, 05c). The selection is marked by a checkmark, not by colour alone. The only control without visible text is the gear button, which has the label "Settings". As in earlier plans, Dark Mode was shot at the default text size and the largest text size in Light Mode. Missing labels or layout problems: none.
- Strings: all new user-facing strings in the String Catalog: yes ("Settings", "Appearance", "System", "Light", "Dark", "Done", "System follows your iPhone's setting.").

## Open questions
None.

## Suggestions
- `SCREENS.md` S6 and the plan describe Appearance as a picker label; on screen it is a section header above the three options. No wording changed, so I left the docs alone.
- While an `-appearance` launch argument is set, choosing another option in Settings does not change the look until the app is launched without it (the argument wins over the stored value). That only affects screenshot runs.
