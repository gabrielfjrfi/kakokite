# Response to 012-release-prep

## Status

Done. All nine acceptance criteria pass. Three accessibility findings are left
as open questions; none blocks release in my view.

## Changes

- `Kakokite.xcodeproj/project.xcproj`: iPhone orientations are now
  `UIInterfaceOrientationPortrait` only. The iPad key is untouched.
- `Kakokite/Report/ReportView.swift`: the Include fiber toggle shows only when
  fiber can be read and the period has movements (`ReportOptions.showsFiberOption`).
  `includeFiber` keeps its value while the toggle is hidden.
- `KakokiteTests/ReportOptionsTests.swift` (new): `fiberOptionHiddenWithoutMovements`
  and `fiberOptionShownWithMovementsWhenFiberCanBeRead`.
- `Kakokite/Log/EntrySheet.swift`: two accessibility fixes from the audit. The
  Note field has the label "Note" (it had only a placeholder, which goes once
  there is text), and the type image inside each type button is hidden from
  assistive technology (the button's label already names the type).
- `store/screenshots/` (new): six PNGs for the store listing.
- `plans/012-release-prep/` (new): 52 screenshots and 14 accessibility dumps.

No strings added, no dependencies, no change to signing, bundle ID,
entitlements, versions, docs, fixtures or existing tests. Nothing committed.

## Deviations from the plan

- The two `EntrySheet.swift` fixes go beyond the two changes the plan names;
  I made them under the plan's rule that each audit finding is fixed or raised.
- The accessibility audit read the app's real accessibility elements (label,
  value, hint, traits, custom actions) with the debugger and Xcode's UI
  hierarchy. I did not run VoiceOver itself with speech.
- On the iPhone 18 Pro Max I drove the simulator with `xcrun simctl` and
  Xcode's device tools. The request to attach the simulator panel to that
  device was not answered, so I did not use the panel there.
- An "iPhone Duo" (folding) simulator is installed. I did not sweep it: the
  plan asks for the smallest and largest iPhone, and I used iPhone 17e
  (390 x 844 pt) and iPhone 18 Pro Max (440 x 956 pt).
- Two Info.plist keys do not exist in the shape the plan names; see
  criterion 7.

## Verification

- **Build:** succeeded (Xcode, iPhone 18 Pro Max, iOS 27.2). Warnings: none in
  the whole project, so none in the changed files.
- **Release build:** succeeded. Only message is the tool note "Metadata
  extraction skipped" from `appintentsmetadataprocessor`.
- **App tests:** 120 passed, 0 failed, run after the last code change. Added
  `ReportOptionsTests/fiberOptionHiddenWithoutMovements` and
  `fiberOptionShownWithMovementsWhenFiberCanBeRead`. No existing test changed.
