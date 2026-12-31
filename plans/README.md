# Plans — how changes are made in this repo

Changes are planned in one place and implemented in another. Every plan and
every implementation report lives in this folder, so the history of *why* the
code looks the way it does stays next to the code.

**Process version: 2026-12-31.2** (from `gabrielfjrfi/ios-app-template`). The
hub project rolls out changes; update this line when you apply one, and end by
running `scripts/mac-git.sh sync main` on the Mac: under these settings a
session there can't switch branches any other way.

## This app

What only this app has or does differently goes here, so the rest of this file
stays the same in every app: core package, extra platforms, a server and who
deploys it, launch arguments, extra checks. In a new app this is empty. Where
this section and the rest disagree, this section wins.

- **Names.** iPhone only. Scheme `Kakokite`, unit test target `KakokiteTests`,
  bundle ID `com.gabrielfernandez.kakokite`. Where this file says `<Scheme>`
  or `<bundle id>`, use those. No UI test target, no Mac version, no core
  package and no `SPEC.md`: the core steps are skipped and `scripts/test.sh
  core` and `--mac` don't apply.
- **Kept optional parts.** `SCREENS.md` and `ROADMAP.md` are kept, so plans
  name their milestone and screen states.
- **Simulator.** iPhone 18 Pro, for `scripts/test.sh` and for plan
  screenshots. Tests carry `@Suite(.simulatorOnly)`
  (`KakokiteTests/SimulatorGuard.swift`), so a run sent to a real iPhone fails
  at once; every new suite gets it too.
- **Launch arguments.** `-FixtureData` (several months of made-up entries and
  fiber) and `-FixtureEmpty` (no entries) use an in-memory store and never
  touch Apple Health, iCloud or real preferences. The rest
  (`-FixtureJustLogged`, `-FixtureNoHealth`, `-FixtureNoFiber`,
  `-FixtureSync…`, `-StartOn…`) are listed in `ARCHITECTURE.md`. All are
  Debug-only.
- **iCloud schema.** A plan that changes the stored model says so. After it
  merges and before the TestFlight upload: run a Debug build once with
  `-InitCloudKitSchema` (it uses a throwaway store) on a device signed in to
  iCloud, then deploy the schema to Production in CloudKit Console. That
  deploy can't be undone, so it needs the owner's word, and fields can only
  be added afterwards. The checklist is in `RELEASE.md` ("iCloud").
- **Real entries.** The owner's iPhone holds real entries. Never delete the
  app there, and never run a Debug build on it without the owner's word.
- **Branches.** Cloud threads can only push to their own `claude/...` branch,
  so that is the pull request's branch on GitHub. Since process version
  2026-12-30.4 the Mac works on that same `claude/...` branch
  (`scripts/mac-git.sh sync claude/...`); bundles in `.sync/` are only for when
  the Mac can't reach GitHub ("Git on the Mac").

## Required and optional

Every app, every change: a short written plan, a pull request with passing
tests, a TestFlight upload with a note on what to check, and an up-to-date
`CHANGELOG.md` and `RELEASE.md`.

Optional, only where they pay for themselves in this app: a status dashboard,
`SPEC.md`, `SCREENS.md`, `ROADMAP.md`, and a screenshot for every acceptance
criterion.

## The loop

The owner directs with a few commands (`DRIVING.md`); the coordinator runs
this loop.

0. **Before the first plan.** The coordinator interviews the owner (at most
   three questions a round, each with a recommendation, no docs until the
   idea is clear). Then
   `PRODUCT.md` is agreed, then `SCREENS.md` and `ROADMAP.md` if the app
   needs them (see "Small apps" below), then `ARCHITECTURE.md` (and
   `SPEC.md` only if the app has core logic). Plan 001 can follow.
   **Design** comes before the first feature plan: mockups of the main
   screens and a draft app icon in `design/`, approved by the owner, then
   the design plan (the next number after 001) that builds them into the
   in-code style guide and sets the icon (`DESIGN.md`). Every screen uses
   the style guide.
1. **Plan.** In its cloud clone, the coordinator starts a branch
   `plan/NNN-short-name` from an up-to-date `main`, writes
   `plans/NNN-short-name.md` (three-digit number, kebab-case name), commits
   and pushes it. A lite plan (below) is the default. Before taking a number it checks open `plan/*` and `claude/*` branches,
   since parallel threads may hold some.
