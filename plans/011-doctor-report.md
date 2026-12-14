# 011 — Doctor report: a PDF and a CSV for a date range

## Goal
From Trends, Create report opens a screen where the user picks a period
and shares a PDF summary to hand to a doctor, or a CSV of the entries.
The PDF answers "how often, what kind, anything worrying, and how much
fiber?" on a page or two.

## Milestone
M4 Doctor report. Builds `S5-options` and `S5-empty`. This plan is the
whole milestone.

## Why
The record exists to be shown to a doctor. A doctor has a few minutes:
the PDF leads with the summary and lists the entries that matter (blood,
severe pain, severe urgency). The CSV is the full record for anyone who
wants the data.

## Scope
The `Kakokite` app target and `KakokiteTests`. Read `DESIGN.md` and
`design/s5-report.jpg` first; the mockup shows intent, system components
win on detail. No stored model change, no new capability, no third-party
code. PDF drawing uses UIKit (`UIGraphicsPDFRenderer`); everything it
draws comes from pure, tested types.

### 1. `Kakokite/Report/ReportSummary.swift` (new) — pure
`nonisolated`, Foundation only. Inputs: entries as plain values (date,
type, urgency, pain, blood, colour, size, duration, note), fiber as
`[Date: Double]?` (nil when not included or not available), the fiber
target, the first and last day of the period (inclusive), a calendar.
Outputs:
- Days in the period; number of movements; movements per week (movements
  / days × 7, one decimal); days with no movement; the longest run of
  consecutive days with no movement.
- For each of the seven types: count and share of all movements (whole
  percent; the seven always listed, zero included).
- Weeks, oldest first: 7-day blocks counted from the first day (the last
  block may be shorter and says how many days it has): first day,
  movements, average type or nil, average fiber over days with a value or
  nil.
- Flagged entries, oldest first: every entry with blood, severe pain or
  severe urgency, with date, time, type and which of the three apply.
  Counts of each of the three.
- Fiber, when included: average grams per day over days with a value, the
  number of days with a value, the target, the number of days that
  reached it.
Entries and fiber outside the period are ignored.

### 2. `Kakokite/Report/ReportCSV.swift` (new) — pure
- **Entries CSV**: header
  `date,time,type,urgency,pain,blood,colour,size,duration_minutes,note`,
  one row per entry, oldest first. Date `yyyy-MM-dd` and time `HH:mm` in
  the calendar's time zone (fixed POSIX format, not the user's locale).
  Enumerated values are the stored raw strings; blood is `yes`, `no` or
  empty; unset is empty.
- **Fiber CSV** (only when fiber is included): header
  `date,fiber_grams`, one row per day that has a value, one decimal.
- RFC 4180: fields with a comma, quote, CR or LF are quoted, quotes
  doubled; lines end with CRLF; UTF-8. A note that starts with `=`, `+`,
  `-` or `@` gets a leading apostrophe so a spreadsheet does not run it as
  a formula.
- Headers are fixed English identifiers, not localised.

### 3. `Kakokite/Report/ReportDocument.swift` (new) — pure
Turns a `ReportSummary` into what the PDF says, as plain strings through
the String Catalog and format styles: a title, the period line, and
sections each with a heading and either lines or a table (column titles
and rows). Sections, in order:
1. **Summary**: period and days; movements and per week; days with no
   movement and the longest run without one.
2. **Types**: table Type, Description, Count, Share. Descriptions are the
   app's own type summaries.
