# Response to 001-project-setup

## Status
Done — every scope item is implemented and every check ran and passed.

## Changes
- `Kakokite.xcodeproj/project.xcproj` — project-level `IPHONEOS_DEPLOYMENT_TARGET = 26.0`; app target `SWIFT_VERSION = 6` and `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO`; new `KakokiteTests` unit test target (folder `KakokiteTests/`, Swift 6, hosted by the app through `TEST_HOST`/`BUNDLE_LOADER`, depends on `Kakokite`).
- `Kakokite.xcodeproj/xcshareddata/xcschemes/Kakokite.xcscheme` (new) — shared scheme; builds the app, Test action runs `KakokiteTests`.
- `Kakokite/KakokiteApp.swift` (renamed from `MyApp.swift`) — type renamed to `KakokiteApp`; creates one `AppEnvironment` from the process arguments and puts it in the SwiftUI environment.
- `Kakokite/AppEnvironment.swift` (new) — `FixtureMode`, `AppEnvironment` (arguments read only inside `#if DEBUG`) and the `@Entry var appEnvironment` environment value.
- `Kakokite/ContentView.swift` — placeholder screen: "Kakokite" heading, "Fake data" underneath when fake data is on, in a scroll view; `Playgrounds` import and `#Playground` removed, one `#Preview` kept.
- `Kakokite/Localizable.xcstrings` (new) — String Catalog, English, with "Kakokite" and "Fake data".
- `Kakokite/PrivacyInfo.xcprivacy` (new) — no tracking, no tracking domains, no collected data, UserDefaults with reason `CA92.1`.
- `KakokiteTests/AppEnvironmentTests.swift` (new) — the five Swift Testing tests from the plan.
- `plans/001-project-setup/` (new) — five screenshots.

## Deviations from the plan
- The shared scheme and two project edits were made by hand, as the plan allows. Xcode's tools can't share a scheme, set a project-level build setting or add a target dependency. Hand edits: `Kakokite.xcscheme` (standard scheme XML), the project-level deployment target, and `"dependencies": ["Kakokite"]` on the test target. Proven by building: Xcode lists the scheme as shared and finds the five tests, and the build log shows "Explicit dependency on target 'Kakokite'".
- Xcode's only unit test template is multi-platform, so the new test target came with iPhone, iPad, Mac and Vision settings and its own deployment target of 27.2. I set it to iPhone only (`SUPPORTED_PLATFORMS = iphoneos iphonesimulator`, `TARGETED_DEVICE_FAMILY = 1`) and removed its deployment target so it inherits 26.0 from the project. The plan doesn't list these settings, but a test bundle hosted by an iPhone-only app can't run anywhere else.
- `FixtureMode` and `AppEnvironment` are marked `nonisolated`. The app target defaults to `MainActor` isolation; without this, the `Sendable` types and the test target (which is not `MainActor` by default) would not compile cleanly in Swift 6.

## Verification
- Build: succeeded on iPhone 18 Pro (iOS 27.2), in Xcode (`BuildProject`) and with `xcodebuild`. Warnings in changed files: none. The only warning in the log is the toolchain's "Metadata extraction skipped, no AppIntents.framework dependency found", which is not from any file.
- Release build: succeeded (`xcodebuild -scheme Kakokite -configuration Release`, same simulator). Warnings in changed files: none.
- Core tests: not applicable, there is no core package.
- App tests: 5 passed, 0 failed, both with Xcode's `RunAllTests` and `xcodebuild -scheme Kakokite test`. Tests added: `fixtureDataArgument`, `fixtureEmptyArgument`, `bothArgumentsPreferEmpty`, `noArguments`, `unknownArgumentIgnored`.
- Simulator checks (iPhone 18 Pro, iOS 27.2, Debug build):
  1. Testing the `Kakokite` scheme runs `KakokiteTests` and every test passes — pass — `** TEST SUCCEEDED **`, 5 of 5.
  2. Debug and Release builds succeed with no warnings in changed files — pass.
  3. `-FixtureData` shows "Kakokite" with "Fake data" underneath — pass — [screenshot](001-project-setup/03-fixture-data.png)
  4. `-FixtureEmpty` also shows "Fake data" — pass — [screenshot](001-project-setup/04-fixture-empty.png)
  5. No arguments shows "Kakokite" and no "Fake data" — pass — [screenshot](001-project-setup/05-no-arguments.png)
  6. With `-FixtureData`, readable at the largest text size and in Dark Mode — pass — [largest text](001-project-setup/06a-fixture-data-largest-text.png), [Dark Mode](001-project-setup/06b-fixture-data-dark-mode.png)
  7. iPhone only, deployment target 26.0, Swift 6, privacy manifest in the bundle, shared scheme — pass:
     ```
     $ xcodebuild -project Kakokite.xcodeproj -target Kakokite -configuration Release -sdk iphonesimulator -showBuildSettings | grep ...
         IPHONEOS_DEPLOYMENT_TARGET = 26.0
         SUPPORTED_PLATFORMS = iphoneos iphonesimulator
         SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor
         SWIFT_VERSION = 6
         TARGETED_DEVICE_FAMILY = 1

     $ ls build/Build/Products/Release-iphonesimulator/Kakokite.app/ | grep PrivacyInfo
     PrivacyInfo.xcprivacy

     $ plutil -p build/Build/Products/Release-iphonesimulator/Kakokite.app/Info.plist | grep ...
       "ITSAppUsesNonExemptEncryption" => false
       "MinimumOSVersion" => "26.0"
       "UIDeviceFamily" => [ 0 => 1 ]

     $ ls Kakokite.xcodeproj/xcshareddata/xcschemes/
     Kakokite.xcscheme
     ```
     The test target also resolves to `IPHONEOS_DEPLOYMENT_TARGET = 26.0` and `SWIFT_VERSION = 6`.
- Unchanged, as required: `PRODUCT_BUNDLE_IDENTIFIER = com.gabrielfernandez.kakokite`, `DEVELOPMENT_TEAM`, `CODE_SIGN_STYLE = Automatic`, `MARKETING_VERSION = 1.0`, `CURRENT_PROJECT_VERSION = 1`. No entitlements were added.
- Accessibility: largest text size and Dark Mode screenshots for the one screen (06a, 06b). The screen has no controls, so no labels are needed; the heading has the header trait. Missing labels or layout problems: none.
- Strings: all new user-facing strings in the String Catalog: yes ("Kakokite", "Fake data").
- The simulator's text size, appearance and status bar were reset afterwards and the simulator shut down.

## Open questions
None.

## Suggestions
- Xcode's own tools staged three paths in git while creating the target and renaming files (`KakokiteApp.swift` rename, `AppEnvironmentTests.swift`). Nothing is committed; the rest is unstaged or untracked. `git add -A` before committing covers everything.
- The test target's bundle ID is `com.gabrielfernandez.KakokiteTests`, as the template made it. Renaming it to `com.gabrielfernandez.kakokite.tests` would match the app's lowercase ID; it has no effect on the App Store.
- The test target has no `DEVELOPMENT_TEAM`. That is fine on a simulator and for Xcode Cloud's simulator tests; running tests on a real iPhone would need the team set on it, which is a signing change for the owner or a plan.
- The test target still carries the template's unused `MACOSX_DEPLOYMENT_TARGET` and `XROS_DEPLOYMENT_TARGET` settings. They do nothing now and could be removed.
- The app target's Info settings still list iPad orientations (`UISupportedInterfaceOrientations_iPad`) from the template; harmless for an iPhone-only app.
