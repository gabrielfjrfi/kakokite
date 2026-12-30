# iOS architecture

## What this app is
Kakokite is a private log of bowel movements for one person: log the type in
one tap, add details, see fiber intake from Apple Health alongside, and
create and share a report. iPhone only, iOS 26+. Details live in `PRODUCT.md`;
screens and states in `SCREENS.md`.

## Layers
- No core package and no `SPEC.md`. The logic (daily and weekly summaries,
  report contents, CSV) is small; it lives in the app target as pure types
  with no SwiftUI, SwiftData or HealthKit imports, covered by the app test
  target. If it grows into real rules, a plan adds a package and a spec.
- App target: SwiftUI views and view models (`@Observable`), SwiftData for
  entries, HealthKit behind a protocol.

## Data flow
Launch opens one of two SwiftData stores, the device store or the iCloud
store, by the user's sync choice, or an in-memory store filled with fake
data when a fixture launch argument is set. Tapping a type on Log inserts an
entry at the current time. The entry sheet updates one entry. Trends asks
`FiberSource` for daily fiber totals over the chosen range and combines them
with entries in a pure summary function. The report screen feeds the same
summary to the PDF and CSV writers and hands the file to the share sheet.
The app makes no network requests of its own; with sync on, the system
syncs the iCloud store with CloudKit.

## Persistence and migration
- One model, `Entry`: `id` (UUID), `date`, `stoolType` (1 to 7, required),
  and optional `urgency`, `pain` (none, mild, moderate, severe), `blood`
  (Bool), `colour`, `size`, `durationMinutes`, `note`. Stored with SwiftData
  in Application Support. Enumerated values are stored as stable raw strings.
- Version 2 of the schema exists for CloudKit: no unique constraint on
  `id`, and a default for every required property. Nothing may rely on the
  store enforcing unique ids.
- The schema is versioned (`VersionedSchema` with a `SchemaMigrationPlan`)
  from the first version. Every model change adds a version, a migration and
  a test that loads a store in the previous format.
- Never delete user data on a failed migration; keep the old store and show
  an error.
- UserDefaults is for preferences only (the appearance, the fiber target, the
  Trends range, the sync choice).
- Fiber is never stored: it is read from Apple Health each time.

## iCloud sync
- Optional, chosen on first launch (S7) and in Settings (S6). Two store
  files: the device store, always opened with `cloudKitDatabase: .none`, and
  the iCloud store, mirrored to the private database of the CloudKit
  container `iCloud.com.gabrielfernandez.kakokite`. The private database
  belongs to the user's iCloud account; we cannot read it. No Sign in with
  Apple and no server.
- The iCloud store is `iCloud-Development.store` in a Debug build and
  `iCloud.store` in a TestFlight or App Store build: Debug syncs with
  CloudKit's Development environment and the others with Production, and a
  store file tied to one must not be opened by the other. The earlier name,
  `Synced.store`, is never opened, moved or deleted.
- When the stored choice is iCloud but this build's iCloud store file is
  missing, the choice is cleared at launch: the app opens the device store
  and asks the sync question again (S7) instead of showing an empty log.
- Never open the device store with the default configuration: with the
  iCloud entitlement the default would sync it without the user asking.
- Turning sync on merges the device store into the iCloud store by entry
  id; turning it off merges back. A merge never deletes, and no store file
  is deleted when switching. `SyncController` owns the current container.
- iCloud availability comes from `CloudAccount` (a protocol; fakes back the
  fixture arguments). When the iPhone signs out of iCloud the system removes
  the local copy of the iCloud store until it signs in again; the app says
  so (S1-noaccount, S6-noaccount).
- The CloudKit schema is created in the development environment with the
  Debug-only `-InitCloudKitSchema` argument and must be deployed to
  production in CloudKit Console before a TestFlight or App Store build can
  sync (`RELEASE.md`). It uses a throwaway store and never opens the app's
  stores. Production fields can never be removed, so a model change after
  that only adds.
- Entitlements: iCloud (CloudKit), push (`aps-environment`, for CloudKit's
  silent change notifications; the app shows no notifications) and the
  remote-notification background mode.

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
- The stores have file protection and hold health data: never logged, never
  put in an error message, never sent anywhere except, with sync on, to the
  user's own iCloud.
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

- `-FixtureSyncChoice`: the sync choice has not been made, so S7 shows.
- `-FixtureSyncOn`: sync is on. `-FixtureSyncNoAccount`: the fake iCloud
  account is not available. Without these, fixtures run with sync off and
  never touch iCloud, real preferences or a store file.

`-StartOnHistory`, `-StartOnTrends`, `-StartOnReport` or `-StartOnSettings` (also Debug-only) can be added to any
of them to open the app on that tab or sheet.

Each screen state in `SCREENS.md` names the argument that reaches it.

## Testing and CI
- App: the `KakokiteTests` target covers view models, summaries, report and
  CSV contents, formatting and migrations.
- UI: checked on a simulator per plan, one screenshot per changed screen.
- Tests run only through `scripts/test.sh`, on the iPhone 18 Pro simulator.
  Every suite is marked `@Suite(.simulatorOnly)`, so a run sent to a real
  iPhone fails at once.
- A pull request is green when the whole unit plan and the Release build pass
  on the owner's Mac. TestFlight builds are uploaded from the Mac too
  (`scripts/testflight.sh`). Xcode Cloud is the backup, started only when the
  Mac isn't available. Details: `plans/README.md` and `RELEASE.md` ("Builds
  and TestFlight").

## Release
Bundle ID and team are set by the owner in the Xcode project.
`MARKETING_VERSION` is set by hand per release; build numbers are set at
upload, never committed. Privacy policy and support URLs are served from `docs/` on GitHub
Pages; the privacy policy is required because the app uses Apple Health.
`PrivacyInfo.xcprivacy` declares no tracking and no collected data (entries
synced to the user's own iCloud are not readable by us, so they are not
collected). App Review needs no account; the app works from first launch. The full list is
`RELEASE.md`.

## Deliberately out of scope for v1
No account of ours, no Sign in with Apple and no server; sync is iCloud
only. No reminders. No writing to Apple Health and no
Health data other than fiber. No food logging. No medical advice. No iPad,
Watch or widgets. No core package.
