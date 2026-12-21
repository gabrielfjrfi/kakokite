# Response to 015-icloud-sync

## Status
Done — all nine acceptance criteria pass on the simulator; real iCloud sync between two devices is not verified (needs a signed-in device and the CloudKit schema step, see Open questions).

## Changes
- `Kakokite/Model/KakokiteSchema.swift` — added schema V2 (no unique id, defaults on every required property), lightweight V1→V2 migration; `Entry` now points at V2.
- `Kakokite/Model/AppStore.swift` — two stores (device `default.store`, `Synced.store` beside it); every configuration passes `cloudKitDatabase` explicitly (`.none`, or `.private` for the synced store only).
- `Kakokite/Sync/SyncChoice.swift` — new: the stored choice (not asked / this iPhone only / iCloud) and its UserDefaults and in-memory stores.
- `Kakokite/Sync/CloudAccount.swift` — new: iCloud account check (`CKContainer.accountStatus`) and a fixed fake for fixtures and tests.
- `Kakokite/Sync/EntryMerge.swift` — new: copies entries from one store into another by id; never deletes.
- `Kakokite/Sync/SyncController.swift` — new: owns the open container, the choice and the account state; turns sync on and off by merging then switching store.
- `Kakokite/Sync/SyncChoiceView.swift` — new: S7 first-launch choice, plus the alert shared with Settings.
- `Kakokite/Sync/CloudSchemaSetup.swift` — new, Debug only: `-InitCloudKitSchema` uploads the record types to the CloudKit development environment. Compiled, not run.
- `Kakokite/KakokiteApp.swift` — builds the controller, shows S7 when no choice is stored, hosts the Settings sheet, refreshes the account state on launch and on return to the foreground.
- `Kakokite/Log/LogView.swift` — S1 notice when sync is on but the iPhone has no iCloud account; the gear button now opens the sheet hosted by the app root.
- `Kakokite/Settings/SettingsView.swift` — "iCloud sync" section above Appearance with the toggle and the three footers.
- `Kakokite/AppEnvironment.swift` — `-FixtureSyncChoice`, `-FixtureSyncOn`, `-FixtureSyncNoAccount`, `-StartOnSettings` (Debug only).
- `Kakokite/Localizable.xcstrings` — 13 new strings with comments (39 lines added, none changed).
- `Kakokite/Kakokite.entitlements` — iCloud (CloudKit, container `iCloud.com.gabrielfernandez.kakokite`) and `aps-environment`; HealthKit kept.
- `Kakokite/Info.plist` — new: `UIBackgroundModes` = `remote-notification` only.
- `Kakokite.xcodeproj/project.xcproj` — `INFOPLIST_FILE` set to that file and the file excluded from the folder's target membership. No signing, team, bundle id or version change.
- `KakokiteTests/SchemaTests.swift` — schema version test now expects 2, as the plan says.
- `KakokiteTests/AppEnvironmentTests.swift` — 8 tests added for the new arguments; existing tests untouched.
- `KakokiteTests/SchemaMigrationTests.swift`, `EntryMergeTests.swift`, `SyncControllerTests.swift`, `SyncChoiceTests.swift` — new (14 tests).
- `plans/015-icloud-sync/` — 35 screenshots.

## Deviations from the plan
1. **Background mode through an Info.plist file.** The plan's build setting `INFOPLIST_KEY_UIBackgroundModes` does not exist (Xcode refused it). I added `Kakokite/Info.plist` with that one key and pointed `INFOPLIST_FILE` at it. The generated keys still merge; checked in the built Debug and Release Info.plist.
2. **Settings sheet moved from Log to the app root.** Switching store rebuilds the tab view, which would close a sheet owned by Log and break criterion 6 ("the footer changes" while Settings stays open). Log opens it through an environment binding.
3. **S7 appears without animation at launch**, so Log is not visible for a moment behind it.
4. **A store stays open once opened.** The controller keeps each opened container so the same file is never opened twice. After turning sync off, the iCloud store stays open (and can keep mirroring) until the app quits; the app no longer reads from it.
5. **Fixture `-FixtureSyncOn -FixtureSyncNoAccount` shows an empty Log**, mirroring the system removing the local iCloud copy when signed out. The plan did not say what the Log holds in this state.
6. **Argument precedence:** `-FixtureSyncChoice` wins over `-FixtureSyncOn`; each of the four new arguments implies fixture data when no other fixture argument is given (my literal reading of the plan; `-FixtureEmpty` still wins).
7. **Tests for "Release parsing":** there were no such tests to mirror, so I added default-value tests instead.
8. **Merge with duplicate ids:** V2 allows duplicate ids, so the merge overwrites every destination entry sharing an id.
9. **Account state starts as "available"** until the first check returns, to avoid the notice flashing at launch.
10. **Criterion 9 by uninstall and reinstall**, not by erasing the whole simulator. The simulator already had Kakokite data (a V1 store with one entry); I backed it up first to `build/015-simulator-backup/iPhone-18-Pro-27.2-data-container/` and put those store files back afterwards. My test data from criterion 9 is in `build/015-simulator-backup/criterion-9-test-data/`. Nothing was deleted except by the uninstall, which the backup covers. The iPhone 17 simulator was not touched.
11. **`-InitCloudKitSchema` was not run.** It changes the CloudKit development schema (an online service) and needs a signed-in device.

