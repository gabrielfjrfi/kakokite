# 017 — A separate iCloud store file for test builds

## Goal
Entries kept by a build run from Xcode and entries kept by a TestFlight or
App Store build never share an iCloud store file, so moving between the two
on one iPhone can't confuse syncing. An app that finds its iCloud store
missing shows the entries on the iPhone and asks the sync question again,
instead of showing an empty log.

## Milestone
Y1 "Optional iCloud sync". Changes no screen; S7-choice can appear again in
the one case above.

## Why
Debug builds sync with CloudKit's Development environment, TestFlight and App
Store builds with Production. The local file `Synced.store` records what has
been sent and received, but not for which environment, and both builds open
the same file. On the owner's iPhone sync was turned on in a Debug build, so
that file is tied to Development. Developers report missing data and broken
syncing after such a switch (developer.apple.com/forums/thread/728475), so
that file must not be opened by a Production build.

## Scope
App target and tests. No model, schema, entitlement, project, string or
fixture change.

### 1. `Kakokite/Model/AppStore.swift`
- `static func syncedStoreFileName(isDebugBuild: Bool) -> String`:
  `"iCloud-Development.store"` when true, `"iCloud.store"` when false.
- `syncedStoreURL` uses it, passing `true` inside `#if DEBUG` and `false`
  otherwise. Same folder as today.
- The old name `Synced.store` is not used any more. The app never opens,
  moves or deletes a file with that name. Say so, and why, in a comment.

### 2. `Kakokite/Sync/SyncChoice.swift`
- Add a way to clear the stored choice to `SyncChoiceStore` (`clear()`), in
  both implementations. After it, `load()` returns nil.
- Add `static func resolve(_ store: any SyncChoiceStore, syncedStoreExists: Bool) -> Void`
  (or an equivalent small function): when the stored choice is `.iCloud` and
  `syncedStoreExists` is false, it clears the choice. Every other
  combination changes nothing.

### 3. `Kakokite/Sync/SyncController.swift`
In `AppEnvironment.makeSyncController`, on the real-data path only, call that
function before creating the controller, with
`FileManager.default.fileExists(atPath: AppStore.syncedStoreURL.path)`. The
controller then opens the device store and S7 is shown. Nothing else in the
controller changes.

### 4. `Kakokite/Model/AppStore.swift`, `makeContainer(for:now:)`
Its real-data branch reads the stored choice too. If nothing calls that
branch any more, leave it as it is and list it under Suggestions.

### 5. `ARCHITECTURE.md`, "iCloud sync" section
Replace the mention of `Synced.store` with the two names and one sentence on
why they differ, and add one sentence on the missing-file case.

## Must not change
- `default.store`, its location and its contents. No store file is ever
  deleted, moved or renamed by the app.
- `EntryMerge`, `SyncController`'s methods, `CloudSchemaSetup`, the schema,
  entitlements, the project file, fixtures, existing tests, `PRODUCT.md`,
  `SCREENS.md`, `ROADMAP.md`, `RELEASE.md`, `CHANGELOG.md`.

## Acceptance criteria
On a simulator with no iCloud account, with existing data backed up first:
1. Fresh install, no arguments: choose "Use on this iPhone only", log one
   movement, quit. Set the stored choice to iCloud with
   `xcrun simctl spawn booted defaults write` for the app (or by editing its
   preferences file while it isn't running) and relaunch: S7 is shown again
   (S7-choice).
2. From there, "Use on this iPhone only" shows Log with the movement logged
   in step 1 (S1-content).
3. A file named `Synced.store` placed in the app's Application Support folder
   before a launch is byte for byte the same after steps 1 and 2 (compare
   checksums; put both in the response).
4. `-FixtureSyncOn -StartOnSettings` still shows sync on (S6-syncon).

## Tests
- `AppStoreTests.syncedStoreFileNamesDiffer`: the two names are as above,
  differ, and neither is `Synced.store`.
- `SyncChoiceTests`: `resolveClearsICloudChoiceWithoutStore`,
  `resolveKeepsICloudChoiceWithStore`,
  `resolveKeepsDeviceOnlyAndUnasked`, `clearedChoiceReadsAsNotAsked`
  (UserDefaults implementation on its own suite, as the existing tests do).
