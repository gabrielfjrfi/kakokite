# 001 — Project setup and ground rules

## Goal
The repo has the structure every later plan relies on: a core Swift package
with golden-fixture tests (if the app keeps `SPEC.md`), a fake-data launch
mode, an app test target, a String Catalog, accessibility basics, release
groundwork, and a scheme Xcode Cloud can build and test. The app launches to
a placeholder screen.

## Milestone
M0 Foundations (`ROADMAP.md`, if the app has one). The placeholder screen is
replaced by the first feature plan.

## Why
Later plans need `swift test`, app tests and simulator screenshots with fake
data to verify anything, and Xcode Cloud needs one scheme that runs every
test. Setting this up first keeps every plan checkable and every merge
shippable to TestFlight.

## Prerequisites (owner, before implementing)
- `PRODUCT.md` approved; `ARCHITECTURE.md` says whether there is a core
  package.
- Xcode project created as `<AppName>`, iPhone only, iOS <min>+, signed with
  the paid team, bundle ID `<com.you.app>` (final; changing it later is
  painful).
- Branch `plan/001-project-setup` checked out on the Mac (the coordinator
  does this).

## Scope

### 1. `<CorePackage>/` (new Swift package; skip sections 1 and 2 if
`ARCHITECTURE.md` says there is no core package)
- `Package.swift`, library target `<CorePackage>`, test target
  `<CorePackage>Tests`.
- One placeholder public type and one test that loads
  `Fixtures/example-input.json` and compares with
  `Fixtures/example-expected.json`.

### 2. `Fixtures/` (new)
`example-input.json` and `example-expected.json`, made-up data only.

### 3. App target
- Add `<CorePackage>` as a local package dependency.
- `AppEnvironment.swift` (new): reads launch arguments; `-FixtureData`
  switches to fake data, Debug builds only.
- `ContentView.swift`: placeholder screen with the app name as a heading and
  the text "Fake data" when `-FixtureData` is on. Both strings come from the
  String Catalog, use system text styles (Dynamic Type) and semantic colours.
- `Localizable.xcstrings` (new): String Catalog with the strings above,
  development language English.

### 3b. Release groundwork
- `TARGETED_DEVICE_FAMILY = 1` and `SUPPORTED_PLATFORMS` iPhone only (no
  iPad, Mac or visionOS) unless the owner wants them.
- `PrivacyInfo.xcprivacy` (new) in the app target, declaring
  required-reason APIs used (UserDefaults: CA92.1) and no tracking.
- `MARKETING_VERSION = 1.0`, `CURRENT_PROJECT_VERSION = 1` (later build
  numbers come from Xcode Cloud; no plan changes them).
- `ITSAppUsesNonExemptEncryption = NO` in the app's Info settings.

### 4. `<TestTarget>` (new app test target)
One test that `AppEnvironment` parses `-FixtureData`.

### 5. Shared scheme `<Scheme>`
- Marked *Shared* so it is committed (`xcshareddata/xcschemes/`) and Xcode
  Cloud can see it.
- Its Test action runs `<TestTarget>` and `<CorePackage>Tests`, so one
  `xcodebuild test` covers everything.

### 6. `scripts/` (optional, if the app uses personal data)
`report.sh` runs the core on real data from the Mac, reading tokens from the
macOS login keychain, writing to `reports/<date>/report.txt` (gitignored).

## Must not change
Bundle ID, signing team, `CLAUDE.md`, `AGENTS.md`, `plans/README.md`, and
the product docs (`PRODUCT.md`, `SCREENS.md`, `ROADMAP.md`, `RELEASE.md`,
`CHANGELOG.md`).

## Acceptance criteria
1. `swift test --package-path <CorePackage>` passes.
2. Testing the `<Scheme>` scheme runs and passes both `<TestTarget>` and
   `<CorePackage>Tests`.
3. Debug and Release builds succeed for an iPhone simulator.
4. Launching with `-FixtureData` shows the placeholder with "Fake data".
5. Launching without it shows the placeholder without "Fake data".
6. At the largest accessibility text size and in Dark Mode, the placeholder
   is fully readable (screenshot each).
7. The app target's device family is iPhone only, `PrivacyInfo.xcprivacy` is
   in the app bundle, and `<Scheme>` is a shared scheme.

## Tests
- `<CorePackage>Tests.testExampleFixture` — output equals expected JSON.
- `AppEnvironmentTests.testFixtureDataArgument` — flag parsed.

## After merge (owner)
Set up Xcode Cloud as in `SETUP.md` step 7 and tick the first App Store
Connect items in `RELEASE.md`.
