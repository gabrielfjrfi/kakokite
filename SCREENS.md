# Screens and flows

Every screen, every state it can be in, and how the user moves between them.
Plans cite states by ID in their acceptance criteria (e.g. "shows S2-empty").

## Navigation
Three tabs: **Log** (S1), **History** (S2) and **Trends** (S4). The entry
sheet (S3) opens from an entry on Log or History. The report screen (S5)
opens from Trends. Settings (S6) opens from a gear button on Log. The sync
choice (S7) covers the app the first time it opens.

## Screens

### S1 — Log
Purpose: record a movement in one tap.

| State | ID | What the user sees | How to reach it with fake data |
|---|---|---|---|
| Nothing today | S1-empty | Seven type buttons (number, short description, icon) and a line saying nothing is logged today | `-FixtureEmpty` |
| Logged today | S1-content | The seven type buttons, then today's entries, newest first: time, type, and which details are filled in | `-FixtureData` |
| Just logged | S1-logged | As S1-content, with the new entry on top and a short confirmation offering Add details and Undo | `-FixtureJustLogged` (or `-FixtureData`, tap a type) |
| Sync on, not signed in | S1-noaccount | A notice above the type buttons that iCloud sync is on but this iPhone isn't signed in to iCloud, and that signing in brings the entries back | `-FixtureSyncOn -FixtureSyncNoAccount` |

Actions: tapping a type button records that type at the current time, with
no further step. Add details, or tapping an entry, opens S3. Undo removes the
entry just logged.

### S2 — History
Purpose: review and correct past entries.

| State | ID | What the user sees | How to reach it with fake data |
|---|---|---|---|
| Empty | S2-empty | A message that entries appear here once logged | `-FixtureEmpty` |
| Content | S2-content | Entries grouped by day, newest first, from today back to the first entry. Each day's heading (Today, Yesterday, then the date) shows its count. Days with no entry are shown as "No movement" | `-FixtureData` |

Actions: tapping an entry opens S3. Swiping an entry deletes it, after
confirmation. An Add button opens S3 for an entry at an earlier time.

### S3 — Entry sheet
Purpose: add details to an entry, correct it, or add a missed one.

| State | ID | What the user sees | How to reach it with fake data |
|---|---|---|---|
| Edit | S3-edit | Time, type, and the optional details: urgency, pain, blood, colour, size, how long it took, note. Save, Cancel and Delete | `-FixtureData`, tap an entry |
| New | S3-new | The same form titled New entry, with the time set to now and no type chosen; Save is unavailable until a type is chosen; no Delete | `-FixtureData`, History, tap Add |

Actions: every detail is optional and can be left unset. Urgency and pain
are None, Mild, Moderate or Severe. Size (Small, Medium or Large) comes
first, above urgency, and is chosen the same way. Blood is Yes or No. Colour
is one tap on a row of round swatches (tap again to clear). How long it took is set on a slider that stops
at Not set, 1, 2, 3, 5, 10, 15, 20, 30, 45 and 60 minutes. The time can't be in the
future. Delete asks first.

### S4 — Trends
Purpose: movements and fiber side by side.

| State | ID | What the user sees | How to reach it with fake data |
|---|---|---|---|
| Empty | S4-empty | A message that trends appear once there are entries | `-FixtureEmpty` |
| Apple Health not connected | S4-nohealth | Movement trends only, and a card explaining what connecting Apple Health adds, with a Connect button | `-FixtureNoHealth` |
| No fiber data | S4-nofiber | Movement trends only, and a card explaining that no fiber was found, how to check access in Settings, and that a food app must write fiber to Apple Health | `-FixtureNoFiber` |
| Content | S4-content | Per day: number of movements, their types, and grams of fiber against the target. Weekly averages of movements, type and fiber. A range picker (4 weeks, 3 months, 1 year) | `-FixtureData` |

Actions: Connect asks for read access to dietary fiber. The fiber target is
set here (grams per day, 5 to 80, 30 until changed) by tapping it. Create
report opens S5. A range is whole
weeks counted back from today. For the 1 year range the fiber chart shows
weekly averages instead of daily bars.

### S5 — Report
Purpose: create a report of the record and share it.

| State | ID | What the user sees | How to reach it with fake data |
|---|---|---|---|
| Options | S5-options | Date range, whether to include fiber, and two actions: Share PDF and Share CSV | `-FixtureData`, Trends, Create report |
| No entries in range | S5-empty | A message that the chosen range has no entries; the share actions are unavailable and the fiber option is not shown | `-FixtureData`, pick a range before the first entry |

Actions: Share PDF and Share CSV open the system share sheet. The period
is the last 91 days until changed. The PDF shows the period, movements per
week, days without a movement, how often each type occurred, entries with
blood, severe pain or severe urgency, fiber against the target if included,
and a table by week. The CSV is one row per entry, with a second file of
daily fiber if included. Include fiber is offered only when fiber can be
read. Nothing in the report interprets the data. Files are temporary and
removed when the share sheet closes.

### S6 — Settings
Purpose: choose whether entries sync with iCloud, and how the app looks.

| State | ID | What the user sees | How to reach it with fake data |
|---|---|---|---|
| Settings | S6-settings | A sheet titled Settings with iCloud sync (a switch, off, and a line saying entries are kept on this iPhone only), then Appearance: System, Light or Dark, and Done | `-FixtureData -StartOnSettings` (or Log, tap the gear) |
| Sync on | S6-syncon | The switch on, and a line saying entries are kept in the user's iCloud and appear on their other iPhones, and what turning it off does | `-FixtureSyncOn -StartOnSettings` |
| Sync on, not signed in | S6-noaccount | The switch on, and a line saying this iPhone isn't signed in to iCloud and to sign in to see and sync entries | `-FixtureSyncOn -FixtureSyncNoAccount -StartOnSettings` |

Actions: turning sync on copies the entries on this iPhone into iCloud and
merges them with what is already there; nothing is removed. Turning it off
keeps the entries on this iPhone and leaves the copy in iCloud. Turning it
on without an iCloud account explains that the iPhone must be signed in, and
the switch stays off. Choosing an appearance changes the whole app at once
and is remembered. System follows the iPhone's setting and is the default.

### S7 — Sync choice
Purpose: ask once, on first launch, whether to sync with iCloud.

| State | ID | What the user sees | How to reach it with fake data |
|---|---|---|---|
| Choice | S7-choice | A full screen with a title, a short explanation (entries kept in the user's own iCloud, nobody else can read them, changeable in Settings) and two buttons: Sync with iCloud and Use on this iPhone only | `-FixtureSyncChoice` |
| Not signed in | S7-noaccount | After Sync with iCloud on an iPhone without iCloud: a message that the iPhone isn't signed in to iCloud and that sync can be turned on later in Settings | `-FixtureSyncChoice -FixtureSyncNoAccount`, tap Sync with iCloud |

Actions: either button closes the screen for good; it can't be dismissed
without choosing. Someone who already has entries from an earlier version
sees it once too, and keeps their entries whichever they choose.

## Design rules
The look of the app (colour, type, spacing, the seven type icons, the app
icon and mockups of every screen) is in `DESIGN.md` and `design/`.
- Follow Apple's Human Interface Guidelines and system components first.
- SF Symbols for interface icons; the seven type icons are the app's own.
  System fonts with Dynamic Type; semantic colours (works in Light and Dark
  Mode).
- Every state is usable at the largest accessibility text size and with
  VoiceOver. Types are never told apart by colour alone, and charts have a
  text equivalent.
- Wording is plain and matter-of-fact: "movement", "type 4". No jokes in the
  wording, and no medical claims or advice anywhere.
