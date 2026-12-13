# Response to 003-app-icon

## Status
Done — the icon setting is in, all checks pass, and the signing findings are under Open questions.

## Changes
- `Kakokite.xcodeproj/project.xcproj` — added `"ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon"` to the `Kakokite` app target's build settings (one line). Nothing else changed; the icon set needed no fix.
- `plans/003-app-icon/` (new) — two Home Screen screenshots.

## Deviations from the plan
None in what changed. One tool note: Xcode's `UpdateTargetBuildSetting` refused the setting ("Unknown build setting: ASSETCATALOG_COMPILER_APPICON_NAME"), although Apple's build settings reference lists it ("Primary App Icon Set Name"). I added the line to `project.xcproj` by hand instead. Xcode reloaded the project, which cancelled the first build; the second build picked the setting up (`actool ... --app-icon AppIcon` in the log).

## Verification
- Build: succeeded on iPhone 18 Pro (iOS 27.2), through Xcode's `BuildProject` and through `xcodebuild -configuration Debug`. Warnings in changed files: none. Xcode's issue list is empty. The only "warning" text in the log is the `appintentsmetadataprocessor` note "Metadata extraction skipped, no AppIntents.framework dependency found", which is not a build issue and not caused by this change.
- Release build: succeeded (`xcodebuild -scheme Kakokite -configuration Release -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -derivedDataPath build/ build`), same single note, no warnings.
- App tests: 16 passed, 0 failed (`RunAllTests`, test plan `Kakokite`). No tests added; the plan changes no app logic.
- Simulator checks (iPhone 18 Pro, iOS 27.2):
  1. Debug and Release build with no new warnings, all tests pass — pass — see above (nothing to screenshot).
  2. Info.plist has `CFBundleIconName = AppIcon` and the bundle has a 120x120 icon — pass — command output, identical for Debug, Release and the device archive:
     ```
     $ plutil -extract CFBundleIcons json -o - build/Build/Products/Release-iphonesimulator/Kakokite.app/Info.plist
     {"CFBundlePrimaryIcon":{"CFBundleIconFiles":["AppIcon60x60"],"CFBundleIconName":"AppIcon"}}
     $ ls -l build/Build/Products/Release-iphonesimulator/Kakokite.app | grep -i -E "icon|Assets.car"
     -rw-r--r--  2341 AppIcon60x60@2x.png
     -rw-r--r--  3103 AppIcon76x76@2x~ipad.png
     -rw-r--r-- 30024 Assets.car
     $ sips -g pixelWidth -g pixelHeight .../Kakokite.app/AppIcon60x60@2x.png
       pixelWidth: 120
       pixelHeight: 120
     ```
  3. Home Screen shows the placeholder icon, a white K on brown — pass — [screenshot](003-app-icon/03-home-screen-icon.jpg)
  4. Signing findings with a recommendation — pass — see Open questions.
- Accessibility: the plan touches no app screen, so there is no largest-text or label check to make. Dark Mode Home Screen for the icon: [screenshot](003-app-icon/03-home-screen-icon-dark.jpg). Missing labels or layout problems: none.
- Strings: no new user-facing strings.

## Open questions

**Signing (ITMS-90035). Recommendation: change nothing in the project. Merge this plan, let Xcode Cloud archive `main` again, and if ITMS-90035 comes back, fix it in the Xcode Cloud workflow: the Archive action's "Deployment Preparation" must be "TestFlight (Internal Testing Only)" or "TestFlight and App Store", not "None".** The project's signing is the standard automatic setup, and the Mac produces a valid archive from it. The findings:

