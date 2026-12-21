# 016 — CloudKit schema setup uses a throwaway store

The Debug-only `-InitCloudKitSchema` step (plan 015,
`Kakokite/Sync/CloudSchemaSetup.swift`) opens the real `Synced.store` file to
create the CloudKit development schema. It will be run on the owner's iPhone,
which holds real entries and whose TestFlight builds use the CloudKit
Production environment, so the step must not create or touch any store file
the app uses. Change `CloudSchemaSetup.runIfRequested` so that:

1. The `NSPersistentStoreDescription` URL is a new file
   `CloudSchemaSetup.store` inside a new, uniquely named folder under
   `FileManager.default.temporaryDirectory` (create the folder first). It
   never uses `AppStore.syncedStoreURL` or `AppStore.deviceStoreURL`.
2. After the schema is initialized and the store removed from the
   coordinator (and also when any step throws), the temporary folder is
   deleted (`defer`, errors ignored). Only that folder is ever deleted.
3. The log lines stay as they are, with no data in them. Update the doc
   comment: the step uses a throwaway store and never opens the app's
   stores.
4. Update the sentence in `ARCHITECTURE.md` ("iCloud sync" section) that
   mentions `-InitCloudKitSchema` by adding: "It uses a throwaway store and
   never opens the app's stores."

No other file changes. No model, entitlement, project, string or UI change.
`CloudSchemaSetup` stays entirely inside `#if DEBUG`.

Must not change: `AppStore`, `SyncController`, the schema, tests, fixtures,
PRODUCT/SCREENS/ROADMAP/RELEASE/CHANGELOG.

## Acceptance criteria
1. On a simulator that is not signed in to iCloud, with a fresh install,
   launching with `-InitCloudKitSchema` (no fixture argument) shows the app
   as usual (the sync choice, S7-choice), and the app's Application Support
   folder contains no `Synced.store` afterwards (list the folder in the
   response; the setup is expected to log "failed" there).
2. Launching with `-InitCloudKitSchema -FixtureData` shows Log with the
   fixture entries (S1-content): the step is skipped with a fixture argument.

## Tests
None added (Debug-only tooling that needs iCloud). All existing tests pass.
