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
- Login and sync: Sign in with Apple only (no email, no other providers), and
  entries synced between the owner's devices through their own iCloud
  (CloudKit private database). No server of ours and no running cost; we
  cannot read the data. Replaces the earlier iCloud sync idea.
  Trade-offs accepted: iPhone and other Apple devices only (no Android or web,
  ever, without a rewrite of sync), sync needs an iCloud account with free
  space, and it adds the iCloud entitlement to the app.
  Before this is planned the owner decides: whether syncing is optional (the
  app should keep working with no account), and whether a Sign in with Apple
  step is shown at all, since CloudKit already uses the iPhone's iCloud
  account. It softens "No account, no server, no iCloud sync" and "everything
  stays on the device" in `PRODUCT.md` to "on your devices and your iCloud",
  so that file and `ARCHITECTURE.md` change in the same plan; the App Store
  privacy answers are rechecked then and most likely stay "no data collected".
- Other Apple Health data alongside (water, exercise, sleep).
- Widget or Lock Screen button for one-tap logging; Apple Watch.
