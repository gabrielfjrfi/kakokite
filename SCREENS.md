# Screens and flows

Optional: an app with one or two screens skips it and lists states in its
plans instead. The coordinator writes it from `PRODUCT.md` for the owner to
approve.

Every screen, every state it can be in, and how the user moves between them.
Written after `PRODUCT.md`, before the plans that build the screens. Plans
cite states by ID in their acceptance criteria (e.g. "shows S2-error").

## Navigation
How the screens connect, from launch: tabs, stacks, sheets.

## Screens

### S1 — <Screen name>
Purpose: one line.

| State | ID | What the user sees | How to reach it with fake data |
|---|---|---|---|
| Empty | S1-empty | | `-FixtureEmpty` |
| Loading | S1-loading | | `-FixtureSlowLoad` |
| Error | S1-error | Message and retry | `-FixtureRefreshFails` |
| Content | S1-content | | `-FixtureData` |

Actions: what each control does and where it leads.

## Design rules
- Follow Apple's Human Interface Guidelines and system components first.
- SF Symbols for icons; system fonts with Dynamic Type; semantic colours
  (works in Light and Dark Mode).
- Every state is usable at the largest accessibility text size and with
  VoiceOver.