## Verification
- Build: succeeded on iPhone 18 Pro (iOS 27.2). Warnings in changed files: none.
- Release build: succeeded.
- App tests: 149 passed, 0 failed (re-run after the last edit). Added: `SchemaMigrationTests` (v1StoreOpensAsV2, duplicateIdsAreAllowedInV2), `EntryMergeTests` (insertsMissingEntries, overwritesEntryWithSameId, neverDeletesFromDestination, leavesSourceUnchanged, mergingTwiceAddsNothing), `SyncControllerTests` (5), `SyncChoiceTests` (2), `AppEnvironmentTests` (8 new), `SchemaTests.schemaVersionIsTwo`.
- Upgrade check: the simulator's existing V1 store opened after the change, migrated in place and kept its entry; no `Synced.store` was created.
- Simulator checks (iPhone 18 Pro, iOS 27.2):
  1. `-FixtureSyncChoice` shows S7 with title, text and both buttons; swiping down does not dismiss — pass — [screen](015-icloud-sync/01-sync-choice.png), [after swipe](015-icloud-sync/01b-sync-choice-after-swipe-down.png)
  2. "Use on this iPhone only" → Log with the fixture entries — pass — [screenshot](015-icloud-sync/02-device-only-log-with-entries.png)
  3. "Sync with iCloud" → Log with the same entries; Settings toggle on — pass — [Log](015-icloud-sync/03a-sync-on-log-same-entries.png), [Settings](015-icloud-sync/03b-sync-on-settings-toggle-on.png)
  4. With `-FixtureSyncNoAccount`: alert, then Log, toggle off — pass — [alert](015-icloud-sync/04a-no-account-alert.png), [Log](015-icloud-sync/04b-no-account-after-ok-log.png), [Settings](015-icloud-sync/04c-no-account-settings-toggle-off.png), [alert from Settings](015-icloud-sync/04d-no-account-settings-alert.png)
  5. `-FixtureData -StartOnSettings`: iCloud sync section above Appearance, toggle off — pass — [screenshot](015-icloud-sync/05-settings-sync-off-above-appearance.png)
  6. `-FixtureSyncOn -StartOnSettings`, toggle off: footer changes, Log and History keep the same entries — pass — [before](015-icloud-sync/06a-sync-on-settings.png), [after](015-icloud-sync/06b-toggle-off-footer-changed.png), [Log](015-icloud-sync/06c-toggle-off-log-same-entries.png), [History](015-icloud-sync/06d-toggle-off-history-same-entries.png), [History before](015-icloud-sync/06e-sync-on-history-before-for-comparison.png)
  7. `-FixtureSyncOn -FixtureSyncNoAccount`: notice on Log; Settings toggle on with the "isn't signed in" footer — pass — [Log](015-icloud-sync/07a-no-account-notice-on-log.png), [Settings](015-icloud-sync/07b-no-account-settings.png)
  8. `-FixtureData`: no S7; Log, History and Trends as before — pass — [Log](015-icloud-sync/08a-fixture-data-log.png), [History](015-icloud-sync/08b-fixture-data-history.png), [Trends](015-icloud-sync/08c-fixture-data-trends.png)
  9. No arguments on a fresh install: S7, "Use on this iPhone only", log Type 3, relaunch: entry still there, no S7; only `default.store` exists — pass — [S7](015-icloud-sync/09a-fresh-install-sync-choice.png), [logged](015-icloud-sync/09b-fresh-install-logged-type-3.png), [after relaunch](015-icloud-sync/09c-after-relaunch-entry-still-there-no-choice.png)
- Accessibility: largest text — [S7 top](015-icloud-sync/a11y-s7-largest-text-top.png), [S7 bottom](015-icloud-sync/a11y-s7-largest-text-bottom.png), [S6 on](015-icloud-sync/a11y-s6-largest-text-sync-on.png), [S6 off](015-icloud-sync/a11y-s6-largest-text-sync-off.png), [S6 no account](015-icloud-sync/a11y-s6-largest-text-no-account.png), [S1 notice](015-icloud-sync/a11y-s1-largest-text-no-account-notice.png). Dark Mode — [S7](015-icloud-sync/a11y-s7-dark.png), [S7 alert](015-icloud-sync/a11y-s7-dark-no-account-alert.png), [S6 on](015-icloud-sync/a11y-s6-dark-sync-on.png), [S6 off](015-icloud-sync/a11y-s6-dark-sync-off.png), [S6 no account](015-icloud-sync/a11y-s6-dark-no-account.png), [S1 notice](015-icloud-sync/a11y-s1-dark-no-account-notice.png). Missing labels or layout problems: none. The notice stacks its symbol above the text at accessibility sizes.
- Strings: all new user-facing strings in the String Catalog: yes.

## Open questions
1. **CloudKit schema.** Before sync can work on a real device, someone must run the Debug build once with `-InitCloudKitSchema` on a device signed in to iCloud, then deploy the schema to production in CloudKit Console before a TestFlight or App Store build. I did neither. Recommendation: the owner does both, once this is merged.
2. **Real sync is unverified.** The simulator has no iCloud account, so two-device sync, and what happens on a device that signs out, were only checked with fixtures. Recommendation: test on two iPhones after the schema step, before release.

## Suggestions
- `aps-environment` is `development` in the entitlements file; distribution signing should switch it to production. Worth confirming on the first Xcode Cloud archive.
- The account state refreshes at launch and on return to the foreground only; there is no `CKAccountChanged` observer (not in the plan).
- The test host app starts the real stack, so tests call `CKContainer.accountStatus` on the simulator. It works, but a test-only launch argument would keep tests off CloudKit entirely.
- `CHANGELOG.md` was not touched; it needs a line for this plan.
