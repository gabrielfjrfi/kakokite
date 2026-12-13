# 001 — Project setup and ground rules

## Goal
The repo has the structure every later plan relies on: a fake-data launch
mode, an app test target, a String Catalog, accessibility basics, release
groundwork, and one shared scheme that builds the app and runs every test.
The app launches to a placeholder screen. Nothing of the real product is
built yet.

## Milestone
M0 Foundations (`ROADMAP.md`). The placeholder screen is replaced by the
first M1 plan. No `SCREENS.md` state is built here.

## Why
Later plans need app tests and simulator screenshots with fake data to verify
anything, and Xcode Cloud needs one shared scheme that runs every test.
Setting this up first keeps every plan checkable and every merge shippable to
TestFlight.

## Starting point
The owner created the project with Xcode 27. What exists:
- `Kakokite.xcodeproj` in Xcode's JSON project format
  (`Kakokite.xcodeproj/project.xcproj`, not `project.pbxproj`). One target,
  `Kakokite`, whose sources are the `Kakokite/` folder (folder membership, so
  a new file in that folder joins the target without a project edit).
- `Kakokite/MyApp.swift` (`@main struct MyApp`), `Kakokite/ContentView.swift`
  (template "Hello, world!", with a `#Playground` block) and
  `Kakokite/Assets.xcassets`.
- No test target and no shared scheme.
- Build settings today: `IPHONEOS_DEPLOYMENT_TARGET = 27.2`,
  `SWIFT_VERSION = 5.0`, `TARGETED_DEVICE_FAMILY = 1`,
  `SUPPORTED_PLATFORMS = iphoneos iphonesimulator`,
  `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, `MARKETING_VERSION = 1.0`,
  `CURRENT_PROJECT_VERSION = 1`, `GENERATE_INFOPLIST_FILE = YES`.

Prefer making project changes (new target, scheme, build settings) through
Xcode's own tools. If you edit `project.xcproj` by hand, use
`DocumentationSearch` first, keep the edit minimal, and prove it by building
afterwards. If you cannot add the test target or the shared scheme reliably,
do everything else, then stop with an open question that says exactly what
the owner should click in Xcode.

## Scope
The `Kakokite` app target, a new `KakokiteTests` target and a shared scheme.
There is no core package, no `Fixtures/` folder and no `scripts/` folder.

### 1. Project build settings (`Kakokite.xcodeproj`)
- `IPHONEOS_DEPLOYMENT_TARGET = 26.0` (project level, so both targets get it).
- `SWIFT_VERSION = 6` for the app target and the test target (Swift 6
  language mode, strict concurrency). Keep
  `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`.
- Add `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO` to the app target.
- Leave as they are: `TARGETED_DEVICE_FAMILY`, `SUPPORTED_PLATFORMS`,
  `MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`, everything about signing,
  and every other setting.

### 2. `Kakokite/KakokiteApp.swift` (renamed from `MyApp.swift`)
Rename the file and the type to `KakokiteApp`. It creates one
`AppEnvironment` from `ProcessInfo.processInfo.arguments` and puts it in the
SwiftUI environment for `ContentView`.

### 3. `Kakokite/AppEnvironment.swift` (new)
```swift
enum FixtureMode: Equatable, Sendable {
    case none      // real data
    case data      // -FixtureData
    case empty     // -FixtureEmpty
}

struct AppEnvironment: Equatable, Sendable {
    let fixtureMode: FixtureMode
    init(arguments: [String])
    var usesFakeData: Bool { fixtureMode != .none }
}
```
- `-FixtureData` gives `.data`, `-FixtureEmpty` gives `.empty`; if both are
  present, `-FixtureEmpty` wins. Anything else gives `.none`.
- The arguments are only read inside `#if DEBUG`. In a Release build
  `fixtureMode` is always `.none`, whatever the arguments.
- Make it available to views with a SwiftUI `EnvironmentValues` entry
  (`@Entry var appEnvironment`), default `AppEnvironment(arguments: [])`.
- No stored data, no fake entries yet: this plan only parses the mode.

