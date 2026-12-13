# <CorePackage> specification

**Optional.** Keep this file only if the app has real core logic: rules,
calculations, parsing or syncing that must be exactly right and can be tested
without UI. A simple app (forms, lists, a thin layer over an API) deletes this
file and `<CorePackage>/`, and says so in `ARCHITECTURE.md`.

The contract for the app's core logic. If code and this file disagree, the
code is wrong. Fixtures in `Fixtures/` are worked examples of this spec.
Written after `PRODUCT.md` and `SCREENS.md`, so it serves what they need.

## 1. Terms and units
Money (integer minor units, never Double), dates (time zone, inclusive or
exclusive bounds), identifiers.

## 2. Inputs and filtering
What comes in, from where, and what is dropped before processing.

## 3. Rules, in order
Each rule or pass: name, when it applies, what it produces, and an example.
Order matters; say why where it does.

## 4. Output
The exact shape of the result and what each field means.

## 5. Invariants
Things that must always hold (e.g. totals balance). Tests assert them.

## 6. Edge cases and traps
Known ordering problems, duplicates, rounding, time-zone boundaries.

## 7. Parameters
Every tunable number, its default, and why.

## 8. Verifying
How the fixtures map to these rules; how to add a fixture.
