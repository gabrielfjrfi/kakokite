# Roadmap

v1 split into milestones of a few plans each, in the order they'll be built.
No estimates or dates: if a milestone grows, cut scope rather than extend it.
The coordinator writes and maintains this file; the owner only reorders or
cuts milestones.

| # | Milestone | Delivers (from `PRODUCT.md`) | Plans | Status |
|---|---|---|---|---|
| M0 | Foundations | Project, tests, fake data, CI, TestFlight | 001 | Done |
| M1 | One-tap logging | Stored entries and the Log screen with seven type buttons, today's entries and Undo (S1) | 002 | Done |
| D1 | Design | Mockups of every screen, a simple style guide (colour, type, spacing) and the seven type icons, approved by the owner before more screens are built. Later plans build against it | 004 | Done |
| A1 | Appearance setting | Settings sheet with Appearance: System, Light or Dark (S6) | 005 | Done |
| M2 | Details and history | The entry sheet with optional details (S3) and History by day (S2) | 006, 007 | Done |
| D2 | Design colours | The warm background and the accent from the mockups on every screen | 008 | Done |
| M3 | Fiber alongside | Reading fiber from Apple Health, the fiber target and Trends (S4) | 009, 010 | Done |
| M4 | Doctor report | PDF and CSV for a date range (S5) | 011 | Done |
| M5 | Release prep | Everything in `RELEASE.md` | 012, 013, 014 | In progress |

## After v1
Ideas parked for later. Nothing here is planned until it moves into the table.
- Reminders.
- Login and sync: sign in with Apple or with email only, no other providers,
  and entries synced between the owner's devices. Replaces the earlier iCloud
  sync idea. Before this is planned the owner decides where the data lives
  (which may cost money), whether signing in is optional, and what the privacy
  promise becomes; it reverses "No account, no server, no iCloud sync" and
  "everything stays on the device" in `PRODUCT.md`, so that file,
  `ARCHITECTURE.md` and the App Store privacy answers change in the same plan.
- Other Apple Health data alongside (water, exercise, sleep).
- Widget or Lock Screen button for one-tap logging; Apple Watch.
