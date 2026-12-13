# Response to 004-design-on-log

## Status
Done — the Log screen has the approved look, the kite icon is on the Home Screen, the three settings are gone, and every check passes.

## Changes
- `Kakokite/Model/StoolType.swift` — `symbolName` replaced by `imageName` ("Type1" … "Type7"), as in the plan.
- `Kakokite/Log/LogView.swift` — grouped background edge to edge; type buttons are cards in a two-column grid with 8 pt gaps (type 7 full width, one column at accessibility text sizes) with the type image, title and summary; a `CardButtonStyle` dims the card while pressed; today's entries sit in one card with dividers, each row showing image, title and trailing time (time under the title at accessibility text sizes), without the summary line; the confirmation bar has the mockup's look.
- `Kakokite.xcodeproj/project.xcproj` — removed `ENABLE_APP_SANDBOX`, `ENABLE_USER_SELECTED_FILES` and `REGISTER_APP_GROUPS` from the `Kakokite` target; added `ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor`, which was missing.
- `KakokiteTests/StoolTypeTests.swift` — added `everyTypeHasAnImage`.
- `plans/004-design-on-log/` (new) — 14 screenshots.

## Deviations from the plan
None in what changed. Notes on choices the plan left open:
- Confirmation bar: restyled as in the mockup. It is an inverted bar built from semantic colours (`Color(.label)` behind, `Color(.systemBackground)` text), so it is black with white text in Light Mode and white with black text in Dark Mode: the highest contrast available in both. Undo is a plain, bold, underlined button with a 44 pt tap target. Behaviour and wording are unchanged.
- The three settings were removed with Xcode's `UpdateTargetBuildSetting`. The same tool refused the accent setting ("Unknown build setting: ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME"), as it refused the icon setting in plan 003, so I added that one line to `project.xcproj` by hand. The build picks it up: `actool ... --accent-color AccentColor` in the log, and `NSAccentColorName = AccentColor` in the built Info.plist (Debug and Release).
- The settings are not per configuration in this project format; each existed once on the target, so one removal covers Debug and Release.
- VoiceOver now reads a today row as type then time ("Type 4, 09:24"), following the new visual order; it is still one combined element.
- All seven SVGs compile and render correctly; nothing was redrawn.

## Verification
- Build: succeeded on iPhone 18 Pro (iOS 27.2), through Xcode's `BuildProject` and `xcodebuild -configuration Debug -derivedDataPath build/`. Warnings in changed files: none. Xcode's build log has no warnings or errors; the only "warning" text in the `xcodebuild` output is the existing `appintentsmetadataprocessor` note "Metadata extraction skipped, no AppIntents.framework dependency found".
- Release build: succeeded (`xcodebuild -scheme Kakokite -configuration Release -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath build/ build`), same single note.
- App tests: 17 passed, 0 failed (`RunAllTests`, test plan `Kakokite`). Added: `StoolTypeTests.everyTypeHasAnImage`. The 16 existing tests are unchanged and pass. The test bundle is hosted by the app, so `UIImage(named:)` sees the app's asset catalog.
- Simulator checks (iPhone 18 Pro, iOS 27.2):
  1. `-FixtureEmpty`: seven type cards in two columns with their characters, type 7 full width, "Nothing logged today" — pass — [screenshot](004-design-on-log/01-empty.png)
  2. `-FixtureData`: today's entries in one card, each with character, title and time — pass — [screenshot](004-design-on-log/02-content.png)
  3. `-FixtureJustLogged`: confirmation bar shows, and Undo removes the entry — pass — [before Undo](004-design-on-log/03a-just-logged.png), [after Undo](004-design-on-log/03b-after-undo.png)
  4. `-FixtureEmpty`, tap the Type 3 card: it is logged, with the confirmation — pass — [screenshot](004-design-on-log/04-tapped-type-3.png)
  5. Criteria 1 to 3 in Dark Mode and at the largest accessibility text size, nothing clipped or overlapping — pass:
     - Dark Mode: [empty](004-design-on-log/05a-empty-dark.png), [content](004-design-on-log/05b-content-dark.png), [just logged](004-design-on-log/05c-just-logged-dark.png)
     - Largest text, empty: [top](004-design-on-log/05d-empty-largest-text-top.png), [scrolled to Today](004-design-on-log/05e-empty-largest-text-today.png)
     - Largest text, content: [scrolled to Today](004-design-on-log/05f-content-largest-text-today.png)
     - Largest text, just logged: [top with the bar](004-design-on-log/05g-just-logged-largest-text-top.png), [scrolled to Today](004-design-on-log/05h-just-logged-largest-text-today.png)
  6. Home Screen shows the kite icon — pass — [screenshot](004-design-on-log/06-home-screen-icon.jpg) (half-size JPEG; the PNG was 3.7 MB)
  7. The three settings are gone from `project.xcproj` (`grep -c` for the three names returns 0), and the built app's entitlements are the same as before — pass. `codesign -d --entitlements -` prints no entitlements for a simulator build, before or after: simulator builds are signed ad hoc and carry their entitlements in the binary's `__TEXT,__entitlements` section instead. I extracted that section (`segedit -extract __TEXT __entitlements`) from the Debug and Release builds made before the change and from the builds made after it; `cmp` reports them identical. Before and after, both configurations:
     ```
     <dict>
     	<key>application-identifier</key>
     	<string>YL2729T2LZ.com.gabrielfernandez.kakokite</string>
     </dict>
     ```
- Accessibility: largest text size and Dark Mode screenshots above for all three states of the one screen touched. The type images are decorative and hidden from VoiceOver; the type buttons keep their label and hint exactly; Undo has visible text; a today row is one combined element. Missing labels or layout problems: none. Simulator text size and appearance were reset afterwards.
- Strings: no new user-facing strings.

## Open questions
None.

## Suggestions
- Nothing on the Log screen uses the accent colour yet: the old tinted buttons are now neutral cards and Undo sits on the inverted bar. The accent is wired up and will show once the tab bar, links and main buttons arrive in M2.
- On iPhone 18 Pro the system balances wrapped lines, so two summaries take three lines in the two-column grid ("Lumpy and / sausage- / shaped", "Sausage- / shaped with / cracks"); the mockup shows two. Nothing is clipped. Shorter wording or a non-breaking hyphen would fix it, but that is a wording change, so it is left alone.
- The mockup's "3 movements" count beside Today and its longer empty line ("Tap a type when it happens") are not in this plan and were not added.
- At the largest text size the type images scale to about 90 pt with `@ScaledMetric`, as the plan asks. If that takes too much width from the text, a cap could be considered.
