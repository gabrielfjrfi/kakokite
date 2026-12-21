# 015 — Optional iCloud sync

## Goal
The first time the app opens, the user chooses between "Sync with iCloud" and
"Use on this iPhone only". With sync on, entries are kept in the user's own
iCloud and appear on their other iPhones signed in to the same Apple Account.
The choice can be changed in Settings. With sync off the app behaves exactly
as it does today.

## Milestone
Y1 "Optional iCloud sync" in `ROADMAP.md`. Builds S7 (new), changes S6 and
adds the notice state S1-noaccount (`SCREENS.md`, already updated on this
branch, as are `PRODUCT.md`, `ARCHITECTURE.md`, `RELEASE.md` and the privacy
pages: read them, don't edit them).

## Why
Owner decisions of 2026-12-20 and 2026-12-21: sync through iCloud only (the
CloudKit private database of the iPhone's own iCloud account), optional,
built before the v1 release. No Sign in with Apple button, no server. An
iPhone that is not signed in to iCloud uses the app without sync.

## Scope
App target and its tests. **This plan changes entitlements and the project
file** (iCloud with CloudKit, push for silent CloudKit notifications, the
remote-notification background mode). It changes the stored model (schema
version 2, with a migration and a test). No third-party dependency, no bundle
ID, team, signing style or version change.

Before writing code, check the current API with `DocumentationSearch`
("Syncing model data across a person's devices", `ModelConfiguration`
`cloudKitDatabase`, `CKContainer accountStatus`). If the documentation
contradicts a signature below, follow the documentation and list it under
Deviations.

### 1. `Kakokite/Model/KakokiteSchema.swift`
CloudKit cannot hold unique constraints or required properties without a
default, so add version 2.
- Keep `KakokiteSchemaV1` and its `Entry` stored properties exactly as they
  are (its computed helpers may be removed from V1 if nothing uses them).
- Add `nonisolated enum KakokiteSchemaV2: VersionedSchema`, version
  `Schema.Version(2, 0, 0)`, with `Entry` holding the same stored properties
  under the same names, but: no `@Attribute(.unique)` on `id`; defaults at
  the declaration: `var id: UUID = UUID()`, `var date: Date = Date.now`,
  `var stoolTypeRaw: Int = 4`; the optionals default to `nil`. Same `init`
  and the same computed helpers as today.
- `KakokiteMigrationPlan.schemas` = `[KakokiteSchemaV1.self,
  KakokiteSchemaV2.self]`; `stages` = one
  `.lightweight(fromVersion: KakokiteSchemaV1.self, toVersion: KakokiteSchemaV2.self)`.
- `typealias Entry = KakokiteSchemaV2.Entry`.
- Nothing in the app may rely on `id` being unique in the store any more.

### 2. `Kakokite/Model/AppStore.swift`
Two on-disk stores, both on schema V2 with the migration plan:
- **Device store**: the file used today (`ModelConfiguration().url`), now
  opened with `cloudKitDatabase: .none` **explicitly**. With the iCloud
  entitlement present the default is `.automatic`, which would start syncing
  this store without the user asking. That must never happen.
- **iCloud store**: a new file `Synced.store` in the same folder, opened with
  `cloudKitDatabase: .private(AppStore.cloudContainerIdentifier)`, where
  `static let cloudContainerIdentifier = "iCloud.com.gabrielfernandez.kakokite"`.
- `nonisolated enum StoreKind: String, Sendable { case device, iCloud }` and
  `static func makeContainer(_ kind: StoreKind) throws -> ModelContainer`.
- `makeContainer(for:now:)`: fixture modes stay in memory (also with
  `cloudKitDatabase: .none`); for real data it takes the stored sync choice
  (section 4) and opens the iCloud store when the choice is `.iCloud`,
  otherwise the device store.
- Keep `makeContainer(at:)` for tests, with `.none`.
- A store that fails to open is still never deleted or replaced.

### 3. `Kakokite/Sync/EntryMerge.swift` (new)
`@MainActor enum EntryMerge` with
`static func merge(from source: ModelContext, into destination: ModelContext) throws -> Int`.
For every entry in `source`: if `destination` has an entry with the same
`id`, overwrite its date, type and all details with the source's values;
otherwise insert a new `Entry` with the same `id` and values. Never deletes
anything from either side and never changes `source`. Saves `destination`
once at the end (rollback and rethrow on failure). Returns how many entries
were inserted.

### 4. `Kakokite/Sync/SyncChoice.swift` and `Kakokite/Sync/CloudAccount.swift` (new)
- `nonisolated enum SyncChoice: String, Sendable { case deviceOnly, iCloud }`,
  stored in UserDefaults under `"syncChoice"`; no stored value means the user
  has not been asked yet. Reading and writing go through a small
  `SyncChoiceStore` protocol (`UserDefaults` implementation and an in-memory
  one for fixtures and tests), so fixtures never read or write real
  preferences.
- `protocol CloudAccount: Sendable { func isAvailable() async -> Bool }`.
  `CloudKitAccount` returns `true` when
  `CKContainer(identifier: AppStore.cloudContainerIdentifier).accountStatus()`
  is `.available` (any error or other status is `false`). `FixedCloudAccount`
  returns a fixed value. Never create a `CKContainer` in tests or with a
  fixture argument.

### 5. `Kakokite/Sync/SyncController.swift` (new)
`@MainActor @Observable final class SyncController`, created once in
`KakokiteApp` and put in the environment. It owns:
- `private(set) var container: ModelContainer` (the one the UI uses),
- `private(set) var choice: SyncChoice?`,
- `private(set) var accountAvailable: Bool`, refreshed by
  `func refreshAccount() async` (called at launch, when the app becomes
  active, and when Settings appears),
- `func chooseDeviceOnly()`: stores `.deviceOnly`; nothing else changes.
- `func turnOnSync() async throws`: if the account is not available, throws
  `SyncError.noAccount` and changes nothing. Otherwise opens the iCloud
  store, merges device store into it with `EntryMerge`, stores `.iCloud`,
  and replaces `container`. The device store file is left as it is.
- `func turnOffSync() throws`: opens the device store, merges the iCloud
  store into it, stores `.deviceOnly`, replaces `container`. Nothing is
  deleted from iCloud.
- If any step fails, the choice and `container` stay as they were and the
  error is thrown.
- It takes its stores through an injectable factory
  (`(StoreKind) throws -> ModelContainer`), a `SyncChoiceStore` and a
  `CloudAccount`, so tests run it with in-memory containers.
With a fixture argument the factory returns in-memory containers (the
`.device` one is the fixture container), so switching works on screen with
fake data and touches no file, preference or iCloud.

### 6. `Kakokite/KakokiteApp.swift`
- Build the `SyncController` at launch instead of the bare container; the
  tab view uses `.modelContainer(sync.container)` and is given
  `.id(ObjectIdentifier(sync.container))` so every screen reloads when the
  store is switched. `StoreErrorView` still shows when the store for the
  stored choice cannot be opened.
- When `sync.choice == nil`, present `SyncChoiceView` as a
  `fullScreenCover` that cannot be dismissed without choosing.

### 7. `Kakokite/Sync/SyncChoiceView.swift` (new, S7)
Follows `DESIGN.md` (background, surface, accent, type). Scrolls at large
text sizes. Content, top to bottom:
- Title: "Keep your log in iCloud?"
- Text: "Kakokite can keep your entries in your own iCloud, so they appear
  on your other iPhones and come back if you replace this one. Nobody else
  can read them, including us. You can change this later in Settings."
- Primary button: "Sync with iCloud"
- Secondary button: "Use on this iPhone only"
- Tapping "Sync with iCloud" when no iCloud account is available shows an
  alert, title "This iPhone isn't signed in to iCloud", message "Sign in to
  iCloud in the Settings app, then turn on iCloud sync in Kakokite's
  settings. Until then your entries stay on this iPhone.", button "OK"; the
  choice is then stored as `.deviceOnly` and the cover closes.
- Any other failure: alert "iCloud sync couldn't be turned on", message
  "Your entries are unchanged. Try again later in Settings.", button "OK";
  stored as `.deviceOnly`, cover closes.
- While turning on, the buttons are disabled and a `ProgressView` shows.

### 8. `Kakokite/Settings/SettingsView.swift` (S6)
Add a section above Appearance, header "iCloud sync":
- `Toggle("Sync with iCloud", isOn:)` bound to the controller (on calls
  `turnOnSync`, off calls `turnOffSync`; the toggle shows the stored choice
  and snaps back on failure, with the same two alerts as S7).
- Footer by state:
  - off: "Your entries are kept on this iPhone only."
  - on, account available: "Your entries are kept in your iCloud and appear
    on your other iPhones signed in to the same Apple Account. Turning this
    off keeps your entries on this iPhone and leaves the copy in iCloud."
  - on, no account: "This iPhone isn't signed in to iCloud. Sign in to
    iCloud in the Settings app to see and sync your entries."
- Update the type's doc comment and the S6 purpose accordingly.

### 9. `Kakokite/Log/LogView.swift` (S1-noaccount)
When the choice is `.iCloud` and the account is not available, show one
notice card above the type buttons (surface colour, `icloud.slash` symbol
plus text, not colour alone): "iCloud sync is on, but this iPhone isn't
signed in to iCloud. Sign in to iCloud in the Settings app to see your
entries." Nothing else on Log changes.

### 10. `Kakokite/AppEnvironment.swift`
New Debug-only arguments, combinable with the existing fixture arguments
(each implies `-FixtureData` when no fixture argument is given). Without
them, fixture launches behave as today: choice already `.deviceOnly`,
account available (fake), no cover.
- `-FixtureSyncChoice`: the choice has not been made, so S7 shows.
- `-FixtureSyncOn`: the choice is `.iCloud`.
- `-FixtureSyncNoAccount`: the fake account is not available.
- `-StartOnSettings`: the app opens on Log with the Settings sheet open.
In Release all of these are ignored, as today.

### 11. `Kakokite/Sync/CloudSchemaSetup.swift` (new, Debug only)
Entirely inside `#if DEBUG`. With the launch argument `-InitCloudKitSchema`
and no fixture argument, before the UI loads, create the CloudKit
development schema for `Entry` using Apple's documented recipe (an
`NSPersistentCloudKitContainer` built from
`NSManagedObjectModel.makeManagedObjectModel(for: [Entry.self])` on the
`Synced.store` URL with the container identifier, then
`initializeCloudKitSchema()`), and log one line saying it succeeded or
failed (no data in the log). This can only run on a device or simulator
signed in to iCloud, so it is built and compiled but not part of the
acceptance criteria; say in the response whether you could run it.

### 12. `Kakokite/Kakokite.entitlements` and the Xcode project
- Entitlements: add `com.apple.developer.icloud-services` = `[CloudKit]`,
  `com.apple.developer.icloud-container-identifiers` =
  `[iCloud.com.gabrielfernandez.kakokite]`, and `aps-environment` =
  `development`. Keep HealthKit.
- App target build settings (both configurations):
  `INFOPLIST_KEY_UIBackgroundModes = remote-notification`.
- Link nothing new by hand; `import CloudKit` is enough.
- Do not touch the team, signing style, bundle ID or versions. If the
  simulator build fails because of signing or the container, stop and
  report it under Open questions; do not work around it by removing the
  entitlement.

### 13. `Kakokite/Localizable.xcstrings`
All the strings above, exactly as written.

## Must not change
- Existing behaviour with sync off: logging, history, trends, report,
  appearance, Apple Health.
- The device store's file location and the entries in it. No code path
  deletes a store file or deletes entries as part of switching.
- `PrivacyInfo.xcprivacy`, `MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`,
  bundle IDs, team, signing style.
- `PRODUCT.md`, `SCREENS.md`, `ROADMAP.md`, `ARCHITECTURE.md`, `RELEASE.md`,
  `CHANGELOG.md`, `docs/`, `store/` (already updated by the coordinator).
- Existing tests, except `SchemaTests.schemaVersionIsOne`, which this plan
  replaces (see Tests). Fixture entries stay as they are.

## Acceptance criteria
1. With `-FixtureSyncChoice`, the app opens on S7 with the title, the text
   and both buttons; it cannot be swiped away.
2. With `-FixtureSyncChoice`, tapping "Use on this iPhone only" closes S7
   and shows Log with the fixture entries (S1-content).
3. With `-FixtureSyncChoice`, tapping "Sync with iCloud" closes S7 and shows
   Log with the same fixture entries; Settings then shows the toggle on with
   the "kept in your iCloud" footer (S6-syncon).
4. With `-FixtureSyncChoice -FixtureSyncNoAccount`, tapping "Sync with
   iCloud" shows the "This iPhone isn't signed in to iCloud" alert; after
   OK, Log shows and Settings shows the toggle off (S6-settings).
5. With `-FixtureData -StartOnSettings`, Settings shows the iCloud sync
   section with the toggle off and the "on this iPhone only" footer, above
   Appearance (S6-settings).
6. With `-FixtureSyncOn -StartOnSettings`, turning the toggle off keeps the
   same entries on Log and History, and the footer changes to the off text.
7. With `-FixtureSyncOn -FixtureSyncNoAccount`, Log shows the notice card
   above the type buttons (S1-noaccount), and Settings shows the toggle on
   with the "isn't signed in" footer (S6-noaccount).
8. With `-FixtureData` (no sync argument), no cover appears and Log, History
   and Trends look as before.
9. Launched with no arguments on a freshly erased simulator, S7 appears;
   after "Use on this iPhone only", logging a type works and the entry is
   still there after relaunching, with no S7.

## Tests
- `SchemaTests`: replace `schemaVersionIsOne` with `schemaVersionIsTwo`
  (version 2.0.0, both schemas listed, one stage).
- `SchemaMigrationTests.v1StoreOpensAsV2`: write a store on disk in a
  temporary folder with `KakokiteSchemaV1` only (three entries, one with
  every detail set, one with none), close it, open it with
  `AppStore.makeContainer(at:)`, and assert the three entries come back with
  the same ids, dates, types and details.
- `SchemaMigrationTests.duplicateIdsAreAllowedInV2`: two entries with the
  same id can be saved (no unique constraint left).
- `EntryMergeTests`: `insertsMissingEntries` (count returned, values equal),
  `overwritesEntryWithSameId`, `neverDeletesFromDestination`,
  `leavesSourceUnchanged`, `mergingTwiceAddsNothing`.
- `SyncControllerTests` (in-memory containers, in-memory choice store,
  `FixedCloudAccount`): `turnOnMergesAndStoresChoice`,
  `turnOnWithoutAccountThrowsAndChangesNothing`,
  `turnOnFailureKeepsChoiceAndContainer` (factory throws),
  `turnOffMergesBackAndStoresChoice`, `chooseDeviceOnlyStoresChoice`.
- `AppEnvironmentTests`: the four new arguments, alone and combined, and
  that Release-style parsing ignores them as the existing tests do for the
  others.
- `SyncChoiceTests`: stored values round-trip; an unknown stored string
  reads as not asked.
