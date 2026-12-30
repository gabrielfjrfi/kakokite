# Release checklist

The coordinator works through this when the owner says `release`: it ticks
what it can check or write itself, and gives the owner a short list of the
rest (mostly App Store Connect settings). Everything before the first App
Store submission; starred items again before every release.

## App Store Connect
- [ ] App record created with the final bundle ID and name.
- [x] Xcode Cloud workflows running (see "Builds and TestFlight" below):
      pull requests are tested; app changes on `main` are archived and sent
      to TestFlight with an automatic build number.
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

## Builds and TestFlight

Xcode Cloud does both jobs. The workflows live in App Store Connect (Xcode
Cloud > Kakokite > Workflows), not in the repo. The app is iPhone only, so
each workflow has one iOS action.

| Workflow | Starts when | Does |
|---|---|---|
| Pull Requests | A pull request into `main` is opened or updated (any file) | Test - iOS: scheme `Kakokite`, which runs `KakokiteTests` on a simulator |
| TestFlight | A change on `main` touches `Kakokite/` or `Kakokite.xcodeproj/`, or a manual start | Archive - iOS, prepared for App Store Connect, then sent to the internal TestFlight groups Family and Me |

- **Required check.** `main` is protected on GitHub: the check
  `Kakokite | Pull Requests | Test - iOS` must pass before a pull request can
  merge. Renaming the workflow or its action changes the check's name, so
  update the branch protection rule at the same time.
- **Docs don't build.** A change that touches only docs, plans, `store/` or
  tests doesn't start a TestFlight build. If a new folder starts to affect
  the app (a shared package, `ci_scripts/`), add it to the TestFlight
  workflow's Files and Folders rules.
- **Review builds.** Archives are prepared for App Store Connect, so any
  TestFlight build can also be picked for App Store review. Nothing is
  submitted automatically.
- **Build numbers.** Xcode Cloud numbers builds from its own counter, shared
  by both workflows, and ignores `CURRENT_PROJECT_VERSION`. Pull request runs
  use numbers too, so TestFlight numbers have gaps. The counter (Xcode Cloud >
  Settings > Build Number) must stay above the highest build ever uploaded.
  It can be raised, never lowered. After an upload from the Mac with a higher
  number, raise it.
- **Signing.** Xcode Cloud signs with the team's "Distribution Managed (Xcode
  Cloud)" certificates. The uploads that failed in December 2026 with
  "Invalid Signature" (ITMS-90035) were caused by an accent in the team name.
  Apple renamed the team and the two cloud certificates were replaced on
  2026-12-30. Older certificates still carry the accent: if a build fails to
  sign again, look at those first, and never revoke one without the owner's
  word.

### Backup: upload from the Mac

Use this only if Xcode Cloud can't upload. On a clean `main`, writing only to
the gitignored `build/` folder:

```sh
xcodebuild -project Kakokite.xcodeproj -scheme Kakokite -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/Kakokite.xcarchive -allowProvisioningUpdates archive
xcodebuild -exportArchive -archivePath build/Kakokite.xcarchive \
  -exportOptionsPlist build/ExportOptions.plist \
  -exportPath build/export -allowProvisioningUpdates
```

`build/ExportOptions.plist` (on the Mac, not in the repo) has `method`
`app-store-connect`, `destination` `upload`, `signingStyle` `automatic`, the
team ID, `manageAppVersionAndBuildNumber` true and `uploadSymbols` true. It
uses the Apple account signed in to Xcode. Builds 1 to 4 were uploaded this
way. Afterwards, raise the Xcode Cloud build number above the one uploaded.