2. **Implement.** The coordinator starts the coding agent on the Mac: a
   Claude Code session through Remote Control, in the app's folder, whose
   instructions first sync the plan's branch with `scripts/mac-git.sh` (see
   "Git on the Mac") and then give the prompt at the end of this file. It
   implements one plan, on that branch. The owner pastes nothing. One
   coding agent at a time: the Mac has one checkout. The coordinator sets
   itself a check-in 15 minutes ahead whenever a Mac session starts, and
   again after each check: a session that has stopped moving is handled as in
   "When the Mac isn't available", never left waiting for the owner.
3. **Report.** The coding agent writes `plans/NNN-short-name.response.md`,
   commits and pushes the plan's branch with `scripts/mac-git.sh`, and
   ends its session with the same text as its final report, which reaches the
   coordinator. It also commits and pushes once earlier, when the code builds
   and the suites it touched pass. So the work is on GitHub before the long
   runs, and nothing after the report depends on the Mac being awake. The
   coordinator then stops the session and reviews.
4. **Review.** The coordinator checks the response *and the branch's diff*
   against the plan, `SCREENS.md`, `DESIGN.md`, tests and `SPEC.md` (if
   any), and looks at every
   screenshot. Good: from the cloud clone, add a `CHANGELOG.md`
   line if the user sees a change, push, and open a pull request in the format
   below. Not good: a follow-up plan, either a lettered revision
   (`NNNb-...`) on the same branch for a fix to the same plan, or the next
   number for new work.
5. **Merge.** Green means that the whole unit plan (`scripts/test.sh`, and
   `--mac` if the app has a Mac version), the core tests if there is a core
   package, and the Release build passed on the owner's Mac on the exact code in
   the pull request. If anything but docs changed after that run, run them
   again. The pull request's Checks section gives the counts and the commit. If
   the Mac isn't available, green is Xcode Cloud's result (see "When the Mac
   isn't available"). A failure becomes a fix plan on the same branch. The
   coordinator merges as soon as it's green, without asking (merge by API;
   auto-merge is off on free private repos). It never merges on red, or without
   a result. A pull request that changes only docs or plans needs no tests. The
   Mac goes back to a clean, current `main` (`scripts/mac-git.sh sync main`),
   and the thread that merged updates project memory (and `ROADMAP.md` and the
   dashboard, if the app has them).
6. **TestFlight.** After a merge that changes the app, the coordinator uploads
   `main` from the Mac without asking (see "TestFlight builds"), or through
   Xcode Cloud if the Mac isn't available. A plan is finished when its build is
   in TestFlight, and only then does the owner hear "update your phone".

From the plan to TestFlight, no step waits for the owner, except for the
questions in `DRIVING.md`, "What it asks you". Unlocking or waking the Mac,
allowing a routine step and typing a confirmation aren't among them.

A milestone in `ROADMAP.md` is a group of plans. It closes when the owner
has checked its last plan on the phone and says so.

## Small apps

For an app with one or two screens, `PRODUCT.md` can be five lines, and
`SCREENS.md` and `ROADMAP.md` can be deleted: plans then list screen states
in their acceptance criteria, and `PRODUCT.md`'s must-haves are the roadmap.
Most small apps also have no core package: no `SPEC.md`, `<CorePackage>/` or
`Fixtures/`, and the core steps below are skipped. Mockups and the in-code
style guide stay, even if it's two mockups and an accent colour.

## Lite plans

For a small fix or tweak that touches a few files, no data model and no core
logic, the coordinator writes a lite plan instead of the full format:

```markdown
# NNN — <Title in plain words>

<One paragraph: what's wrong or wanted, and exactly what to change, naming
files and types.>

## Acceptance criteria
1. With <launch argument>, <action> shows <result>.
```

Everything else is the same: its own branch, the coding agent's rules and
verification below, a response file, screenshots and a pull request. If a
lite plan turns out bigger than it looked, the coding agent stops with an
open question and the coordinator rewrites it as a full plan.

## Pull request format

The owner approves from the pull request, often on a phone, so it must be
judgeable without opening Xcode:

