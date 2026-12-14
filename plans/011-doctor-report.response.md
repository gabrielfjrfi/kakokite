# Response to 011-doctor-report

## Status
Done — all ten acceptance criteria pass on the simulator and 118 tests pass; one small question on Print in the share sheet (below), and Numbers is not installed on this Mac, so the "opens in Numbers" screenshot could not be taken.

## Changes
- `Kakokite/Report/ReportSummary.swift` (new) — pure `ReportEntry` and `ReportSummary`: days, movements, per week, days without a movement and the longest run, the seven type counts and shares, 7-day blocks from the first day, flagged entries and their three counts, fiber figures. Counts in calendar days.
- `Kakokite/Report/ReportCSV.swift` (new) — pure entries and fiber CSV text: fixed headers, `yyyy-MM-dd` / `HH:mm` in the calendar's time zone whatever the locale, RFC 4180 quoting, CRLF, the formula guard on notes.
- `Kakokite/Report/ReportDocument.swift` (new) — pure: turns a summary into the title, period line, created line, sections (lines or tables), footer note and page label, through the String Catalog and format styles.
- `Kakokite/Report/ReportPDF.swift` (new) — lays the document out on pages first, then draws it with `UIGraphicsPDFRenderer`: A4 or US Letter, 2 cm margins, title 20 / headings 13 bold / body 10, grey rules, right-aligned number columns, whole rows only, column titles repeated on a new page, footer with "Page n of m", title metadata.
- `Kakokite/Report/ReportView.swift` (new) — the Report screen (S5), the temporary-file helper `ReportFiles`, the share-button style and the share sheet wrapper.
- `Kakokite/Trends/TrendsView.swift` — the Create report toolbar button (`doc.text`, accent, accessibility label), hidden in `S4-empty`; pushes `ReportView`; `-StartOnReport` pushes it once.
- `Kakokite/AppEnvironment.swift` — `startsOnReport` (Debug only).
- `Kakokite/KakokiteApp.swift` — `-StartOnReport` opens on the Trends tab.
- `Kakokite/Localizable.xcstrings` — 44 new strings, each with a comment; "%lld days" has a singular; the comments of 9 existing strings now also name their use in the report. Xcode re-sorted four existing keys when it rewrote the file (order only).
- `KakokiteTests/ReportSummaryTests.swift` (13), `ReportCSVTests.swift` (8), `ReportDocumentTests.swift` (12), `ReportPDFTests.swift` (5) — new.
- `KakokiteTests/AppEnvironmentTests.swift` — one test added at the end (`startOnReportArgument`); no existing test changed.
- `plans/011-doctor-report/` — screenshots, the two fixture PDFs and the two fixture CSVs (fake data).