### 4. `Kakokite/ContentView.swift`
Replace the template content with the placeholder screen:
- The app name "Kakokite" as a heading (`.font(.largeTitle)`, with the
  header accessibility trait).
- The text "Fake data" underneath (`.font(.body)`, secondary foreground
  style) only when `appEnvironment.usesFakeData` is true.
- Remove `import Playgrounds` and the `#Playground` block. Keep one
  `#Preview`.
- Both strings come from the String Catalog. System text styles and semantic
  colours only. The content must stay fully visible at the largest
  accessibility text size (allow wrapping; scroll if needed).

### 5. `Kakokite/Localizable.xcstrings` (new)
String Catalog, development language English, containing "Kakokite" and
"Fake data".

### 6. `Kakokite/PrivacyInfo.xcprivacy` (new)
Privacy manifest in the app target: `NSPrivacyTracking` false, no tracking
domains, no collected data types, and one accessed API type, UserDefaults
(`NSPrivacyAccessedAPICategoryUserDefaults`) with reason `CA92.1`, which
later plans use for preferences.

### 7. `KakokiteTests` (new unit test target)
- A unit test bundle hosted by the `Kakokite` app, sources in a
  `KakokiteTests/` folder, using Swift Testing (`import Testing`,
  `@testable import Kakokite`).
- `KakokiteTests/AppEnvironmentTests.swift` with the tests listed under
  Tests.

### 8. Shared scheme `Kakokite`
- Marked *Shared*, so the scheme file is in
  `Kakokite.xcodeproj/xcshareddata/xcschemes/` and gets committed.
- Its Test action runs `KakokiteTests`, so testing the `Kakokite` scheme runs
  every test.

## Must not change
- The bundle ID, the signing team and signing style, entitlements,
  `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION`. (The coordinator sets
  the final bundle ID separately, once the owner has chosen it.)
- `CLAUDE.md`, `AGENTS.md`, `plans/README.md`, `.claude/settings.json`,
  `.gitignore`, and the product docs (`PRODUCT.md`, `SCREENS.md`,
  `ROADMAP.md`, `ARCHITECTURE.md`, `RELEASE.md`, `CHANGELOG.md`).
- No third-party dependency, no SwiftData model, no HealthKit, and none of
  the real screens.

## Acceptance criteria
1. Testing the `Kakokite` scheme on an iPhone simulator runs `KakokiteTests`
   and every test passes.
2. Debug and Release builds of the `Kakokite` scheme succeed for an iPhone
   simulator, with no warnings in the files this plan adds or changes.
3. Launching with `-FixtureData` shows the heading "Kakokite" with
   "Fake data" underneath.
4. Launching with `-FixtureEmpty` also shows "Fake data".
5. Launching with no arguments shows "Kakokite" and no "Fake data".
6. With `-FixtureData`, the placeholder is fully readable at the largest
   accessibility text size and in Dark Mode (one screenshot each).
7. The app target is iPhone only with deployment target 26.0 and Swift 6
   language mode, `PrivacyInfo.xcprivacy` is inside the built app bundle, and
   the scheme file exists under `xcshareddata/xcschemes/`. Show each with a
   command and its output in the response; no screenshot is needed for this
   one.

Screenshots for criteria 3 to 6 go in `plans/001-project-setup/`.

## Tests
In `AppEnvironmentTests` (Swift Testing):
- `fixtureDataArgument` — `["Kakokite", "-FixtureData"]` gives `.data` and
  `usesFakeData == true`.
- `fixtureEmptyArgument` — `["Kakokite", "-FixtureEmpty"]` gives `.empty`
  and `usesFakeData == true`.
- `bothArgumentsPreferEmpty` — both arguments give `.empty`.
- `noArguments` — `["Kakokite"]` gives `.none` and `usesFakeData == false`.
- `unknownArgumentIgnored` — `["Kakokite", "-Something"]` gives `.none`.

## After merge (owner)
Set up Xcode Cloud as in `SETUP.md` step 7 and tick the first App Store
Connect items in `RELEASE.md`.