```markdown
## What changes for the user
One or two sentences, from the plan's goal.

## Screenshots
One per changed screen, with a short caption, embedded from
`plans/NNN-short-name/` on the branch. More only where a state looks different.

## Checks
Build, Release build, tests (counts, where they ran and on which commit),
accessibility: one line each, from the response.

## Decisions made
Technical choices the coordinator or agent made, one line each. Anything
the owner must decide goes in the chat, not here.

Plan: `plans/NNN-short-name.md` · Response: `plans/NNN-short-name.response.md`
```

## Plan format

```markdown
# NNN — <Title in plain words>

## Goal
What the user will see or get when this is done. Two or three sentences.

## Milestone
The `ROADMAP.md` milestone this plan belongs to, and the `SCREENS.md` states
it builds or changes (by ID). Omit if the app has neither file. A plan that
builds a screen names its mockup in `design/`.

## Why
The report, bug or decision behind it, with its cause if known.

## Prerequisites (owner, before implementing)   <- only if needed
Anything the owner must do first (accounts, keys, settings).

## Scope
Which targets are touched, and which are not.

### 1. `Path/To/File.swift`
Exactly what changes. Name types, properties, functions. Code snippets for
anything where wording or signatures matter.

### 2. `Path/To/NewFile.swift` (new)
...

## Must not change
Files, behaviours, public APIs and fixtures that stay as they are.

## Acceptance criteria
Numbered, each checkable on a simulator or by a test:
1. With <launch argument / state>, <action> shows <result> (state `S1-content`).

## Tests
Tests to add or update, by name and what each asserts.

## To check on the phone
What only a real device can show (camera, notifications, sounds, widgets,
performance). The owner checks these on the TestFlight build.
```

## Rules for the coding agent

Follow these whenever you implement a plan.

1. **Read first.** Read the plan in full, then `ARCHITECTURE.md`,
   `DESIGN.md` (and the plan's mockup) if the plan touches UI, and `SPEC.md`
   if the plan touches core behaviour. Views use the style guide in
   `Style/`; add to it rather than styling one view by hand. Then check
   `git status`: if anything is left over that the plan didn't create, stop
   and say so.
   Post a short numbered list of your steps, then one progress line per
   finished step (`CLAUDE.md`).
2. **Do only what the plan says.** No drive-by refactors, renames, formatting
   sweeps or extra features. If you notice something worth changing, list it
   under *Suggestions* in your response instead.
3. **Ambiguity stops you.** If the plan is unclear, contradicts the code, or
   would break something, do not guess. Implement what is unambiguous, stop,
   and explain the problem under *Open questions*.
4. **The core is protected.** If the app has a core package, do not modify anything under `<CorePackage>/`
   (including its tests and fixtures) unless the plan explicitly says so.
   Never edit `Fixtures/` or any `*expected.json` to make a test pass.
5. **Plans are read-only.** Never edit a plan file. Write only the response
   file for the plan you implemented.
6. **Verify before reporting.** All of these are required. Use Xcode's
   tools (see "Tools on the Mac" below).
   - **Build** the `<Scheme>` scheme for an iPhone simulator. Read the build
     log and list every warning in files you changed, or "none".
   - **Release build:** `scripts/test.sh release` (and
     `scripts/test.sh --mac release` for a Mac app). It must succeed.
   - **Core tests** (only if the app has a core package):
     `scripts/test.sh core`. All pass.
   - **App tests:** only through `scripts/test.sh` (never Xcode's
     `RunAllTests`/`RunSomeTests`). Build once with `scripts/test.sh build`,
     and while working run only the suites you touch
     (`scripts/test.sh Suite1 Suite2`). At the end, on the finished code, run
     the whole unit plan once (`scripts/test.sh`; `--mac` too for a Mac app):
     nothing re-runs it before the merge. The full UI plan only on the owner's
     word. All pass.
     If the plan changes app logic (view models, formatting, rules), add or
     update tests.
   - **Simulator checks:** on the simulator that `scripts/test.sh` names
     (`SIMULATOR`) and no other, launch the app, carry out **every** acceptance
     criterion and say how each went, and take one screenshot per changed
     screen. Use the
     `-FixtureData` launch argument (fake data, no network) for anything that
     needs content on screen. Save screenshots as
     `plans/NNN-short-name/NN-what-it-shows.png` and link them.
   - **Accessibility checks:** look at every screen the plan touches at the
     largest accessibility text size and in Dark Mode (a screenshot only if
     something is wrong), and confirm every control without visible text has an accessibility
     label. List any problem found.
   - **Strings:** every new user-facing string is in `Localizable.xcstrings`.
   - A check may be skipped only if it is impossible (say exactly why), and
     then the status is **Blocked**, not "Partially done". "I didn't run it"
     is not a reason.
7. **Git only through `scripts/mac-git.sh`.** Commit and push the plan's own
   branch with it, twice: when the code builds and the suites you touched pass,
   and at the end with the response and screenshots ("Git on the Mac"). This is
   part of the task and needs no confirmation. Plain `git add`, commit, push,
   stash, reset, checkout and switch are denied so that the script's limits
   always apply. Never `main`, never forced, never another branch. The
   coordinator reviews and opens the pull request.
8. **No secrets.** Never write tokens, keys, values from `.env`, or real
   personal data into code, plans, responses, screenshots or logs.
9. **Don't touch versions or product docs.** Leave `MARKETING_VERSION`,
   `CURRENT_PROJECT_VERSION`, `PRODUCT.md`, `SCREENS.md`, `ROADMAP.md`,
   `DESIGN.md`,
   `RELEASE.md` and `CHANGELOG.md` alone unless the plan says otherwise.
10. **Never wait for a person.** Nobody is at the Mac. Don't ask for a
   confirmation of anything your instructions already include. If a step is
   refused, run that command once more, alone and exactly as written here. If it
   is refused again, or needs an answer or a click, go on with what doesn't
   depend on it, then end with a report that quotes the full message. The
   coordinator has another way. Don't look for a way around a refusal yourself.

## Tools on the Mac

The coding agent runs in Claude Code with Xcode's MCP server (`mcp__xcode__*`
tools). Xcode must have the project open, so start with `XcodeOpenWorkspace`
on the `.xcodeproj` (the first time for an app, the owner clicks Allow).

