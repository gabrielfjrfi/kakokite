# iOS architecture

## What this app is
One paragraph: who uses it, what problem it solves, iPhone only, iOS <min>+.
Details live in `PRODUCT.md`; screens and states in `SCREENS.md` if present.

## Layers
- `<CorePackage>/` — pure Swift logic and networking, no UIKit/SwiftUI.
  (Only if `SPEC.md` is kept; otherwise say "no core package".)
- App target — SwiftUI views and view models (`@Observable`), Keychain, settings.

## Data flow
From launch to result on screen, step by step.

## Persistence and migration
What is stored (SwiftData, Codable files, UserDefaults for preferences only),
where, and its current schema version. Every model change bumps the version
and ships a migration plus a test that loads the previous format. Never
delete user data on a failed migration; keep the old file and show an error.

## Security and privacy
- Tokens in the Keychain, `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`.
- Never log a token or put one in an error message.
- Cached personal data in Application Support with file protection, excluded
  from backup.
- Any backend secret lives in that platform's secret store, never the repo.
- No third-party analytics or crash SDKs by default. Crashes, hangs and energy
  come from Xcode Organizer and MetricKit; feedback from TestFlight.

## Accessibility and localization
- Dynamic Type, VoiceOver labels, Dark Mode and Reduce Motion supported on
  every screen (see `CLAUDE.md`).
- All user-facing text in `Localizable.xcstrings`. English only for v1 unless
  `PRODUCT.md` says otherwise; adding a language later is then a translation
  job, not a code change.

## Debug and fake data
Launch arguments (`-FixtureData`, `-Fixture…Fails`) and what each one fakes.
Each screen state (in `SCREENS.md` or the plans) names the argument that
reaches it. Debug-only, `#if DEBUG`.

## Testing and CI
- Core: `swift test --package-path <CorePackage>` against `Fixtures/`.
- App: `<TestTarget>` for view models, formatting, rules and migrations.
- UI: checked by screenshots on a simulator per plan.
- Xcode Cloud: every pull request builds Debug and Release and runs all
  tests; every merge to `main` archives and uploads to TestFlight. A pull
  request is not merged while Xcode Cloud is failing.

## Release
Bundle ID, team, versioning (`MARKETING_VERSION` set by hand per release;
build numbers from Xcode Cloud), privacy policy and support URLs (docs/ on
GitHub Pages), `PrivacyInfo.xcprivacy`, and a demo/sample mode App Review can
use without real accounts. The full list is `RELEASE.md`.

## Deliberately out of scope for v1
Copied from the non-goals in `PRODUCT.md`, plus technical ones.
