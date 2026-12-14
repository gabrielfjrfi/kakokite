# 012 — Release prep: checks, portrait only, App Store screenshots

## Goal
The app is ready to submit as far as the code and the simulator can show:
every screen state holds on the smallest and the largest supported iPhone,
the accessibility checks in `RELEASE.md` are done, the Release build shows
no debug behaviour, and the App Store screenshots exist. Two small changes
for the user: the app is portrait only, and the Report screen no longer
offers Include fiber when the period has no movements.

## Milestone
M5 Release prep. Changes `S5-empty`. Checks every state in `SCREENS.md`.

## Why
`RELEASE.md` lists what must be true before the first submission. The
landscape orientations are a template leftover: no screen was designed or
checked in landscape. The fiber option in an empty period has no effect
(noted in the response to plan 011).

## Scope
The `Kakokite` app target and `KakokiteTests`, plus new evidence files
under `plans/012-release-prep/` and `store/screenshots/`. No stored model
change, no new capability, no third-party code. The coordinator has
already written `docs/privacy.md`, `docs/index.md` and `store/listing.md`;
do not edit them.

### 1. `Kakokite.xcodeproj/project.xcproj`: portrait only
Set `INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone` to
`UIInterfaceOrientationPortrait` (it is now Portrait, LandscapeLeft and
LandscapeRight). This is the only project-file change allowed. Do not
touch signing, team, bundle IDs, entitlements, versions or the iPad key.

### 2. `Kakokite/Report/ReportView.swift`: no fiber option in S5-empty
When the chosen period has no movements, do not show the Include fiber
toggle (and no fiber line on the card). It comes back, with its previous
value, when the period has movements again.

### 3. Sweep: every screen state on two iPhones (check, fix only if small)
On the smallest-screen iPhone simulator that can run this app (iOS 26 or
later; if none is installed, the smallest installed, and say which) and on
the largest (a Pro Max), in Light appearance at the default text size,
open every state in `SCREENS.md` (S1 to S6, all their states) using the
fixture arguments in `ARCHITECTURE.md`, and screenshot each on both
devices. Then on the smallest device, repeat the main state of each
screen at the largest accessibility text size.
- Problem = clipped or overlapping text, a control that cannot be
  reached, content hidden under a bar, or a colour not from `DESIGN.md`
  (the system date-picker pills and the switch's off track are known and
  accepted).
- Fix a problem only if the fix is a few lines in the view concerned and
  changes no behaviour; show before and after. List anything bigger under
  *Open questions* with a recommendation and do not fix it.

### 4. Accessibility audit (check, fix only if small)
- VoiceOver: for every screen, read the accessibility hierarchy (the
  simulator's accessibility inspection, or by reading the view code where
  that is not possible, saying which) and list, per screen, any control
  without a label, any label that does not say what the control does, any
  decorative image not hidden, and whether the reading order follows the
  screen. Check specifically: the swipe Delete on History rows is
  reachable as a VoiceOver action; the two charts on Trends have a spoken
  summary or audio-graph description; the seven type buttons read their
  type and summary.
- Reduce Motion: list every animation or transition in the app's code and
  whether it respects Reduce Motion (system transitions do on their own).
- Missing labels and undeclared decorative images may be fixed (strings
  through the String Catalog). Anything else is reported, not fixed.

### 5. Release-build checks (report only)
- Build Release for the simulator, install it on a clean simulator and
  launch it with `-FixtureData -StartOnReport -FixtureNoHealth`: the app
  must open on Log with an empty real store, ignoring all three. Screenshot.
- From the built Release app's `Info.plist`, quote
  `ITSAppUsesNonExemptEncryption`, `NSHealthShareUsageDescription`,
  `CFBundleShortVersionString`, `UISupportedInterfaceOrientations` and
  `CFBundleIconName`.
- `PrivacyInfo.xcprivacy`: confirm from the code that UserDefaults is the
  only required-reason API category used (file timestamp, system boot
  time, disk space and active keyboard APIs are the other categories). Do
  not change the file; report a mismatch.
- Search user-facing strings for placeholder text ("TODO", "Lorem",
  "Placeholder") and report.

### 6. `store/screenshots/` (new): App Store screenshots
On the Pro Max simulator, Light appearance, default text size, Debug build
with `-FixtureData`, clean status bar
(`xcrun simctl status_bar booted override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3`,
cleared afterwards), save six PNGs, each exactly 1320 x 2868 (or 1290 x
2796 if that is what the largest installed simulator gives; say which),
without an alpha channel:
`01-log.png` (S1 with today's entries), `02-entry-details.png` (S3 with
details filled in), `03-history.png`, `04-trends.png` (3 months, fiber
visible), `05-trends-table.png` (Trends scrolled to the weekly table),
`06-report.png` (S5-options). Confirm size and no alpha with `sips -g
pixelWidth -g pixelHeight -g hasAlpha`.

## Must not change
Signing, team, bundle IDs, entitlements, versions; the stored model;
fixtures and existing tests; `docs/`, `store/listing.md`, `PRODUCT.md`,
`ROADMAP.md`, `RELEASE.md`, `CHANGELOG.md`, `SCREENS.md`,
`PrivacyInfo.xcprivacy`. No new features. No redesign of any screen.

## Acceptance criteria
1. On an iPhone simulator, rotating the device to landscape leaves every
   tab in portrait.
2. With `-FixtureData -StartOnReport`, setting From and To to a day before
   the first entry shows `S5-empty` with no Include fiber toggle; setting
   the period back shows the toggle with the value it had.
3. Every `SCREENS.md` state has a screenshot on the smallest and on the
   largest iPhone, and the response has a table: state, device, pass or
   the problem found.
4. The main state of each screen holds at the largest accessibility text
   size on the smallest iPhone.
5. The accessibility audit lists its findings per screen; every finding is
   either fixed (with a screenshot or the hierarchy output) or listed as
   an open question.
6. The Release build ignores the fixture and start arguments.
7. The five `Info.plist` values are quoted, and the orientation list has
   portrait only.
8. `store/screenshots/` holds the six PNGs at the stated size without
   alpha.
9. Dark Mode: the Report screen in `S5-empty` and one screenshot of each
   tab on the smallest iPhone.

## Tests
- If section 2 needs logic, keep it testable: a pure value (for example
  on the view's loaded state) saying whether the fiber option is shown,
  with a test `fiberOptionHiddenWithoutMovements`. All existing tests pass
  unchanged.

## Notes on evidence size
Save sweep screenshots as half-size JPEG (`sips -Z` to half the pixel
height, `-s format jpeg`), named
`plans/012-release-prep/<device>-<state>.jpg`. Only `store/screenshots/`
are full-size PNG.