- **Build and issues:** `BuildProject`, then `GetBuildLog` and
  `XcodeListNavigatorIssues` for warnings.
- **Release build:** `scripts/test.sh release`, not a bare `xcodebuild`, so it
  waits its turn with the other apps.
- **Tests:** `scripts/test.sh` only (it pins the simulator), and
  `scripts/test.sh core` for the core package, if there is one.
  Never `RunSomeTests` / `RunAllTests`: they use the active destination,
  which can be the owner's phone; `.claude/settings.json` blocks them.
- **Previews:** `RenderPreview` to check a SwiftUI view quickly. A preview is
  not acceptance evidence; screenshots come from the running app.
- **One simulator:** only the one named in `scripts/test.sh` (below:
  `iPhone 18 Pro`). Never create, clone, erase or delete one (`.claude/settings.json`
  denies it): a new one makes the Claude app ask the owner for access, and the
  other apps' data is on the shared ones. Give simctl the name, not `booted`,
  because another app's simulator can be running too.
- **Simulator screenshots:** build with `xcodebuild ... -derivedDataPath
  build/` for the simulator, then `xcrun simctl boot "iPhone 18 Pro"`, `install`,
  `launch "iPhone 18 Pro" <bundle id> -FixtureData`, and `xcrun simctl io
  "iPhone 18 Pro" screenshot plans/NNN-short-name/NN-what-it-shows.png`.
- **Accessibility checks:** `xcrun simctl ui "iPhone 18 Pro" content_size
  accessibility-extra-extra-extra-large` and `xcrun simctl ui "iPhone 18 Pro"
  appearance dark`; reset both afterwards.
- **A stuck simulator** ("Too many open files", doesn't start, doesn't answer):
  `scripts/test.sh` restarts it and repeats the run by itself, once. For
  anything else, run `scripts/test.sh restart-simulator`. Neither needs a
  question: both wait until no other app is building or testing, and a restart
  deletes nothing. If your app is gone from the screen because another app
  restarted the simulator, launch it again. Still stuck after one restart: the
  Mac isn't available for this step.
- **Apple docs:** `DocumentationSearch` before guessing at an API.

