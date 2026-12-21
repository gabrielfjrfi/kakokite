# Response to 017-separate-icloud-store-per-environment

## Status
Done — all four acceptance criteria pass on the simulator; as in plans 015 and 016, nothing was run on a device signed in to iCloud.

## Changes
- `Kakokite/Model/AppStore.swift` — new `syncedStoreFileName(isDebugBuild:)` (`iCloud-Development.store` / `iCloud.store`); `syncedStoreURL` uses it, passing `true` inside `#if DEBUG` and `false` otherwise, same folder as before. A comment says `Synced.store` is no longer used and is never opened, moved or deleted, and why.
- `Kakokite/Sync/SyncChoice.swift` — `clear()` added to `SyncChoiceStore` and both implementations; new `SyncChoice.resolve(_:syncedStoreExists:)`, which clears a stored `.iCloud` choice when the iCloud store file is missing and changes nothing otherwise.
- `Kakokite/Sync/SyncController.swift` — `AppEnvironment.makeSyncController`, real-data path only: calls `SyncChoice.resolve` with `FileManager.default.fileExists(atPath: AppStore.syncedStoreURL.path)` before creating the controller. The controller itself is unchanged.
- `ARCHITECTURE.md` — "iCloud sync" section: the two file names and why they differ, that `Synced.store` is never touched, and the missing-file case.
- `KakokiteTests/AppStoreTests.swift` (new) — `syncedStoreFileNamesDiffer`.
- `KakokiteTests/SyncChoiceTests.swift` — four tests added; existing tests untouched.
- `plans/017-separate-icloud-store-per-environment/` — 3 screenshots.

## Deviations from the plan
None in the code. Two notes on how the checks were run:
- Criterion 1: `xcrun simctl spawn … defaults write` wrote to the simulator's shared preferences, not the app's own, so the app did not see it (it relaunched to Log). I used the plan's other route: edited the app's preferences file in its data container with `plutil` while the app wasn't running. The empty shared-preferences file the first attempt left behind was removed.
- The simulator's existing Kakokite data container was backed up before the uninstall to `build/017-simulator-backup/iPhone-18-Pro-27.2-data-container/` (taken before the tests ran, since the test host launches the app) and its store files put back afterwards: `default.store`, `default.store-wal` and `default.store-shm` compare byte for byte with the backup. The data the checks created is in `build/017-simulator-backup/criteria-test-data/`. The plan 017 Debug build is left installed on that simulator.

## Verification
- Build: succeeded on iPhone 18 Pro (iOS 27.2 simulator). Warnings in changed files: none (no warnings at all).
- Release build: succeeded.
- App tests: 154 passed, 0 failed. Added: `AppStoreTests.syncedStoreFileNamesDiffer`, `SyncChoiceTests.resolveClearsICloudChoiceWithoutStore`, `resolveKeepsICloudChoiceWithStore`, `resolveKeepsDeviceOnlyAndUnasked`, `clearedChoiceReadsAsNotAsked`.
- Simulator checks (iPhone 18 Pro, iOS 27.2, not signed in to iCloud; no physical iPhone was used):
  1. Fresh install, no arguments, "Use on this iPhone only", one type 4 movement logged, quit; stored choice set to `iCloud`; relaunch shows the sync question again (S7-choice) — pass — [screenshot](017-separate-icloud-store-per-environment/01-icloud-choice-without-store-asks-again.png)
  2. From there, "Use on this iPhone only" shows Log with the movement from step 1 (S1-content); the stored choice is `deviceOnly` afterwards — pass — [screenshot](017-separate-icloud-store-per-environment/02-device-only-shows-the-logged-movement.png)
  3. `Synced.store` (4,096 random bytes, placed in Application Support before the first launch) is unchanged — pass. SHA-256:
     - before the first launch: `f5f8dca4da06cadc8b533ac4484a244a6cface004a29be15e8d5761ffb0070aa`
     - after steps 1 and 2: `f5f8dca4da06cadc8b533ac4484a244a6cface004a29be15e8d5761ffb0070aa`
     - after step 4: the same.

     Application Support afterwards held only `Synced.store`, `default.store`, `default.store-shm` and `default.store-wal`: no `iCloud-Development.store` was created.
  4. `-FixtureSyncOn -StartOnSettings` shows sync on (S6-syncon) — pass — [screenshot](017-separate-icloud-store-per-environment/04-fixture-sync-on-settings.png)
- Accessibility: not needed, no screen's layout changes; no largest-text or Dark Mode screenshots taken.
- Strings: no new user-facing strings.

## Open questions
None.

## Suggestions
- Plan item 4: nothing calls the real-data branch of `AppStore.makeContainer(for:now:)` any more (every caller passes a fixture environment: previews, tests and the fixture path of `makeSyncController`). It was left as it is. It still reads the stored choice without `SyncChoice.resolve`, so if it is ever used again it would open a new, empty iCloud store; removing the branch or routing it through `resolve` would close that.
- On an iPhone that already has sync on from an earlier build, the first launch of this build finds no `iCloud-Development.store` / `iCloud.store`, opens the device store and asks the sync question again. Entries that exist only in the old `Synced.store` (logged while sync was on) are not shown until they come back from iCloud after choosing "Sync with iCloud" in a build of the same environment; entries that never reached iCloud stay in `Synced.store`, which the app no longer reads. Worth checking on the owner's iPhone before relying on it.
- The successful sync path is still unverified on a signed-in device, as in plans 015 and 016.
- For future plans: on the simulator, `xcrun simctl spawn booted defaults write <bundle id>` does not reach the app's own preferences; edit the plist in the app's data container instead.