## Deviations from the plan
None in behaviour. Readings of the plan worth knowing:
- **The default period is 92 days** (From is 91 days before To, both ends included), as criterion 1 and the mockup's "92 days" say. On the simulator today is 14 December, so the files are named `… 2026-09-14 to 2026-12-14`, not the 13th as in the plan's examples.
- **The fixture has 92 movements in that period**, not the mockup's 118. The fixture was not touched.
- The card says "92 days · 92 movements" (the plan's wording); the mockup says "entries".
- Fiber in the PDF is in whole grams, as on Trends ("23 g"); the fiber CSV has one decimal, as the plan says.
- The header (title, period, created) is on the first page only; the footer is on every page.
- The Types and Entries to note tables write the type as "Type 1"; the Noted cell joins with a comma ("Blood, Severe pain").
- A short last week reads "14 December 2026 (1 day)".
- The three flagged counts (blood, severe pain, severe urgency) are in `ReportSummary` and tested, but the plan's PDF sections print only the table, so they are not printed.
- Changing To to before From moves From back to To.
- `ReportDocument` also has a plain memberwise initialiser, used by the PDF test for an empty table.
- The share sheet is a `UIActivityViewController` in a SwiftUI sheet. Files are removed when that sheet closes (its `onDismiss`), and also from the controller's completion handler when something was shared or the sheet was dismissed. Backing out of one activity keeps the files, because the share sheet is still open.

## Verification
- Build: succeeded on iPhone 18 Pro (iOS 27.2), with Xcode's `BuildProject` and with `xcodebuild`. Warnings in changed files: none.
- Release build: succeeded.
- App tests: 118 passed, 0 failed (79 existing, unchanged, and 39 new: `ReportSummaryTests` 13, `ReportCSVTests` 8, `ReportDocumentTests` 12, `ReportPDFTests` 5, `AppEnvironmentTests.startOnReportArgument`). On the first run one new test failed because of a mistake in its own helper (CR LF is one Swift character); I fixed the helper, not the code under test.
- Simulator checks (iPhone 18 Pro, iOS 27.2):
  1. `-FixtureData -StartOnTrends`: Trends has Create report; it opens Report with From 14 Sep 2026, To 14 Dec 2026, Include fiber on, the card and both buttons — pass — [Trends](011-doctor-report/01a-trends-create-report.png), [Report](011-doctor-report/01b-report-options.png). Not shown in `S4-empty`: [empty Trends](011-doctor-report/01c-trends-empty-no-button.png). Against `design/s5-report.jpg`: same layout and colours; the dates are the system's compact date pickers (grey pills, no chevron), and the card says "movements".
  2. Share PDF opens the share sheet with the PDF — pass — [share sheet](011-doctor-report/02a-share-pdf-sheet.png), [report-fixture.pdf](011-doctor-report/report-fixture.pdf), [page 1](011-doctor-report/02-pdf-page-1.png), [page 2](011-doctor-report/02-pdf-page-2.png). Two A4 pages; Summary, Types, Entries to note, Fiber and By week are all there; numbers right-aligned; the Entries to note table continues on page 2 under its column titles; nothing cut off; footer and "Page 1 of 2" / "Page 2 of 2" on both. The PDF's title metadata reads "Bowel movement record".
  3. Share CSV offers both files ("2 Documents") — pass — [share sheet](011-doctor-report/03a-share-csv-sheet.png), [entries-fixture.csv](011-doctor-report/entries-fixture.csv), [fiber-fixture.csv](011-doctor-report/fiber-fixture.csv). **Numbers: not possible** — Numbers is not installed on this Mac (nor on the simulator). Instead both files were read with a strict RFC 4180 parser: UTF-8, no BOM, every line ends CRLF, 93 lines of 10 fields and 84 lines of 2 fields. First ten lines of each:
     ```
     date,time,type,urgency,pain,blood,colour,size,duration_minutes,note
     2026-09-15,08:15,3,,,,darkBrown,large,,
     2026-09-15,19:30,5,,,,,,,
     2026-09-17,07:40,4,,none,no,,,,
     2026-09-18,21:45,2,,,,,,,
     2026-09-19,06:50,6,,,,,,,After a late dinner
     2026-09-19,13:10,7,severe,,,yellow,small,2,
     2026-09-21,07:20,4,,,,,,,
     2026-09-22,09:05,1,,severe,yes,,,12,
     2026-09-23,08:15,3,,,,darkBrown,large,,
     ```
     ```
     date,fiber_grams
     2026-09-14,32.0
     2026-09-15,18.0
     2026-09-16,27.0
     2026-09-17,13.0
     2026-09-18,22.0
     2026-09-19,31.0
     2026-09-20,17.0
     2026-09-21,26.0
     2026-09-23,21.0
     ```
  4. Include fiber off: the card loses the fiber line, the PDF has no Fiber section and no Fiber column (the word "fiber" does not occur in its text), Share CSV offers only the entries file — pass — [screen](011-doctor-report/04a-fiber-off.png), [report-fixture-no-fiber.pdf](011-doctor-report/report-fixture-no-fiber.pdf), [page 1](011-doctor-report/04-pdf-no-fiber-page-1.png), [page 2](011-doctor-report/04-pdf-no-fiber-page-2.png), [CSV share sheet, one file](011-doctor-report/04b-share-csv-entries-only.png).
  5. `-FixtureNoHealth -StartOnReport`: opens on Report, no Include fiber toggle; the PDF's text has no "fiber" — pass — [screen](011-doctor-report/05a-nohealth-no-toggle.png), [PDF page 1](011-doctor-report/05b-pdf-nohealth-page-1.png), [page 2](011-doctor-report/05b-pdf-nohealth-page-2.png).
  6. From and To on 20 August 2026, before the first fixture entry: "No movements in this period." and both buttons unavailable (tapping them does nothing) — pass — [screenshot](011-doctor-report/06-empty-period.png).
  7. To cannot be later than today (later days and the next month are greyed out); From cannot be later than To — pass — [To](011-doctor-report/07a-to-not-after-today.png), [From, with To on 20 August](011-doctor-report/07b-from-not-after-to.png).
  8. The temporary directory after the share sheet closes — pass. Listings of the app's `tmp`:
     - Before any share: empty.
     - PDF share sheet open: `Kakokite report 2026-09-14 to 2026-12-14.pdf` (28883 bytes). After closing it with the X (cancelled): empty.
     - CSV share sheet open, and with the Save to Files picker over it ([screenshot](011-doctor-report/08a-save-to-files.png)): `Kakokite entries 2026-09-14 to 2026-12-14.csv` (3320 bytes) and `Kakokite fiber 2026-09-14 to 2026-12-14.csv` (1429 bytes). After Save (completed): empty, and both saved copies are in the simulator's On My iPhone.
     - After closing a share sheet by swiping it down: empty.
  9. The fixture PDF matches the CSV — pass. Movements: 92 in the PDF, 92 rows in the entries CSV. Entries to note: 22 rows in the PDF, 22 CSV rows with blood `yes`, pain `severe` or urgency `severe` (11 with blood and severe pain, 11 with severe urgency). Types 11/12/12/23/12/11/11 in both. "Days with a value: 83" equals the 83 rows of the fiber CSV.
  10. Dark Mode and largest text size — pass — Report: [dark](011-doctor-report/10a-report-dark.png), largest text [top](011-doctor-report/10c-report-largest-text-top.png), [middle](011-doctor-report/10d-report-largest-text-middle.png), [bottom](011-doctor-report/10e-report-largest-text-bottom.png). Trends: [dark](011-doctor-report/10b-trends-dark.png), [largest text](011-doctor-report/10f-trends-largest-text.png).
- Accessibility: nothing clipped or overlapping at the largest size (From and To stack their label over the date). The one control without visible text, the Create report toolbar button, has the label "Create report"; the date pickers are labelled From and To at every size; the bullets' dots are hidden from VoiceOver. Colours: palette only for backgrounds, surfaces, buttons (available and unavailable) and the switch when on. Two system greys remain, both inside system controls: the date pickers' pills (the same as Time in Entry details) and the switch's track when off.
- Strings: all new user-facing strings in the String Catalog: yes, 44, each with a comment. The CSV headers, values and file names are fixed identifiers and are not localised, as the plan says.
- Simulator left as found: light appearance, default text size. The two fake CSV files from the Save to Files check are still in the simulator's Files app.

## Open questions
1. **Print in the share sheet.** For a PDF the system share sheet offers Print on its own ([screenshot](011-doctor-report/02a-share-pdf-sheet.png)). The plan lists "no printing support" under Must not change. I built no printing and left the system's list alone. Recommendation: keep it, since it costs nothing and a doctor's report is likely to be printed. If it should go, it is one line (`excludedActivityTypes = [.print]`).

## Suggestions
- The grey pills of the system date pickers and the off track of the switch are the only colours on the screen that are not in `DESIGN.md`. Replacing them means building custom controls; the mockup's "13 Sep 2026 ›" rows would be the way, in a later plan, together with Time in Entry details.
- Include fiber is offered for the empty August period too, because the fixture has fiber there; with nothing to share it has no effect. It could be hidden in `S5-empty`.
- The fixture's default period has a movement count equal to its day count (92 and 92), which makes the card's heading look like a mistake in screenshots. One more or one fewer fixture entry would avoid that; it needs a plan, since fixtures are not mine to change.
