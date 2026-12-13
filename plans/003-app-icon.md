# 003 — Placeholder app icon, so archives are accepted

Xcode Cloud's archive of `main` was rejected by App Store Connect with three
errors: ITMS-90022 (no 120x120 iPhone icon), ITMS-90713 (no
`CFBundleIconName` in Info.plist) and ITMS-90035 (invalid signature on
`Kakokite.app/Kakokite`, "not signed with a distribution certificate"). The
app has no app icon at all. The coordinator has already added a placeholder
icon set, `Kakokite/Assets.xcassets/AppIcon.appiconset/` (one 1024x1024 PNG,
no alpha, and its `Contents.json`). The real icon comes from the design
milestone.

What to change: in `Kakokite.xcodeproj`, add
`ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon` to the `Kakokite` app
target's build settings. Nothing else. If Xcode reports a problem with the
icon set itself (format of `Contents.json`, the image), fix that file and say
so; do not replace the artwork.

Then investigate the signature error and **report only**, changing nothing
about signing, the bundle ID, the team or entitlements:
- The resolved Release settings for the app target on a device build
  (`xcodebuild -scheme Kakokite -configuration Release -sdk iphoneos
  -showBuildSettings`): `CODE_SIGN_STYLE`, `CODE_SIGN_IDENTITY`,
  `DEVELOPMENT_TEAM`, `PROVISIONING_PROFILE_SPECIFIER`,
  `CODE_SIGN_ENTITLEMENTS`, and whether any of them is hard-coded in
  `project.xcproj`.
- The app target carries settings that look like leftovers from a
  multi-platform template: `ENABLE_APP_SANDBOX = YES`,
  `ENABLE_USER_SELECTED_FILES = readonly`, `REGISTER_APP_GROUPS = YES`. Say
  what each does to an iOS build's entitlements or signing, with the
  documentation you found, and whether you recommend removing it. Do not
  remove it.
- If the Mac can archive for a device (`xcodebuild archive -scheme Kakokite
  -destination generic/platform=iOS -archivePath build/Kakokite.xcarchive`),
  do it and report `codesign -dvv` and `codesign -d --entitlements -` for the
  archived app. If it can't (no signing identity), say so; that is not a
  skipped check.

## Must not change
Signing, bundle ID, team, entitlements, versions, the icon artwork, and
everything outside `Kakokite.xcodeproj`. No change to app code or tests.

## Acceptance criteria
1. Debug and Release builds of the `Kakokite` scheme succeed for an iPhone
   simulator with no new warnings, and every test still passes.
2. The built app's Info.plist has `CFBundleIconName = AppIcon` (inside
   `CFBundleIcons`), and the app bundle contains a 120x120 icon
   (`AppIcon60x60@2x.png`). Show both with command output.
3. On the simulator's Home Screen the app shows the placeholder icon, a
   white K on brown (screenshot).
4. The response's Open questions section contains the signing findings
   above, with a clear recommendation.