- **Simulator checks:** iPhone 17e, iPhone 18 Pro Max and iPhone 17, all iOS 27.2.

  1. **Portrait only: pass.** With the device in landscape, Log, History and
     Trends stay portrait; Safari on the same device rotates.
     [Log](012-release-prep/01a-landscape-device-log-stays-portrait.jpg),
     [History](012-release-prep/01b-landscape-device-history-stays-portrait.jpg),
     [Trends](012-release-prep/01c-landscape-device-trends-stays-portrait.jpg),
     [control](012-release-prep/01-control-safari-rotates-in-landscape.jpg).
  2. **Report without movements: pass.** `-FixtureData -StartOnReport`, fiber
     turned off, To set to 14 Sep 2026 (the day before the first entry): "No
     movements in this period.", no toggle. To set back: toggle returns, still off.
     [Before](012-release-prep/02a-report-fiber-off.jpg),
     [empty](012-release-prep/02b-report-empty-no-fiber-toggle.jpg),
     [back](012-release-prep/02c-report-period-back-fiber-still-off.jpg).
  3. **Every state on both sizes: pass, no problem found.** Nothing clipped,
     overlapping or unreachable.

     | State | iPhone 17e | iPhone 18 Pro Max |
     | --- | --- | --- |
     | S1-empty | [pass](012-release-prep/17e-S1-empty.jpg) | [pass](012-release-prep/promax-S1-empty.jpg) |
     | S1-content | [pass](012-release-prep/17e-S1-content.jpg) | [pass](012-release-prep/promax-S1-content.jpg) |
     | S1-logged | [pass](012-release-prep/17e-S1-logged.jpg) | [pass](012-release-prep/promax-S1-logged.jpg) |
     | S2-empty | [pass](012-release-prep/17e-S2-empty.jpg) | [pass](012-release-prep/promax-S2-empty.jpg) |
     | S2-content | [pass](012-release-prep/17e-S2-content.jpg) | [pass](012-release-prep/promax-S2-content.jpg) |
     | S3-edit | [pass](012-release-prep/17e-S3-edit.jpg), [bottom](012-release-prep/17e-S3-edit-bottom.jpg) | [pass](012-release-prep/promax-S3-edit.jpg), [bottom](012-release-prep/promax-S3-edit-bottom.jpg) |
     | S3-new | [pass](012-release-prep/17e-S3-new.jpg) | [pass](012-release-prep/promax-S3-new.jpg) |
     | S4-empty | [pass](012-release-prep/17e-S4-empty.jpg) | [pass](012-release-prep/promax-S4-empty.jpg) |
     | S4-nohealth | [pass](012-release-prep/17e-S4-nohealth.jpg) | [pass](012-release-prep/promax-S4-nohealth.jpg) |
     | S4-nofiber | [pass](012-release-prep/17e-S4-nofiber.jpg) | [pass](012-release-prep/promax-S4-nofiber.jpg) |
     | S4-content | [pass](012-release-prep/17e-S4-content.jpg) | [pass](012-release-prep/promax-S4-content.jpg) |
     | S5-options | [pass](012-release-prep/17e-S5-options.jpg) | [pass](012-release-prep/promax-S5-options.jpg) |
     | S5-empty | [pass](012-release-prep/17e-S5-empty.jpg) | [pass](012-release-prep/promax-S5-empty.jpg) |
     | S6-settings | [pass](012-release-prep/17e-S6-settings.jpg) | [pass](012-release-prep/promax-S6-settings.jpg) |

  4. **Largest accessibility text, iPhone 17e: pass.** Text wraps, nothing is
     cut off, everything is reachable by scrolling.
     [Log](012-release-prep/17e-ax5-S1-content.jpg),
     [History](012-release-prep/17e-ax5-S2-content.jpg),
     Entry details [1](012-release-prep/17e-ax5-S3-edit.jpg) [2](012-release-prep/17e-ax5-S3-edit-2.jpg) [3](012-release-prep/17e-ax5-S3-edit-3.jpg),
     [Trends](012-release-prep/17e-ax5-S4-content.jpg),
     Report [1](012-release-prep/17e-ax5-S5-options.jpg) [2](012-release-prep/17e-ax5-S5-options-2.jpg) [3](012-release-prep/17e-ax5-S5-options-3.jpg),
     [Settings](012-release-prep/17e-ax5-S6-settings.jpg).
  5. **Accessibility audit:** see Accessibility below.
  6. **Release build ignores arguments: pass.** Release app on an iPhone 17
     that had never run the app, launched with
     `-FixtureData -StartOnReport -FixtureNoHealth`, opens on Log with "Nothing
     logged today". The Release binary contains none of the fixture argument
     strings (Debug: 5).
     [Screenshot](012-release-prep/06-release-build-ignores-arguments.jpg).
  7. **Info.plist of the Release build:**
     - `ITSAppUsesNonExemptEncryption` = `false`
     - `NSHealthShareUsageDescription` = "Kakokite reads your dietary fiber from
       Apple Health to show it next to your movements. It never writes to Apple
       Health."
     - `CFBundleShortVersionString` = `1.0` (`CFBundleVersion` = `1`)
     - Orientation: there is no plain `UISupportedInterfaceOrientations` key.
       `UISupportedInterfaceOrientations~iphone` = `[UIInterfaceOrientationPortrait]`.
       `UISupportedInterfaceOrientations~ipad` still lists four, as the plan
       says to leave it; `UIDeviceFamily` = `[1]`, so it is not used.
     - Icon: there is no top-level `CFBundleIconName`. It is
       `CFBundleIcons` > `CFBundlePrimaryIcon` > `CFBundleIconName` = `AppIcon`.
  8. **Store screenshots: pass.** Six PNGs, each 1320 x 2868, no alpha, from
     the iPhone 18 Pro Max, light, default text size, clock 9:41:
     [Log](../store/screenshots/01-log.png),
     [Entry details](../store/screenshots/02-entry-details.png),
     [History](../store/screenshots/03-history.png),
     [Trends](../store/screenshots/04-trends.png),
     [Trends table](../store/screenshots/05-trends-table.png),
     [Report](../store/screenshots/06-report.png).
  9. **Dark Mode, iPhone 17e: pass.**
     [Report empty](012-release-prep/17e-dark-S5-empty.jpg),
     [Log](012-release-prep/17e-dark-S1-content.jpg),
     [History](012-release-prep/17e-dark-S2-content.jpg),
     [Trends](012-release-prep/17e-dark-S4-content.jpg).

