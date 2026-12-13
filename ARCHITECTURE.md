# iOS architecture

## What this app is
Kakokite is a private log of bowel movements for one person: log an entry,
review the history, see how often. iPhone only, iOS 26+. Details live in
`PRODUCT.md`; screens and states in `SCREENS.md`.

## Layers
- No core package. The app has no rules or calculations that justify one, so
  there is no `SPEC.md`. If real logic appears, a plan adds both.
- App target: SwiftUI views and view models (`@Observable`), SwiftData for
  entries. Small pure types (for example the summary calculation) live in the
  app target and are covered by the app test target.

## Data flow
Launch opens the SwiftData store, or an in-memory store filled with fake
data when a fixture launch argument is set. The Log screen queries entries
sorted by time. The entry sheet inserts or updates one entry. The Summary
screen computes its counts from the same entries with a pure function.
Nothing leaves the device; the app makes no network requests.

## Persistence and migration
- One model, `Entry`: `id` (UUID), `date`, `stoolType` (1 to 7, optional),
  `note`. Stored with SwiftData in Application Support.
- The schema is versioned (`VersionedSchema` with a `SchemaMigrationPlan`)
  from the first version. Every model change adds a version, a migration and
  a test that loads a store in the previous format.
- Never delete user data on a failed migration; keep the old store and show
  an error.
- UserDefaults is for preferences only.

## Security and privacy
- The store has file protection and is health data: never logged, never put
  in an error message, never sent anywhere.
- The app has no tokens, keys or backend. If that changes, tokens go in the
  Keychain with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`.
- No third-party analytics or crash SDKs. Crashes, hangs and energy come from
  Xcode Organizer and MetricKit; feedback from TestFlight.

## Accessibility and localization
- Dynamic Type, VoiceOver labels, Dark Mode and Reduce Motion supported on
  every screen (see `CLAUDE.md`).
- All user-facing text in `Localizable.xcstrings`. English only for v1;
  adding a language later is then a translation job, not a code change.

## Debug and fake data
Debug-only (`#if DEBUG`) launch arguments, each using an in-memory store:
- `-FixtureData`: several weeks of made-up entries covering all seven types.
- `-FixtureEmpty`: no entries.

Each screen state in `SCREENS.md` names the argument that reaches it.

## Testing and CI
- App: the app test target covers view models, the summary calculation,
  formatting and migrations.
- UI: checked by screenshots on a simulator per plan.
- Xcode Cloud: every pull request builds Debug and Release and runs all
  tests; every merge to `main` archives and uploads to TestFlight. A pull
  request is not merged while Xcode Cloud is failing.

## Release
Bundle ID and team are set when the owner creates the Xcode project.
`MARKETING_VERSION` is set by hand per release; build numbers come from Xcode
Cloud. Privacy policy and support URLs are served from `docs/` on GitHub
Pages. `PrivacyInfo.xcprivacy` declares no tracking and no collected data.
App Review needs no account; the app works from first launch. The full list
is `RELEASE.md`.

## Deliberately out of scope for v1
No account, server or sync. No Apple Health, reminders, export or sharing. No
symptom, food or medication tracking. No medical advice. No iPad, Watch or
widgets. No core package.
