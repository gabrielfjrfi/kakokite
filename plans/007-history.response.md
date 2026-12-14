# Response to 007-history

## Status
Done — every part of the plan is implemented and all nine criteria pass on the simulator; three small deviations are listed below for review.

## Changes
- `Kakokite/KakokiteApp.swift` — `TabView` with Log (`plus.circle`) and History (`list.bullet`), each in its own `NavigationStack`; opens on History with `-StartOnHistory`.
- `Kakokite/AppEnvironment.swift` — `startsOnHistory`, read from `-StartOnHistory` in Debug only, independent of the fixture arguments.
- `Kakokite/History/HistoryDays.swift` (new) — pure `HistoryDay` and `HistoryDays.days(of:now:calendar:)` / `heading(for:now:calendar:locale:)`.
- `Kakokite/History/HistoryView.swift` (new) — S2: day sections with heading and count, empty days as header only, `EntryRow` rows, swipe to delete with a question first, Add button, empty state, reload on appear / app active / sheet change.
- `Kakokite/Log/EntryRow.swift` (new) — the entry row moved out of `LogView` unchanged (image, title, details line, time, chevron, stacked layout, accessibility label and hint).
- `Kakokite/Log/EntrySheet.swift` — `Mode { case edit(Target), new }` and `init(mode:onChange:)`; `init(target:onChange:)` kept. New form: title "New entry", time now, no type selected, "Choose a type", Save disabled until a type is chosen, no Delete entry, saves through `LogService.add`. The Delete section moved into a `deleteSection` property.
- `Kakokite/Log/LogService.swift` — `allEntries()` and `add(_:now:)`.
- `Kakokite/Log/LogView.swift` — uses `EntryRow`; reloads today on every appear (the `-FixtureJustLogged` log still happens once); drops the confirmation if its entry is no longer in today's list.
- `Kakokite/Localizable.xcstrings` — nine new strings with comments ("History", "Add entry", "New entry", "Choose a type", "Choose", "No movement", "Yesterday", "No entries yet", "Entries appear here once you log a movement."); comments widened on the reused ones ("Today", "Log", "%lld movements", "%@, %@", "Cancel", "Delete", "Save", "Opens entry details", the save-error alert).
- `KakokiteTests/HistoryDaysTests.swift` (new) — 10 tests (11 results; one is run for two clock changes).
- `KakokiteTests/LogServiceTests.swift` — 3 tests for `add` and `allEntries`.
- `KakokiteTests/AppEnvironmentTests.swift` — 3 tests for `-StartOnHistory`.

## Deviations from the plan
1. **The delete question on History is an alert, not a confirmation dialog.** Same wording ("Delete this entry?", Delete / Cancel). On a list, iOS 27 shows the confirmation dialog as a popover pointing at the top of the list, far from the swiped row and with no visible Cancel; attached to the row itself it didn't appear at all after a swipe. The entry sheet's own dialog is unchanged.
2. **At accessibility text sizes the Type menu's value reads "Choose", with "Choose a type" on the line under it** (and as the menu's first, ticked option). The menu's value is a single line that the system truncates ("Choo…type") and that ignores line-limit and scale settings. This adds one string, "Choose".
3. **`HistoryDays.days` starts at the later of today and the newest entry's day**, not strictly at today. Only matters if an entry is dated after today (clock or time zone changed); it would otherwise vanish from History.

Also beyond the letter of the plan, both small: `LogView` hides the confirmation bar on appear when its entry was deleted on History (its Undo would act on a deleted entry); and the day header uses `Color(.label)` / `Color(.secondaryLabel)` because `.primary` inside a list header is the header's grey.