3. **Entries to note**: table Date, Time, Type, Noted ("Blood", "Severe
   pain", "Severe urgency", joined). When there are none: "No entries with
   blood, severe pain or severe urgency in this period."
4. **Fiber** (when included): average per day, target, days that reached
   it, days with a value. When included but no day has a value: "No fiber
   recorded in this period."
5. **By week**: table Week of, Movements, Average type, and Fiber (g per
   day) when included. "–" for a missing value.
A footer line on every page: "Recorded by the patient with Kakokite.
Not a medical assessment." and "Page 1 of 2". The header has the title
"Bowel movement record", the period and "Created 14 December 2026". No
name or other personal identifier is asked for or printed.

No interpretation anywhere: no "normal", "low", "good" or advice.

### 4. `Kakokite/Report/ReportPDF.swift` (new)
`ReportPDF.data(for: ReportDocument, pageSize:)` draws the document with
`UIGraphicsPDFRenderer`: A4, or US Letter when the locale's measurement
system is US; 2 cm margins; black text on white with grey table rules
(this is paper, not the app palette); system fonts at fixed print sizes
(title 20, headings 13 bold, body and tables 10); tables with right-
aligned number columns; rows never split across pages; a table that
continues on a new page repeats its column titles; the footer on every
page with the right page count. Set the PDF's title metadata.

### 5. `Kakokite/Report/ReportView.swift` (new) — `S5`
Pushed from Trends (navigation title "Report", large; the caption "A
summary you can hand to a doctor." under it). On `AppBackground`, rows on
`AppSurface`, palette colours only.
- **From** and **To**: date pickers (date only). To is at most today;
  From is at most To. Default: the last 91 days ending today.
- **Include fiber**: a toggle, on by default, shown only when the fiber
  source says `.available` for the period; otherwise it is hidden and
  fiber is left out. Tinted with the accent.
- A card: "92 days · 118 movements" and "The PDF shows" with the list of
  what is in it (the fiber line only when included).
- **Share PDF**: the prominent accent button. **Share CSV**: a secondary
  button. Each builds its file and opens the system share sheet.
- **`S5-empty`**: when the period has no entries the card says "No
  movements in this period." and both buttons are unavailable.
- Files are written to the temporary directory only when a share button
  is tapped, named `Kakokite report 2026-09-13 to 2026-12-13.pdf`,
  `Kakokite entries 2026-09-13 to 2026-12-13.csv` and
  `Kakokite fiber 2026-09-13 to 2026-12-13.csv` (the CSV share offers the
  entries file, and the fiber file when included), and **deleted when the
  share sheet closes**, whatever the outcome. Written with complete file
  protection. Nothing is logged.
- A failure to build or write a file shows an alert: "The report couldn't
  be created. Try again."
- Loading entries: one `LogService.entries(in:)` fetch per period change;
  fiber through the existing `FiberSource`.

### 6. `Kakokite/Trends/TrendsView.swift`
A toolbar button "Create report" (`square.and.arrow.up` is the share
symbol and would mislead; use `doc.text`, with the visible or accessible
label "Create report") in the accent, which pushes `ReportView`. Not shown
in `S4-empty`.

### 7. Debug
`-StartOnReport` (Debug only): opens Trends with the report already
pushed, for screenshots.

### 8. Strings
Every new string in the String Catalog with a comment. Dates in the PDF
use the user's locale (long date); numbers through format styles.

## Must not change
The stored schema. Log, History, the entry sheet, Settings, the Trends
cards. Signing, entitlements, Info.plist keys, versions. No network, no
printing support, no saved reports, no report history.

## Acceptance criteria
1. `-FixtureData -StartOnTrends`: Trends has Create report; tapping it
   opens Report with From 91 days ago, To today, Include fiber on, the
   card with days and movements, and both buttons (`S5-options`). Compare
   with `design/s5-report.jpg`.
2. Share PDF opens the system share sheet with the PDF. Save the PDF the
   app produced for the default period to
   `plans/011-doctor-report/report-fixture.pdf` (fake data, safe to
   commit), and screenshot each of its pages
   (`02-pdf-page-1.png`, ...). Every section is present, numbers are
   right-aligned, nothing is cut off, the footer and page numbers are
   right.
3. Share CSV offers the entries and fiber files. Save both to
   `plans/011-doctor-report/` and show the first ten lines of each in the
   response. They open in Numbers without a warning (screenshot, or say
   why not possible).
4. Turning Include fiber off: the card loses the fiber line, the PDF has
   no Fiber section and no Fiber column, and Share CSV offers only the
   entries file. Save that PDF as `report-fixture-no-fiber.pdf`.
5. `-FixtureNoHealth -StartOnReport`: no Include fiber toggle; the PDF
   has no fiber.
6. Setting From and To to days before the first fixture entry: "No
   movements in this period." and both buttons unavailable (`S5-empty`).
7. From cannot be later than To, and To cannot be later than today.
8. After the share sheet closes (both for a completed share, such as
   Save to Files, and for a cancelled one) the temporary directory holds
   no Kakokite report or CSV file. Show the directory listing before and
   after.
9. The numbers in the fixture PDF match the app: the movement count
   equals the number of rows in the entries CSV, and the "Entries to
   note" rows equal the CSV rows with blood `yes`, pain `severe` or
   urgency `severe`. State the counts.
10. Report in Dark Mode and at the largest accessibility text size:
    nothing clipped or overlapping, only palette colours, every control
    labelled. (The PDF itself is always black on white.)

## Tests
- `ReportSummaryTests`: counts, per week, days without a movement and the
  longest run (including a period with none and a period that is all
  empty), type shares summing to 100 within rounding, weeks with a short
  last block, flagged entries and their order, fiber figures, entries and
  fiber outside the period ignored, a period across a daylight-saving
  change.
- `ReportCSVTests`: header and a full row; unset values empty; quoting of
  commas, quotes and line breaks in a note; the formula guard; CRLF line
  ends; fixed date and time format under a non-Gregorian-looking locale
  (for example `ar_SA`) and another time zone; fiber rows.
- `ReportDocumentTests`: section order with and without fiber; the "no
  entries to note" and "no fiber recorded" lines; table shapes (every row
  has as many cells as columns); no forbidden words ("normal", "low",
  "good", "should") in any string it produces (locale `en_AU`).
- `ReportPDFTests`: the data starts with `%PDF`, is not empty, has one
  page for a small document and more for a document with a 200-row table;
  no crash for an empty table.
- All 79 existing tests still pass unchanged.
