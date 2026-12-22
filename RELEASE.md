# Release checklist

The coordinator works through this when the owner says `release`: it ticks
what it can check or write itself, and gives the owner a short list of the
rest (mostly App Store Connect settings). Everything before the first App
Store submission; starred items again before every release.

## App Store Connect
- [ ] App record created with the final bundle ID and name.
- [ ] Xcode Cloud workflows running (see `SETUP.md`): pull requests build and
      test; `main` archives and uploads to TestFlight with an automatic build
      number.
- [ ] Internal TestFlight testing on my own phone for at least a week.
- [ ] * Version (`MARKETING_VERSION`) set for this release; build numbers are
      managed by Xcode Cloud.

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