`.claude/settings.json` pre-approves these so the session runs without
prompts (all of Xcode's MCP tools), and blocks git writes, Xcode's test
tools (a deny rule wins over the allow) and edits to the scripts and
settings. Run a script as a command of its own, from the repository's root and
written as in this file: `scripts/test.sh build`. The approval doesn't match
`cd ... && scripts/...`, `bash scripts/...`, a full path, or a command with a
heredoc or `$(...)` in it. Create the message file for a commit with the Write
tool. If the Xcode tools are missing or refused, say so in the
response and fall back to `xcodebuild`; don't skip the check.

## Git on the Mac

The coordinator's threads reach the Mac through folder tools that can't
delete files without asking the owner again in every thread, and a branch
switch, merge or commit deletes files and git's lock files. The Mac may not
reach GitHub either. So every git write on the Mac goes through
`scripts/mac-git.sh`, run by the Remote Control agent (Claude Code running
on the Mac itself, which can delete), pre-approved in
`.claude/settings.json` and by the owner in the Mac's own settings
(`scripts/mac-setup.sh`). It is the approved way to commit and push, and the
only one. Threads never run git writes with their folder
tools and never ask for delete permission; reads (`git --no-optional-locks
status`, `git diff`, `git log`) are fine. The script and its allow rule must
be on `main` before the first plan runs: the Remote Control agent refuses
to run an unapproved script that writes to git.

| Command | What it does |
|---|---|
| `scripts/mac-git.sh status` | Branch, head, clean or not, whether origin is reachable, files in `.sync/`. |
| `scripts/mac-git.sh sync <branch> [.sync/x.bundle]` | Clean tree only: fetches `main`, `plan/...` or `claude/...` from origin, or from the bundle, switches to it and fast-forwards. Deletes the bundle. If a cloud thread already pushed exactly the Mac's uncommitted changes to the current branch, it accepts them instead of refusing. |
| `scripts/mac-git.sh start <plan/branch>` | Plan 001 only: on `main`, with the new Xcode project still untracked, creates the plan branch and carries the untracked files over. Refuses if tracked files changed or the branch exists. |
| `scripts/mac-git.sh commit <branch> .sync/msg.txt <path>...` | Commits those paths as the owner and writes `.sync/out.bundle` of the new commits. |
| `scripts/mac-git.sh push <branch>` | Pushes the current `plan/...` or `claude/...` branch to origin, right after `commit`. Never `main`, never forced. If the Mac can't reach GitHub, use the bundle instead. |
| `scripts/mac-git.sh clean` | Empties `.sync/`. |

A plan's branch is `plan/NNN-name`. A cloud thread that can push only
`claude/...` branches uses its own instead; the script treats both the same.

`.sync/` is git-ignored. The thread makes bundles in its cloud clone with
`git bundle create .sync/x.bundle <base>..<local-branch>` (a local branch
name, not `origin/x`), puts them and commit messages there with
`device_commit_files`, and takes `.sync/out.bundle` back with
`device_stage_files`, then pushes from its cloud clone.

The loop with it:
- **Plan 001:** the owner creates the Xcode project on `main`, so `sync`
  would refuse the untracked files. Run `start plan/001-project-setup`,
  then `commit` with the project's paths. The thread fetches
  `.sync/out.bundle` into its cloud clone, adds the plan file (and the
  filled-in script names) on top, pushes, and the Mac runs
  `sync plan/001-project-setup` to fast-forward before the coding agent
  starts.
- **Start of a plan:** the Remote Control session's instructions begin
  with "Run `scripts/mac-git.sh sync plan/NNN-name [.sync/NNN.bundle]`; if
  it fails, stop and report its output", then the prompt below.
- **During the plan:** the coding agent writes `.sync/msg.txt`, then runs
  `commit` with the plan's paths and `push`, as two separate commands: once when
  the code builds and its suites pass, once at the end. If origin isn't
  reachable, the thread stages `.sync/out.bundle` and pushes it.
- **After the merge:** the next Mac session (usually the TestFlight upload,
  which does it itself) runs `sync main`, so the Mac is left on a clean, current
  `main`. If the Mac is away, this waits for its next session; nothing else
  does. Never leave the Mac and origin diverged.
- **If `commit` or `push` is refused** twice, the thread copies the changed
  files from the Mac with its folder tools, commits and pushes them from its
  cloud clone, and goes on. The Mac's next `sync` of that branch accepts the
  same changes. Send the full refusal text to the hub project.

## TestFlight builds

Builds come from the owner's Mac. The coordinator uploads after a merge that
changes the app, without asking, and then tells the owner to update the phone
and what to check. If more plans are about to merge the same day, one upload
after the last is enough. Docs-only merges get none. App Store release still
needs the owner. Merge only what the testers may have, and if a build needs a
server change, that is deployed first.

- When no plan's agent is running in this app and the tree is clean, start a
  short Remote Control session: "Run `scripts/testflight.sh` (or with
  `.sync/main.bundle` if origin isn't reachable) in the background, check its
  output every 60 s, and report its last lines. If the command is refused, run
  it once more, alone and exactly as written. If it is refused again, or fails,
  stop and report its output. The owner's standing instruction is to upload
  without asking."
- Upload through Xcode Cloud (next section) when the Mac has refused the upload
  twice, when the session has been silent or waiting for an answer for 15
  minutes, or straight away when the script ends with exit 69 (this Mac can't
  sign or upload now). One refusal isn't enough. Don't ask the owner to
  unlock the Mac or to type anything. A refusal means that the Mac's one-time
  setup is missing (the template's `SETUP.md`, "Once per Mac", step 4): mention
  that in the same message as the finished build. If the app doesn't build
  (exit 1 with compile errors), Xcode Cloud can't help: that is a fix plan.
- It syncs a clean `main`, archives the Release build for each of the app's
  platforms, uploads it with the Apple account signed in to Xcode, and deletes
  the archive. `--no-upload` is a dry run; `--only macOS` retries one platform.
- **One app at a time.** The owner's apps share one Mac, and two apps' tests at
  once use up its memory. `scripts/test.sh` and `scripts/testflight.sh` wait for
  each other across all the apps (`scripts/mac-lock.sh`), so run heavy work only
  through them. Jobs run in the order they
  arrived. "Waiting for ..." is normal; exit 75 means it gave up after an
  hour, and then the Mac counts as not available.
- **Build numbers** are `N.M`: N is the last build that Xcode Cloud started
  (`scripts/cloud-build-number`), and M is a clock that always grows. Every Mac
  build is above all earlier ones and below Xcode Cloud's next one.
- The coding agent never runs it while implementing a plan.

## When the Mac isn't available

Xcode Cloud is the backup, and moving to it is the coordinator's own decision:
never ask the owner first, and never ask them to unlock, wake or restart the
Mac. Tell them afterwards, in one line. Its 25 free hours a month are for all
the owner's apps together, so nothing starts it on its own: no pull request, no
merge.

**The Mac counts as not available when:**

| What happens | How long to wait |
|---|---|
| Remote Control can't reach it: offline, asleep, app closed | Try again once after 10 minutes. |
| A session shows nothing new. "mac-lock: waiting" is something new. | 15 minutes. |
| A session waits for an approval, an answer or a click | 15 minutes. |
| The Mac refuses a commit, a push or an upload | Try once more. After the second refusal, no wait. |
| `scripts/testflight.sh` ends with exit 69: locked, Apple account, network, disk | No wait. |
| A script ends with exit 75: an hour in the queue for the Mac | No more wait. |
| Xcode, signing, the disk or the simulator (after one restart) is broken | No wait. |

Then stop the Mac session, so that the two don't do the same work, and go on
with the table below. Failing tests or code that doesn't build are never a
reason: those get a fix plan. The next step tries the Mac first again.

| Step | Without the Mac |
|---|---|
| Plan, review, pull request, merge, changelog, release notes | Always in the cloud. |
| Write the code | Not started on the Mac yet: the thread implements the plan in its cloud clone. Started: go on from the last push. |
| Tests and build | Push the commit to `cloud-check/<short name>`. |
| Commit and push of work on the Mac | If the Mac is awake, copy the files with the folder tools and push from the cloud clone. If it is off, **no way**: wait for it, look again after 1, 3 and 8 hours, and tell the owner once. That is why the agent pushes early. |
| Upload to TestFlight | Push `main` to `cloud-upload/main`. |
| Screenshots, simulator and accessibility checks | **No way.** Say so in the pull request, merge on green tests, name those screens in the TestFlight note, and do the checks in the next Mac session. |
| Full UI plan, tests that can't pass in Xcode Cloud ("This app") | **No way.** They wait for the Mac. |

- **Tests:** from the cloud clone, push the commit to test to a branch named
  `cloud-check/<short name>`. The "Pull Requests" workflow tests it, and its
  check shows on the pull request, because it is the same commit.
- **TestFlight:** push `main`'s commit to `cloud-upload/main`, always the same
  branch (`git push origin origin/main:refs/heads/cloud-upload/main`). The
  "TestFlight" workflow archives and uploads it. To upload the same commit
  again, use the workflow's Manual Start.
- **Save the hours.** Test once, when the plan is finished, not while working.
  One upload after the last merge of the day's plans. After three red
  `cloud-check` runs for one plan, stop and wait for the Mac.
- **Leave the `cloud-...` branches there.** They start nothing until someone
  pushes to them, and Claude can't delete remote branches, so don't ask the
  owner to.
- **Record the build number.** Xcode Cloud adds 1 for every build it starts,
  tests included. So for every push to a `cloud-...` branch or Manual Start that
  started a build, add 1 to `scripts/cloud-build-number`, in a docs-only pull
  request after the upload and before the next upload from the Mac. Nobody has
  to look the number up. If App Store Connect refuses a Mac upload as too low,
  add 1 more and try again.
- **Reading the result:** the check on the commit shows it. An archive action
  can stay "in progress" until Apple has processed the build, up to 40 minutes.
  That wait doesn't count toward the free hours (a 42-minute upload used 4).
  Actual use is in App Store Connect > Users and Access > Xcode Cloud.
- **If the hours are used up,** no check appears within 15 minutes of the push.
  Tell the owner, and wait for the Mac; never buy hours without the owner's
  word.

## Response file format

Write `plans/NNN-short-name.response.md` with exactly these sections, then
give the same content as your final report:

```markdown
# Response to NNN-short-name

## Status
Done | Partially done | Blocked — one line on why.

## Changes
- `path/to/File.swift` — what changed and why (one line per file).

## Deviations from the plan
Anything done differently from the plan, and why. "None" if none.

## Verification
- Build: succeeded / failed on <simulator>. Warnings in changed files: none / list.
- Release build: succeeded / failed.
- Core tests: N passed, N failed (name any failures), or "no core package".
- App tests, whole unit plan on the finished code: N passed, N failed (name
  any failures; list tests added). On the Mac too, if the app has a Mac version.
- Simulator checks (<simulator name>):
  1. <criterion> — pass / fail
  2. ...
- Screenshots, one per changed screen: [<screen>](NNN-short-name/01-....png)
- Accessibility: largest text size and Dark Mode checked per screen;
  missing labels or layout problems: none / list.
- Strings: all new user-facing strings in the String Catalog: yes / list.

## To check on the phone
Numbered, what only a real device shows. "None" if none.

## Open questions
Anything that needs a decision before this can be called done, each with
your recommendation. "None" if none.

## Suggestions
Optional: things noticed but deliberately not changed.
```

## Prompt for the coding agent

The coordinator starts a Remote Control session on the owner's Mac, in the
app's folder, with this prompt for each plan, with the real plan name in it. If
Remote Control isn't available, see "When the Mac isn't available"; the owner
never has to paste anything.

> Implement `plans/NNN-short-name.md`. Follow `plans/README.md` exactly: read
> the plan, ARCHITECTURE.md, DESIGN.md, SPEC.md (if present) and the
> SCREENS.md states the plan names first; do only what the plan says, and if anything is unclear or
> contradicts the code, implement what is unambiguous and stop with Open
> questions. Show your step plan and progress lines. Open the project in
> Xcode with `XcodeOpenWorkspace` and use Xcode's tools as described under
> "Tools on the Mac", but run tests only through `scripts/test.sh`. Run every verification
> step on the simulator that `scripts/test.sh` names and save one screenshot per changed screen into
> `plans/NNN-short-name/`. When done, write
> `plans/NNN-short-name.response.md` in the format from `plans/README.md`.
> Commit and push this branch, `plan/NNN-short-name`, with
> `scripts/mac-git.sh commit plan/NNN-short-name .sync/msg.txt <paths>` and
> `scripts/mac-git.sh push plan/NNN-short-name`: once when the code builds and
> your suites pass, before the long runs, and once at the end. That is part of
> this task and approved; use no other git writes. Nobody is at the Mac: never
> wait for a confirmation or an answer. If a step is refused or stuck, follow
> rule 10 in `plans/README.md`. Give the response's text as your final report.
