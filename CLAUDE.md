# <AppName> — instructions for coding agents

<One sentence: what the app does.> An iPhone app (SwiftUI).

What to build is in `PRODUCT.md` (why and for whom), and, when the app has
them, `SCREENS.md` (every screen and state) and `ROADMAP.md` (milestones). How it's built is in
`ARCHITECTURE.md`. If the app has a core logic package, `<CorePackage>/`,
`SPEC.md` is its contract.

**All work is driven by plans** (full or lite). Before changing anything, read
[`plans/README.md`](plans/README.md) and follow its rules: implement only the
plan you were given, never modify `<CorePackage>/` unless the plan says so,
verify with the build, tests and simulator checks, never commit or push, and
write your report to `plans/NNN-name.response.md` as well as in the chat.
Use Xcode's MCP tools (`mcp__xcode__*`) for building, testing and previews
when you have them; `plans/README.md` ("Tools on the Mac") says how.

## Always
- Swift 6 strict concurrency; SwiftUI; iPhone only, iOS <min version>+.
- Tokens and keys go in the Keychain
  (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`), never in UserDefaults,
  files, logs or error messages.
- Debug-only behaviour (fake data, forced failures) sits behind launch
  arguments such as `-FixtureData` and `#if DEBUG`, never in Release.
- User-facing text is plain English, sentence case, and goes through the
  String Catalog (`Localizable.xcstrings`); no hard-coded strings in views.
- Accessibility is part of done: system fonts with Dynamic Type, semantic
  colours that work in Dark Mode, an accessibility label on every control
  without visible text, nothing that only works by colour, and layouts that
  hold at the largest accessibility text size.
- Stored data has a schema version. A change to a stored model ships with a
  migration and a test that loads data in the previous format.

## Never
- Commit, push, create or switch branches, or change signing, bundle IDs or
  entitlements unless the plan says so.
- Change `MARKETING_VERSION` or `CURRENT_PROJECT_VERSION`; Xcode Cloud manages
  build numbers.
- Add a third-party dependency (including analytics or crash-reporting SDKs)
  unless the plan says so.
- Edit `plans/*.md` other than your own response file, or edit fixtures to
  make tests pass.
- Edit `PRODUCT.md`, `SCREENS.md`, `ROADMAP.md`, `RELEASE.md` or
  `CHANGELOG.md` unless the plan says so.