- **Other release checks:**
  - Privacy manifest matches the code: the only required-reason API used is
    UserDefaults (`@AppStorage`), declared with CA92.1. No file timestamp, boot
    time, disk space or keyboard APIs.
  - No placeholder text in Swift string literals or in the 170 String Catalog
    entries; no stale catalog entries.
- **Accessibility:** element dumps per state are in
  `plans/012-release-prep/voiceover-*.txt`. `voiceover-S3-new.txt` was taken
  before the Note fix; `voiceover-S3-edit.txt` after.
  - Log: seven type buttons read "Type N, description" with the hint "Logs a
    movement now"; today's rows and the confirmation bar's Add details and
    Undo are labelled. No finding beyond open question 2.
  - History: day headers are headings ("Today, 2 movements"); rows have the
    hint "Opens entry details" and a Delete custom action. No finding.
  - Entry details: type buttons report selected; every picker and toggle is
    labelled. Two findings, both fixed (Note label, decorative type image).
    Open questions 1 and 3.
  - Trends: each chart is one element with a spoken summary, for example "29
    movements in 4 weeks, 1.0 per day, most often type 4."; weekly table rows
    read as sentences. No finding.
  - Report: options, toggle and share buttons labelled; share buttons report
    disabled in the empty state. Open question 1.
  - Settings: every row labelled. No finding.
  - Tab bar: labelled. Decorative images are hidden throughout.
  - Reduce Motion: the code has no custom animation (`withAnimation`,
    `.animation`, `.transition`, `matchedGeometryEffect`, `symbolEffect`); all
    motion is the system's.
  - Nothing relies on colour alone; Dark Mode and the largest text size hold
    (criteria 4 and 9).
- **Strings:** none added. "Note" was already in the String Catalog.

## Open questions

1. The system date pickers (Report From and To, entry Time) read as "Date
   Picker" plus the value; only the text beside them says which is which.
   **Recommendation:** leave it, it is the system control's standard behaviour.
2. The Log confirmation bar (Add details, Undo) goes after 6 seconds, which is
   short with VoiceOver. The entry can still be opened or deleted from its row.
   **Recommendation:** ship v1 as is and plan a small follow-up that keeps the
   bar while VoiceOver is running.
3. With the Note field empty, VoiceOver may now say "Note" twice (label and
   placeholder). I could not confirm this without running VoiceOver with
   speech. **Recommendation:** check on your iPhone during TestFlight; fix
   only if it does.

## Suggestions

- Store screenshots use fixture data relative to now, so today's entry shows
  about 19:01 under a 9:41 clock. A fixed fixture clock would tidy this.
- `03-history.png` shows a "Severe pain · Blood" row. Decide whether you want
  that on the store page.
- The Settings Done button is a plain label-coloured button (already noted in
  the plan 008 response).
- The iPhone Duo was not swept; worth one pass if you want to support it well.
- I left Xcode's run destination on iPhone 18 Pro Max (27.2); it was iPhone 18
  Pro. I shut down the three simulators I started and reset the text size,
  appearance, status bar and Trends range I changed on them.