1. Resolved Release settings for a device build (`xcodebuild -scheme Kakokite -configuration Release -sdk iphoneos -showBuildSettings`):

   | Setting | Resolved value | Hard-coded in `project.xcproj`? |
   | --- | --- | --- |
   | `CODE_SIGN_STYLE` | `Automatic` | Yes, on both targets |
   | `CODE_SIGN_IDENTITY` | `Apple Development` | No (Xcode's default for automatic signing) |
   | `DEVELOPMENT_TEAM` | `YL2729T2LZ` | Yes, on the app target only |
   | `PROVISIONING_PROFILE_SPECIFIER` | empty | No |
   | `CODE_SIGN_ENTITLEMENTS` | empty | No; there is no `.entitlements` file |

   Nothing is set per configuration, and nothing forces a development identity. "Apple Development" at archive time is what automatic signing always does; the distribution signature is applied later, when the archive is exported for App Store Connect.

2. The three template leftovers. On an iOS build none of them reaches the signature: the archived app's entitlements (below) contain no `com.apple.security.*` key and no app group.
   - `ENABLE_APP_SANDBOX = YES` — "When set, enables App Sandbox for a target" (Build settings reference). App Sandbox is a macOS capability ("Configuring the macOS App Sandbox": it adds `com.apple.security.app-sandbox` to a macOS app). No effect on iOS entitlements or signing here.
   - `ENABLE_USER_SELECTED_FILES = readonly` — "whether App Sandbox allows access to files the user selects with an Open or Save dialog" (Build settings reference); a sub-option of the macOS App Sandbox. No effect on iOS.
   - `REGISTER_APP_GROUPS = YES` — "Register app groups in profiles" (Build settings reference). The app has no app groups, and none appear in the profile or the entitlements. No effect here.

   Recommendation: remove all three in a later tidy-up plan, because they are misleading in an iPhone-only target. They are not the cause of ITMS-90035, so that removal should not be mixed into the fix. Not removed.

3. Device archive on the Mac: `xcodebuild archive -scheme Kakokite -destination generic/platform=iOS -archivePath build/Kakokite.xcarchive` succeeded (the Mac has two Apple Development identities and one Apple Distribution identity). Personal name in the certificate replaced with `<name>`:
   ```
   $ codesign -dvv build/Kakokite.xcarchive/Products/Applications/Kakokite.app
   Identifier=com.gabrielfernandez.kakokite
   Format=app bundle with Mach-O thin (arm64)
   CodeDirectory v=20400 size=801 flags=0x0(none) hashes=14+7 location=embedded
   Authority=Apple Development: <name> (B53M4ULZ45)
   Authority=Apple Worldwide Developer Relations Certification Authority
   Authority=Apple Root CA
   TeamIdentifier=YL2729T2LZ
   Sealed Resources version=2 rules=10 files=5

   $ codesign -d --entitlements - build/Kakokite.xcarchive/Products/Applications/Kakokite.app
   application-identifier = YL2729T2LZ.com.gabrielfernandez.kakokite
   com.apple.developer.team-identifier = YL2729T2LZ
   get-task-allow = true

   $ codesign --verify --deep --strict -v ...
   valid on disk; satisfies its Designated Requirement
   ```
   Embedded profile: "iOS Team Provisioning Profile: *" (Xcode-managed, development). So the archive is validly signed, with a development certificate and `get-task-allow = true`. That is normal for an archive, and it is exactly what App Store Connect rejects if it is uploaded without being re-signed for distribution.

4. What I could not see: the Xcode Cloud workflow lives in App Store Connect, not in the repo (`xcshareddata/xcodecloud/manifest.json` only names the product). Apple's "Configuring your Xcode Cloud workflow's actions" says of the Archive action: "the Deployment Preparation setting is a key setting. It determines how Xcode Cloud signs your app", and with "None" the archive "isn't eligible for distribution with TestFlight". A development-signed upload fits that setting being "None", but I have not confirmed it. It is also possible that the export step misbehaved because the bundle had no icon; the next archive of `main` will tell. Owner check, if the error returns: Xcode Cloud > workflow > Archive - iOS > Deployment Preparation.

## Suggestions
- A later plan could remove `ENABLE_APP_SANDBOX`, `ENABLE_USER_SELECTED_FILES` and `REGISTER_APP_GROUPS` from the app target, and the macOS/visionOS leftovers on the test target (`MACOSX_DEPLOYMENT_TARGET`, `XROS_DEPLOYMENT_TARGET`) and the `LD_RUNPATH_SEARCH_PATHS[sdk=macosx*]` and `INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad` settings.
- The bundle also gets `AppIcon76x76@2x~ipad.png` although the app is iPhone only; harmless, generated by the asset compiler.
- `plans/README.md` names `XcodeListNavigatorIssues`; this Xcode's tool list does not have it. I used `GetBuildLog` with severity "warning" instead.
- The Home Screen of the iPhone 18 Pro (27.2) simulator shows two apps called "Reconciler" from another project; they are not part of this change.
