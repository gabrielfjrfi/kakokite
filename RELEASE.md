# Release checklist

The coordinator works through this when the owner says `release`: it ticks
what it can check or write itself, and gives the owner a short list of the
rest (mostly App Store Connect settings). Everything before the first App
Store submission; starred items again before every release.

## App Store Connect
- [ ] App record created with the final bundle ID and name.
- [ ] * The whole unit plan passes on the release commit (`scripts/test.sh` on
      the Mac).
- [x] TestFlight builds upload from the Mac (`scripts/testflight.sh`), and both
      Xcode Cloud backup workflows have worked once (see "Builds and
      TestFlight" below).
- [ ] Internal TestFlight testing on my own phone for at least a week.
- [ ] * Version (`MARKETING_VERSION`) set for this release; build numbers
      are set at upload, never committed (`plans/README.md`).

## iCloud
- [x] CloudKit schema created in development (a Debug build run once with
      `-InitCloudKitSchema` on a device signed in to iCloud) and deployed to
      production in CloudKit Console. Fields can never be removed afterwards.
- [ ] * If the stored model changed: schema deployed to production again
      before the build goes out.
- [x] Upload checked on a TestFlight build: with sync on, the number of
      records in the production private database matches the app.
- [ ] Download checked: entries appear on another iPhone, or after a
      reinstall, signed in to the same Apple Account. Never use an iPhone
      that holds the only copy of real entries, and never delete the app to
      test this before the record count above matches.

## Privacy and legal
- [ ] `PrivacyInfo.xcprivacy` lists every required-reason API used and any
      data collected.
- [ ] * App privacy ("nutrition label") answers in App Store Connect match
      what the app actually does.
- [ ] `docs/privacy.md` and `docs/index.md` (support page) published with
      GitHub Pages; URLs entered in App Store Connect.
- [ ] Terms of every third-party API checked for apps used by other people.
- [ ] Export compliance: `ITSAppUsesNonExemptEncryption` set in Info.plist
      (usually `NO` if only HTTPS is used).
- [ ] Age rating questionnaire answered.

## App Review
- [ ] Demo or sample mode reachable without a real account; how to reach it
      is written in the review notes.
- [ ] If the app has accounts: account deletion inside the app.
- [ ] If the app offers third-party sign-in: Sign in with Apple too.
- [ ] No placeholder text, broken links or debug UI in the Release build.
- [ ] App name and icon respect third-party trademarks.

## Quality
- [ ] * Accessibility: VoiceOver walk-through of every screen, largest
      Dynamic Type size, Dark Mode, Reduce Motion.
- [ ] * Every screen state (from `SCREENS.md` or the plans) checked on the smallest and
      largest supported iPhone.
- [ ] * If stored data changed since the last release: migration tested by
      upgrading from the previous TestFlight build with real data on device.
- [ ] Crash reports and energy reports reviewed in Xcode Organizer.

## Store listing
- [ ] Screenshots for the required iPhone sizes (from the fake-data mode).
- [ ] Description, keywords, subtitle, support URL, privacy policy URL.
- [ ] * "What's new" text taken from `CHANGELOG.md`.

## After release
- [ ] * Tag the release commit `v<version>` and push the tag.
- [ ] Watch Organizer crashes and TestFlight / App Store feedback for a week.

## Builds and TestFlight

Tests and TestFlight uploads run on the owner's Mac. Xcode Cloud is the
backup for when the Mac isn't available: its 25 free hours a month are shared
by all the owner's apps, so no pull request and no merge starts it. How and
when to use each is in `plans/README.md` ("TestFlight builds" and "When the
Mac isn't available").

- **Tests.** `scripts/test.sh` on the iPhone 18 Pro simulator. A pull request
  is green when the whole unit plan and `scripts/test.sh release` pass on the
  Mac on the exact code in the pull request.
- **Upload.** `scripts/testflight.sh`, run by the Remote Control session on a
  clean, current `main`. It archives the Release build, stops if the app names
  the Mac's home folder, uploads with the Apple account signed in to Xcode,
  and deletes the archive. `--no-upload` is a dry run. The build reaches the
  internal TestFlight groups once App Store Connect has processed it.
- **Build numbers.** Mac builds are `N.M`: N is the number in
  `scripts/cloud-build-number`, the last build that Xcode Cloud uploaded, and
  M is a clock that always grows. Xcode Cloud's own counter (Xcode Cloud >
  Settings > Build Number) must stay above N. It can be raised, never
  lowered. After a cloud upload, put its build number in
  `scripts/cloud-build-number` through a pull request before the next upload
  from the Mac.
- **Review builds.** Any TestFlight build can be picked for App Store review.
  Nothing is submitted automatically; a submission needs the owner.
- **No required check on GitHub.** `main`'s rule still refuses force pushes
  and deletions, for administrators too, but no longer waits for an Xcode
  Cloud check, since the tests run on the Mac.

### Backup: Xcode Cloud

The workflows live in App Store Connect (Xcode Cloud > Kakokite > Workflows),
not in the repo. The app is iPhone only, so each has one iOS action.

| Workflow | Starts when | Does |
|---|---|---|
| Pull Requests | A push to a branch beginning with `cloud-check/`, or a manual start | Test - iOS: scheme `Kakokite`, which runs `KakokiteTests` on a simulator |
| TestFlight | A push to a branch beginning with `cloud-upload/`, or a manual start | Archive - iOS, prepared for App Store Connect, then sent to the internal TestFlight groups Family and Me |

- **Signing.** Xcode Cloud signs with the team's "Distribution Managed (Xcode
  Cloud)" certificates. The uploads that failed in December 2026 with
  "Invalid Signature" (ITMS-90035) were caused by an accent in the team name.
  Apple renamed the team and the two cloud certificates were replaced on
  2026-12-30. Older certificates still carry the accent: if a build fails to
  sign again, look at those first, and never revoke one without the owner's
  word.
- **History.** Builds 1 to 4 were uploaded from the Mac by hand, build 44 by
  Xcode Cloud on 2026-12-30. From then on, Mac builds are numbered `N.M`.
