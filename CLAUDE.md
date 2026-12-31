# Kakokite — instructions for coding agents

Kakokite is a private log of bowel movements. An iPhone app (SwiftUI).

What to build is in `PRODUCT.md` (why and for whom), `SCREENS.md` (every
screen and state) and `ROADMAP.md` (milestones). How it looks is in
`DESIGN.md` and the mockups in `design/`. How it's built is in
`ARCHITECTURE.md`. There is no core package and no `SPEC.md`.

**All work is driven by plans** (full or lite). Before changing anything, read
[`plans/README.md`](plans/README.md) and follow its rules: implement only the
plan you were given, verify with the build, tests and simulator checks, commit and push only the
plan's branch and only with `scripts/mac-git.sh`, and
write your report to `plans/NNN-name.response.md` as well as in the chat.
Use Xcode's MCP tools (`mcp__xcode__*`) for building and previews when you
have them, and `scripts/test.sh` for tests; `plans/README.md` ("Tools on the Mac") says how.

## Always
- Swift 6 strict concurrency; SwiftUI; iPhone only, iOS 26+.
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
- Before starting, check `git status`: if anything is left over that the plan
  didn't create, stop and say so.
- Show your work: post a short numbered list of the plan's steps at the
  start, then one line per finished step ("✓ 3/7 Settings screen — next:
  tests"). Start long runs in the background and check their log every
  15–60 s, posting one line per check; never a fixed sleep of minutes.
- Tests and the Release build (`scripts/test.sh release`) run only through
  `scripts/test.sh`, on the simulator it names, never on a device. While
  working, build once and run only the suites you touch; at the end of the
  plan, the whole unit plan once on the finished code. If the script says it
  is waiting for another app, wait: one app at a time uses this Mac.
- Every test suite is marked `@Suite(.simulatorOnly)`
  (`KakokiteTests/SimulatorGuard.swift`), so it fails at once on a real
  iPhone.
- Tests never read repo files through `#filePath` or absolute paths: Xcode
  Cloud runs them without the source. Test data goes in the test bundle as
  resources.

- Commit and push the plan's `plan/...` or `claude/...` branch with
  `scripts/mac-git.sh`, as `plans/README.md` says. The owner approved this as a
  standing rule. Plain git writes are denied so that every one goes through that
  script, which refuses `main` and never forces.
- Nobody is at the Mac: never wait for a confirmation or an answer
  (`plans/README.md`, rule 10).
- Use only the simulator that `scripts/test.sh` names. If it is stuck, run
  `scripts/test.sh restart-simulator`.

## Never
- Write to git in any other way: no plain `git` commit, push, add, stash, reset,
  or creating or switching branches. Never push `main`, never force.
- Create, clone, erase or delete a simulator.
- Change signing, bundle IDs or entitlements unless the plan says so.
- Use Xcode's `RunAllTests` or `RunSomeTests`: they run on whatever
  destination is active, which can be the owner's phone.
- Change `MARKETING_VERSION` or `CURRENT_PROJECT_VERSION`; build numbers are
  set at upload (`scripts/testflight.sh`, which only the coordinator runs).
- Add a third-party dependency (including analytics or crash-reporting SDKs)
  unless the plan says so.
- Edit `plans/*.md` other than your own response file, or edit fixtures to
  make tests pass.
- Edit `PRODUCT.md`, `SCREENS.md`, `ROADMAP.md`, `DESIGN.md`, `RELEASE.md`
  or `CHANGELOG.md` unless the plan says so.
