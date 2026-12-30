# 018 — Tests and TestFlight uploads run on the Mac

Process change from `gabrielfjrfi/ios-app-template` (process version
2026-12-30.2), decided by the owner on 30 December 2026: Claude merges once
the tests pass on the owner's Mac and uploads to TestFlight from there without
asking; Xcode Cloud becomes the backup, because its 25 free hours a month are
shared by all the owner's apps. No app code changes. What changes:

- `scripts/mac-lock.sh`, `scripts/mac-git.sh` (as in the template),
  `scripts/test.sh` and `scripts/testflight.sh` (Kakokite's names filled in),
  `scripts/cloud-build-number`, and `.sync/` in `.gitignore`.
- `.claude/settings.json` from the template: blocks git writes, Xcode's
  `RunAllTests` and `RunSomeTests`, and edits to these scripts.
- `KakokiteTests/SimulatorGuard.swift`, and `@Suite(.simulatorOnly)` on every
  suite, so tests sent to a real iPhone fail at once.
- `plans/README.md` from the template, with Kakokite's facts in "This app";
  `CLAUDE.md`, `DRIVING.md`, `RELEASE.md`, `ARCHITECTURE.md` and `SETUP.md`
  brought in line.
- Outside the repo: the required check `Kakokite | Pull Requests | Test - iOS`
  is removed from `main`'s rule on GitHub, and the two Xcode Cloud workflows
  start only on `cloud-check/...` and `cloud-upload/...` branches or by hand.

## Acceptance criteria
1. `scripts/test.sh build` then `scripts/test.sh` passes the whole of
   `KakokiteTests` on the iPhone 18 Pro simulator, and `scripts/test.sh
   release` succeeds.
2. Neither this pull request nor its merge starts Xcode Cloud.
3. `scripts/testflight.sh --no-upload` succeeds, then `scripts/testflight.sh`
   puts a build numbered `N.M` in TestFlight.
4. Two `scripts/test.sh build` started at once run one after the other; the
   second prints "mac-lock: waiting".
