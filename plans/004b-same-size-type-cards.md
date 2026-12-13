# 004b — Type cards all the same size

The owner reviewed plan 004's screenshots: the type 7 card is wider and
shorter than the other six and stands out, the characters are small, and
two summaries wrap to three lines. Change the type cards in
`Kakokite/Log/LogView.swift` to match the updated mockups
(`design/s1-log.jpg`, `design/s1-log-empty.jpg`, `design/s1-log-dark.jpg`):

- All seven cards are the same width and height. Two columns, 8 pt gaps;
  type 7 sits alone in the last row, in the left column, with the right
  cell empty. Every card takes the height of the tallest card in the grid,
  not just of its own row.
- Inside a card: a first row with the type image (40 pt, `@ScaledMetric`)
  and the title (headline) beside it, centred vertically; under that row
  the summary (footnote, secondary) across the card's full width, leading
  aligned, top aligned. Padding 12 horizontal, 10 vertical.
- At accessibility text sizes the grid stays one column, with all seven
  cards the same width (heights may follow their text).
- Nothing else changes: the accessibility label and hint, the pressed
  state, Today, the confirmation bar and all wording stay as they are.

Replace the screenshots in `plans/004-design-on-log/` that show the type
cards with new ones under the same file names (01, 02, 03a, 03b, 04, 05a
to 05h), so the pull request shows the current screen. Leave
`06-home-screen-icon.jpg`. Write your report to
`plans/004b-same-size-type-cards.response.md`.

## Acceptance criteria
1. With `-FixtureEmpty` on the newest iPhone simulator, the seven type
   cards are the same size, type 7 is in the left column of the last row,
   and no summary takes more than two lines (`S1-empty`).
2. With `-FixtureData` and `-FixtureJustLogged`, the same cards, with Today
   and the confirmation bar unchanged (`S1-content`, `S1-logged`).
3. Criteria 1 and 2 in Dark Mode and at the largest accessibility text
   size, with nothing clipped or overlapping.
4. All 17 tests pass; Debug and Release builds succeed with no new
   warnings.
