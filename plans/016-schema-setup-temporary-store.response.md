# Response to 016-schema-setup-temporary-store

## Status
Done — both acceptance criteria pass on the simulator; the successful path (a device signed in to iCloud) was not run, as in plan 015.

## Changes
- `Kakokite/Sync/CloudSchemaSetup.swift` — `runIfRequested` now creates a new folder `CloudSchemaSetup-<UUID>` under `FileManager.default.temporaryDirectory`, opens `CloudSchemaSetup.store` inside it instead of `AppStore.syncedStoreURL`, and deletes that folder in a `defer` (errors ignored) whether the setup succeeds or throws. Doc comment updated. Log lines unchanged. Still entirely inside `#if DEBUG`.
- `ARCHITECTURE.md` — "iCloud sync" section: added "It uses a throwaway store and never opens the app's stores." to the `-InitCloudKitSchema` sentence.
- `plans/016-schema-setup-temporary-store/` — 2 screenshots.

## Deviations from the plan
None. Two notes on how the checks were run:
- Creating the folder sits inside the existing `do`, so a failure there also logs "failed" and the `defer` still runs.
- Criterion 1 by uninstall and reinstall on the simulator. Its existing Kakokite data container was backed up first to `build/016-simulator-backup/iPhone-18-Pro-27.2-data-container/` and its store files put back afterwards (`default.store` and `default.store-wal` compared byte for byte with the backup). The empty store the fresh install created is in `build/016-simulator-backup/criterion-1-test-data/`. The simulator was shut down when I got to it, so I booted it. The plan 016 Debug build is left installed on it.

## Verification
- Build: succeeded on iPhone 18 Pro (iOS 27.2). Warnings in changed files: none (no warnings at all).
- Release build: succeeded.
- App tests: 149 passed, 0 failed. None added (the plan says none).
- Simulator checks (iPhone 18 Pro, iOS 27.2, not signed in to iCloud):
  1. Fresh install, `-InitCloudKitSchema`: the app shows the sync choice (S7-choice); no `Synced.store` afterwards — pass — [screenshot](016-schema-setup-temporary-store/01-init-schema-fresh-install-sync-choice.png). The log had one line, `CloudKit development schema: failed`, as expected. Application Support after the launch:
     ```
     default.store
     default.store-shm
     default.store-wal
     ```
     The container's `tmp/` folder was empty afterwards (the throwaway folder was deleted), and no other `*.store` file existed anywhere in the container.
  2. `-InitCloudKitSchema -FixtureData`: Log with the fixture entries (S1-content) — pass — [screenshot](016-schema-setup-temporary-store/02-init-schema-with-fixture-data-log.png). No `CloudSchemaSetup` log line: the step was skipped. Application Support and `tmp/` unchanged.
- Accessibility: not needed, the plan touches no screen; no largest-text or Dark Mode screenshots taken.
- Strings: no new user-facing strings.

## Open questions
None.

## Suggestions
- The success path is still unverified: it needs a device or simulator signed in to iCloud and changes the CloudKit development schema. On such a device the check is the log line `CloudKit development schema: succeeded` and an unchanged Application Support folder.
- `NSPersistentCloudKitContainer` may leave its own small support files (for example under `Library/Application Support/CoreDataCloudKit…` or Caches) on a signed-in device; on the signed-out simulator it left none. Worth a look at the folder listing on the first real run.
