# Kakokite — product brief

Kakokite is an iPhone app for logging bowel movements: one tap to record
that it happened, a few more to say what it was like.

## Problem
Remembering how often you go, and what it was like, is unreliable. When a
doctor asks "how often, what kind, and are you eating enough fiber?", the
honest answer is a guess. General health apps bury this under many taps or
ask for an account.

## Who it's for
Me first. Later, anyone who wants a private record of their bowel habits to
share with a doctor, including people asked to keep a stool diary.

## Jobs it does
- When I've just been, I want to log it in one tap, so I actually keep doing
  it.
- When I have a moment, I want to add what it was like, or correct or add an
  entry for an earlier time, so the record stays true.
- When I wonder how things have been, I want to see movements and fiber
  intake side by side, so I can spot a pattern.
- When I see a doctor, I want to hand over a clear summary of a period.

## v1 must-haves
1. **One-tap logging** (M1): seven type buttons (Bristol scale 1 to 7); one
   tap records the type at the current time, with Undo.
2. **Details and history** (M2): optional urgency, pain, blood, colour, size,
   how long it took and a note; the time can be corrected; entries by day,
   with edit, delete and adding a missed one.
3. **Fiber alongside** (M3): dietary fiber read from Apple Health, shown per
   day next to movements and types, with weekly averages and a daily target
   the user sets.
4. **Doctor report** (M4): a PDF for a date range, and a CSV, through the
   share sheet.
5. **Appearance** (A1): the app can follow the system or be set to always
   light or always dark.

## Non-goals
No account, no server, no iCloud sync, no reminders. Apple Health is read
only, and only dietary fiber. No food or medication tracking. No medical
advice or interpretation of the data. iPhone only; no iPad, Watch or
widgets.

## How I'll know it works
I log every movement for a month without it feeling like a chore, and I can
hand a doctor a report that answers "how often, what kind, how much fiber?"

## Constraints
- Health data is sensitive: everything stays on the device, nothing is sent
  anywhere, no analytics.
- No data sources, accounts or running costs beyond the Apple Developer
  Program.
- The Bristol scale's seven types are used with our own wording and our own
  icons, never the original chart artwork. Check its licensing terms before
  release.

## App Store positioning (fill in before release)
Name: Kakokite. Category: Health & Fitness. Free. Subtitle and age rating to
decide at release.
