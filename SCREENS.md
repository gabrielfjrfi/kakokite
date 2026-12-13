# Screens and flows

Every screen, every state it can be in, and how the user moves between them.
Plans cite states by ID in their acceptance criteria (e.g. "shows S2-empty").

## Navigation
Two tabs: **Log** (S1) and **Summary** (S3). The entry sheet (S2) opens over
either tab from Log.

## Screens

### S1 — Log
Purpose: log a movement and see the history.

| State | ID | What the user sees | How to reach it with fake data |
|---|---|---|---|
| Empty | S1-empty | A short message that nothing is logged yet, and the Log button | `-FixtureEmpty` |
| Content | S1-content | Entries grouped by day, newest first: time, type, start of the note. Each day's heading shows its count | `-FixtureData` |

Actions: the Log button opens S2 for a new entry. Tapping an entry opens S2
to edit it. Swiping an entry deletes it, after confirmation.

### S2 — Entry sheet
Purpose: create or edit one entry.

| State | ID | What the user sees | How to reach it with fake data |
|---|---|---|---|
| New | S2-new | Time set to now, no type selected, empty note, Save and Cancel | `-FixtureData`, tap Log |
| Edit | S2-edit | The entry's time, type and note, plus Delete | `-FixtureData`, tap an entry |

Actions: the type picker shows the seven types, each with a number, a short
description and an icon. The type is optional, so Save always works. The time
can't be in the future. Save and Cancel close the sheet; Delete asks first.

### S3 — Summary
Purpose: how often, and what kind, lately.

| State | ID | What the user sees | How to reach it with fake data |
|---|---|---|---|
| Empty | S3-empty | A message that the summary appears once there are entries | `-FixtureEmpty` |
| Content | S3-content | Movements per day for the last 7 days, per week for the last 8 weeks, average per day, and the most common type | `-FixtureData` |

## Design rules
- Follow Apple's Human Interface Guidelines and system components first.
- SF Symbols for icons; system fonts with Dynamic Type; semantic colours
  (works in Light and Dark Mode).
- Every state is usable at the largest accessibility text size and with
  VoiceOver. Types are never told apart by colour alone, and charts have a
  text equivalent.
- Wording is plain and matter-of-fact: "movement", "type 4". No jokes in the
  interface.
