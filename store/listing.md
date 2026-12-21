# App Store listing and App Store Connect answers (draft for v1.0)

Drafted by the coordinator for the owner to approve and enter in App Store
Connect. Nothing here is live until the owner enters it.

## Listing
- **Name:** Kakokite
- **Subtitle (30 max):** Private bowel movement log
- **Category:** Health & Fitness. **Price:** Free.
- **Keywords (100 max):** stool,poop,bowel,log,tracker,diary,constipation,fiber,ibs,gut,digestion,toilet,report,pdf,csv
- **Promotional text:** Log in one tap. See fiber alongside. Create a clear report and share it.
- **Description:**

  Kakokite is a private, no-fuss log of your bowel movements.

  LOG IN ONE TAP
  Seven type buttons on the first screen. Tap one and it is recorded with
  the current time. Add details afterwards only if you want to: urgency,
  pain, blood, colour, size, how long it took, and a note.

  SEE THE PATTERN
  History shows every day, including days with no movement. Trends plots
  type by day with weekly averages for 4 weeks, 3 months or a year.

  FIBER ALONGSIDE
  If a food app writes your dietary fiber to Apple Health, Kakokite shows
  it next to your movements against a daily target you set. It only reads
  fiber and never writes to Apple Health.

  CREATE AND SHARE A REPORT
  Pick a period and share a one or two page PDF: how often, which types,
  entries with blood or severe pain or urgency, and fiber by week. A CSV
  of every entry is there too.

  PRIVATE BY DESIGN
  No account, no server, no ads, no analytics. Your entries stay on your
  iPhone, or in your own iCloud if you turn on sync. Nobody else can read
  them, including us.

  Kakokite is a record-keeping tool. It does not diagnose, treat or give
  medical advice.
- **What's new (1.0):** First release.
- **Support URL:** https://gabrielfjrfi.github.io/kakokite/
- **Privacy policy URL:** https://gabrielfjrfi.github.io/kakokite/privacy
  (GitHub Pages from `docs/` on `main`).
- **Screenshots:** `store/screenshots/`, 1320 x 2868, from the fake-data
  mode.

## App privacy ("nutrition label")
- Data collection: **No, we do not collect data from this app.** (Apple
  counts data as collected only when it leaves the device for the developer
  or a third party. Entries stay on the device or, with iCloud sync on, in
  the user's own iCloud private database, which the developer cannot read;
  fiber is read from Apple Health on the device and not stored or sent.)
- Tracking: No.

## Age rating questionnaire
- Medical/treatment information: **Infrequent/Mild** (the app records
  health information and shows it back; no advice). Everything else: None.
- No web access, no user-generated content shared with others, no
  gambling, no contests. Expected result: 4+ (or the lowest tier Apple
  assigns for mild medical information).

## Export compliance
`ITSAppUsesNonExemptEncryption` is `NO` in the build (the app makes no
network connections of its own; iCloud sync uses only Apple's system
encryption, which is exempt).

## App Review notes
Kakokite needs no account or sign-in. On first launch it asks whether to
sync with iCloud; either answer works, and "Use on this iPhone only" needs
no iCloud account. To review:
1. Tap any of the seven type buttons on Log to record an entry.
2. Tap the entry to add details. History lists entries by day.
3. Trends, Connect Apple Health: the app asks to read Dietary Fiber only
   (HealthKit, read-only; it never writes). Fiber appears if the Health
   app has Dietary Fiber samples; add one under Browse, Nutrition, Dietary
   Fiber to see it. Without Health data the rest of the app works the same.
4. Trends, Create report (top right): Share PDF or Share CSV.
HealthKit data is used only on the device to display fiber next to the
user's entries. It is not stored by the app, not sent anywhere, and not
used for advertising. The app contains no third-party SDKs.

## Open before submission (owner)
- GitHub Pages switched on for `docs/` on `main` (Settings, Pages).
- Stool-scale licensing question answered (see the pull request for
  plan 012).
- Apple team rename done, so Xcode Cloud can upload to TestFlight; then a
  week of TestFlight on the owner's phone.