## Verification
- Build: succeeded on iPhone 18 Pro (iOS 27.2), with Xcode's `BuildProject` and a clean `xcodebuild`. Warnings in changed files: none.
- Release build: succeeded.
- App tests: 49 passed, 0 failed (32 existing, unchanged, plus 17 new results). Added: `HistoryDaysTests` — `noEntriesGivesNoDays`, `daysBetweenEntriesAreIncludedEmpty`, `daysWithoutAnEntryTodayStillStartToday`, `entriesWithinADayAreNewestFirst`, `entriesEitherSideOfMidnightLandOnDifferentDays`, `everyDayAppearsOnceAcrossAClockChange` (Madrid, October and March 2026), `everyDayAppearsOnceWhenADayHasNoMidnight` (Havana), `headingNamesTodayAndYesterday`, `headingIsDatedWithoutTheYearInTheSameYear`, `headingHasTheYearInAnotherYear`; `LogServiceTests` — `addSavesEveryFieldOfTheDraft`, `addRefusesAFutureDateAndAddsNothing`, `allEntriesAreNewestFirst`; `AppEnvironmentTests` — `startOnHistoryArgument`, `startsOnLogWithoutTheArgument`, `startOnHistoryWorksWithEveryFixture`.
- Simulator checks (iPhone 18 Pro, iOS 27.2):
  1. Tab bar with Log and History, Log selected at launch, Log as before — pass — [screenshot](007-history/01-tab-bar-log-selected.png)
  2. History by day, newest first, "2 movements", "1 movement", "No movement" — pass — [top](007-history/02a-history-top.png), [three weeks down](007-history/02b-history-scrolled-three-weeks.png)
  3. Empty message and Add button with `-FixtureEmpty` — pass — [screenshot](007-history/03-history-empty.png)
  4. Tapping an entry opens Entry details; changing the type and saving updates the row — pass — [sheet](007-history/04a-entry-details-opened-from-history.png), [type changed](007-history/04b-type-changed-to-6.png), [row updated](007-history/04c-history-row-updated.png)
  5. Swipe shows Delete, Delete asks first, confirming removes the row and the day becomes "No movement" — pass — [swipe](007-history/05a-swipe-shows-delete.png), [question](007-history/05b-delete-asks-first.png), [afterwards](007-history/05c-history-after-delete-no-movement.png)
  6. Add opens New entry with no type and Save unavailable; type 3 set to yesterday lands under Yesterday with "1 movement" — pass — [new sheet](007-history/06a-new-entry-no-type-save-unavailable.png), [filled](007-history/06b-new-entry-type-3-yesterday.png), [History afterwards](007-history/06e-history-entry-under-yesterday.png); also [no Delete entry button](007-history/06c-new-entry-bottom-no-delete-button.png) and [Cancel asks to discard](007-history/06d-new-entry-cancel-asks-discard.png)
  7. Entry added in History for 11:18 today appears on Log; a type 1 logged on Log appears in History; deleting it in History removes it from Log again — pass — [sheet](007-history/07a-new-entry-earlier-today-type-7.png), [History](007-history/07b-history-three-movements-today.png), [Log](007-history/07c-log-shows-entry-added-in-history.png), [logged on Log](007-history/07d-log-type-1-logged.png), [in History](007-history/07e-history-shows-entry-logged-on-log.png), [Log after delete](007-history/07f-log-after-delete-in-history.png)
  8. With `-FixtureJustLogged` the bar sits above the tab bar; the History tab and, back on Log, Undo both work — pass — [bar](007-history/08a-confirmation-bar-above-tab-bar.png), [tab used](007-history/08b-tab-bar-usable-with-bar-shown.png), [Undo used](007-history/08c-undo-usable-after-switching-tabs.png)
  9. Dark Mode and largest text size, nothing clipped or overlapping — pass — dark: [History](007-history/09a-history-dark.png), [empty](007-history/09b-history-empty-dark.png), [Log and tab bar](007-history/09c-log-tab-bar-dark.png), [New entry](007-history/09d-new-entry-dark.png); largest text: [History](007-history/09e-history-largest-text.png), [scrolled](007-history/09k-history-largest-text-scrolled.png), [empty](007-history/09f-history-empty-largest-text.png), [Log, bar and tab bar](007-history/09g-log-tab-bar-largest-text.png), [New entry](007-history/09h-new-entry-largest-text.png), [Type menu](007-history/09i-new-entry-largest-text-type-menu.png), [type chosen](007-history/09j-new-entry-largest-text-type-chosen.png)
- Accessibility: largest text size and Dark Mode screenshots per screen, above. Labels read from the accessibility hierarchy of the running app: the plus button is "Add entry", a header is one element ("Today, 2 movements"), rows read "Type 2, 10:23, Mild urgency, 5 min". Problems: none found. Not confirmed: that VoiceOver offers Delete in a row's actions. The hierarchy dump doesn't list custom actions and I had no way to run VoiceOver; it rests on `swipeActions` providing it. The entry sheet's Delete entry button is a second route either way.
- Strings: all new user-facing strings in the String Catalog: yes.

Simulator appearance and text size were reset to light and large afterwards.

## Open questions
None blocking. One for the coordinator: is deviation 1 (an alert for the delete question on History) acceptable, or should it match the sheet's dialog despite the misplaced popover?

## Suggestions
- The system tab bar draws `plus.circle` filled and doesn't grow with Dynamic Type (it offers the large-content viewer on a long press instead). Left as it comes, as the plan says.
- The line under the type buttons in the entry sheet uses `.foregroundStyle(.primary)` inside a section footer, where it renders grey (same cause as the header colours here). It was like this before this plan; `Color(.label)` would make it the primary colour DESIGN.md implies.
- The row a VoiceOver user lands on could be checked once on a real iPhone for the Delete action, since the simulator tools can't show it.
