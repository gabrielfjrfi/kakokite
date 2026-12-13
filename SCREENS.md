# Screens and flows

Every screen, every state it can be in, and how the user moves between them.
Plans cite states by ID in their acceptance criteria (e.g. "shows S2-empty").

## Navigation
Three tabs: **Log** (S1), **History** (S2) and **Trends** (S4). The entry
sheet (S3) opens from an entry on Log or History. The report screen (S5)
opens from Trends.

## Screens

### S1 — Log
Purpose: record a movement in one tap.

| State | ID | What the user sees | How to reach it with fake data |
|---|---|---|---|
| Nothing today | S1-empty | Seven type buttons (number, short description, icon) and a line saying nothing is logged today | `-FixtureEmpty` |
| Logged today | S1-content | The seven type buttons, then today's entries, newest first: time, type, and which details are filled in | `-FixtureData` |
| Just logged | S1-logged | As S1-content, with the new entry on top and a short confirmation offering Add details and Undo | `-FixtureJustLogged` (or `-FixtureData`, tap a type) |

Actions: tapping a type button records that type at the current time, with
no further step. Add details, or tapping an entry, opens S3. Undo removes the
entry just logged. Until S3 exists (M2), the confirmation offers only Undo
and entries don't respond to taps.

### S2 — History
Purpose: review and correct past entries.

| State | ID | What the user sees | How to reach it with fake data |
|---|---|---|---|
| Empty | S2-empty | A message that entries appear here once logged | `-FixtureEmpty` |
| Content | S2-content | Entries grouped by day, newest first. Each day's heading shows its count. Days with no entry are shown as "No movement" | `-FixtureData` |

Actions: tapping an entry opens S3. Swiping an entry deletes it, after
confirmation. An Add button opens S3 for an entry at an earlier time.

### S3 — Entry sheet
Purpose: add details to an entry, correct it, or add a missed one.

| State | ID | What the user sees | How to reach it with fake data |
|---|---|---|---|
| Edit | S3-edit | Time, type, and the optional details: urgency, pain, blood, colour, size, how long it took, note. Save, Cancel and Delete | `-FixtureData`, tap an entry |
| New | S3-new | The same form with the time set to now and no type chosen; Save is unavailable until a type is chosen | `-FixtureData`, History, tap Add |

Actions: every detail is optional and can be left unset. Urgency and pain
are None, Mild, Moderate or Severe. Blood is Yes or No. Colour and size are
picked from short lists. Duration is in minutes. The time can't be in the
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
set here (grams per day). Create report opens S5.

### S5 — Report
Purpose: make something to hand to a doctor.

| State | ID | What the user sees | How to reach it with fake data |
|---|---|---|---|
| Options | S5-options | Date range, whether to include fiber, and two actions: Share PDF and Share CSV | `-FixtureData`, Trends, Create report |
| No entries in range | S5-empty | A message that the chosen range has no entries; the share actions are unavailable | `-FixtureData`, pick a range before the first entry |

Actions: Share PDF and Share CSV open the system share sheet. The PDF shows
the period, movements per week, how often each type occurred, entries with
details flagged (blood, severe pain or urgency), and daily fiber if included.

## Design rules
The look of the app (colour, type, spacing, the seven type icons and
mockups of every screen) is set in the design milestone (D1 in
`ROADMAP.md`). Until it is approved, screens use plain system components.
- Follow Apple's Human Interface Guidelines and system components first.
- SF Symbols for icons; system fonts with Dynamic Type; semantic colours
  (works in Light and Dark Mode).
- Every state is usable at the largest accessibility text size and with
  VoiceOver. Types are never told apart by colour alone, and charts have a
  text equivalent.
- Wording is plain and matter-of-fact: "movement", "type 4". No jokes in the
  interface, and no medical claims or advice anywhere.
