# iOS architecture

## What this app is
Kakokite is a private log of bowel movements for one person: log the type in
one tap, add details, see fiber intake from Apple Health alongside, and make
a report for a doctor. iPhone only, iOS 26+. Details live in `PRODUCT.md`;
screens and states in `SCREENS.md`.

## Layers
- No core package and no `SPEC.md`. The logic (daily and weekly summaries,
  report contents, CSV) is small; it lives in the app target as pure types
  with no SwiftUI, SwiftData or HealthKit imports, covered by the app test
  target. If it grows into real rules, a plan adds a package and a spec.
- App target: SwiftUI views and view models (`@Observable`), SwiftData for
  entries, HealthKit behind a protocol.

## Data flow
Launch opens the SwiftData store, or an in-memory store filled with fake
data when a fixture launch argument is set. Tapping a type on Log inserts an
entry at the current time. The entry sheet updates one entry. Trends asks
`FiberSource` for daily fiber totals over the chosen range and combines them
with entries in a pure summary function. The report screen feeds the same
summary to the PDF and CSV writers and hands the file to the share sheet.
The app makes no network requests.

## Persistence and migration
- One model, `Entry`: `id` (UUID), `date`, `stoolType` (1 to 7, required),
  and optional `urgency`, `pain` (none, mild, moderate, severe), `blood`
  (Bool), `colour`, `size`, `durationMinutes`, `note`. Stored with SwiftData
  in Application Support. Enumerated values are stored as stable raw strings.
- The schema is versioned (`VersionedSchema` with a `SchemaMigrationPlan`)
  from the first version. Every model change adds a version, a migration and
  a test that loads a store in the previous format.
- Never delete user data on a failed migration; keep the old store and show
  an error.
- UserDefaults is for preferences only (the appearance, the fiber target, the
  Trends range).
- Fiber is never stored: it is read from Apple Health each time.

## Apple Health
- `FiberSource` protocol: authorization state and daily fiber totals for a
  date range. `HealthKitFiberSource` reads `dietaryFiber` daily sums with a
  statistics collection query; fakes back the fixture arguments.
- Read access to dietary fiber only. The app writes nothing to Apple Health.
- Apple Health does not reveal whether read access was denied, so "denied"
  and "no data" are one state (S4-nofiber) that explains both.
- The plan that adds this also adds the HealthKit capability and the
  `NSHealthShareUsageDescription` purpose string. That is an entitlement
  change, so that plan says so explicitly.

## Security and privacy
- The store has file protection and holds health data: never logged, never
  put in an error message, never sent anywhere.
- Reports are written to a temporary file only when the user shares one, and
  removed afterwards.
- The app has no tokens, keys or backend. If that changes, tokens go in the
  Keychain with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`.
- No third-party analytics or crash SDKs. Crashes, hangs and energy come from
  Xcode Organizer and MetricKit; feedback from TestFlight.

## Accessibility and localization
- Dynamic Type, VoiceOver labels, Dark Mode and Reduce Motion supported on
  every screen (see `CLAUDE.md`). Charts have an accessible text summary.
- All user-facing text in `Localizable.xcstrings`. English only for v1;
  adding a language later is then a translation job, not a code change.

## Debug and fake data
Debug-only (`#if DEBUG`) launch arguments, each using an in-memory store and
a fake `FiberSource`, never Apple Health:
- `-FixtureData`: several months of made-up entries covering all seven types
  and every detail, with made-up daily fiber.
- `-FixtureEmpty`: no entries.
- `-FixtureJustLogged`: as `-FixtureData`, and the Log screen opens as if a
  type 4 movement had just been logged, with the confirmation kept on screen.
- `-FixtureNoHealth`: entries as `-FixtureData`, Apple Health not connected.
- `-FixtureNoFiber`: entries as `-FixtureData`, connected but no fiber data.

`-StartOnHistory`, `-StartOnTrends` or `-StartOnReport` (also Debug-only) can be added to any
of them to open the app on that tab.

Each screen state in `SCREENS.md` names the argument that reaches it.

## Testing and CI
- App: the `KakokiteTests` target covers view models, summaries, report and
  CSV contents, formatting and migrations.
- UI: checked by screenshots on a simulator per plan.
- Xcode Cloud: every pull request builds Debug and Release and runs all
  tests; every merge to `main` archives and uploads to TestFlight. A pull
  request is not merged while Xcode Cloud is failing.

## Release
Bundle ID and team are set by the owner in the Xcode project.
`MARKETING_VERSION` is set by hand per release; build numbers come from Xcode
Cloud. Privacy policy and support URLs are served from `docs/` on GitHub
Pages; the privacy policy is required because the app uses Apple Health.
`PrivacyInfo.xcprivacy` declares no tracking and no collected data. App
Review needs no account; the app works from first launch. The full list is
`RELEASE.md`.

## Deliberately out of scope for v1
No account, server or sync. No reminders. No writing to Apple Health and no
Health data other than fiber. No food logging. No medical advice. No iPad,
Watch or widgets. No core package.
