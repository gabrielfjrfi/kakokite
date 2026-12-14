# 013 — Missing Health text for the App Store, and report wording

Two small things. (1) App Store Connect rejected a TestFlight upload:
"Missing purpose string in Info.plist ... should contain a
NSHealthUpdateUsageDescription key". Apple requires it whenever the
HealthKit capability is present, even though Kakokite only reads. (2) The
owner wants no mention of "doctor" or "patient" in the app: the report is
something you create and share.

Change exactly this:

1. `Kakokite.xcodeproj/project.xcproj`, the Kakokite app target, both
   configurations: add
   `"INFOPLIST_KEY_NSHealthUpdateUsageDescription": "Kakokite does not write to Apple Health. It only reads your dietary fiber."`
   next to the existing `INFOPLIST_KEY_NSHealthShareUsageDescription`.
   This is the only project-file change. Do not touch signing, team,
   bundle IDs, entitlements, versions, or `HealthKitFiberSource` (the app
   must still request read access to dietary fiber only, and no share/write
   types).
2. `Kakokite/Report/ReportView.swift`: the line under the Report title
   changes from "A summary you can hand to a doctor." to
   "A summary you can create and share." Update the type's doc comment to
   match.
3. `Kakokite/Report/ReportDocument.swift`: the PDF footer note changes from
   "Recorded by the patient with Kakokite. Not a medical assessment." to
   "Recorded with Kakokite. Not a medical assessment." Update the doc
   comment.
4. `Kakokite/Localizable.xcstrings`: the two new strings replace the two
   old ones (remove the old keys; keep the comments, reworded without
   "doctor" or "patient").
5. `KakokiteTests/ReportDocumentTests.swift`: the expected footer note in
   the existing test changes to the new wording. This plan changes that
   wording, so this one expected value may be edited; no other test or
   fixture changes.
6. Any other code comment in `Kakokite/` or `KakokiteTests/` that says
   "doctor" or "patient": reword. `grep -rni "doctor\|patient" Kakokite
   KakokiteTests` must find nothing afterwards.

Must not change: everything else, including `plans/011-doctor-report/`
(old evidence stays as it was), `docs/`, `store/`, `PRODUCT.md`,
`ROADMAP.md`, `SCREENS.md`, `CHANGELOG.md`.

## Acceptance criteria
1. With `-FixtureData -StartOnReport`, the Report screen shows "A summary
   you can create and share." under the title (Light, Dark, and largest
   accessibility text size).
2. Share PDF with the fixture data: the footer of every page reads
   "Recorded with Kakokite. Not a medical assessment." Save the PDF as
   `plans/013-health-text-and-report-wording/report-fixture.pdf` and a
   screenshot of page 1.
3. The built app's `Info.plist` (Release) contains both
   `NSHealthShareUsageDescription` and `NSHealthUpdateUsageDescription`
   with the texts above; quote them. The built entitlements are unchanged
   (HealthKit only); quote them.
4. On a simulator with a clean Health state and no fixture arguments,
   Trends, Connect Apple Health: the system sheet still asks for read
   access to Dietary Fiber only, with nothing under "write". Screenshot.
5. The grep in step 6 finds nothing; quote its (empty) result.
6. All tests pass; only the one expected value changed.
