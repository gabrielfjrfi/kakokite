# Plans — how changes are made in this repo

Changes are planned in one place and implemented in another. Every plan and
every implementation report lives in this folder, so the history of *why* the
code looks the way it does stays next to the code.

**Process version: 2026-12-30.4** (from `gabrielfjrfi/ios-app-template`). The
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
   coding agent at a time: the Mac has one checkout.
3. **Report.** The coding agent writes `plans/NNN-short-name.response.md` and
   ends its session with the same text as its final report, which reaches the
   coordinator. The coordinator then stops the session and reviews.
4. **Review.** The coordinator checks the response *and the uncommitted diff*
   against the plan, `SCREENS.md`, `DESIGN.md`, tests and `SPEC.md` (if
   any), and looks at every
   screenshot. Good: commit on the branch by path through
   `scripts/mac-git.sh commit` (screenshots included), add a `CHANGELOG.md`
   line if the user sees a change, push (`scripts/mac-git.sh push`, or from the
   cloud clone), and open a pull request in the format below. Not good: a follow-up plan, either a lettered revision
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
   `main` from the Mac without asking (see "TestFlight builds").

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
   - **Simulator checks:** on a named iPhone simulator (the newest installed;
     name it in the response), launch the app, carry out **every** acceptance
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
7. **Never commit, push or switch branches.** No `git add`, commit, stash,
   reset or checkout. Leave changes in the working tree of the branch you
   were given; the coordinator reviews, commits, pushes and opens the pull
   request. The one exception is `scripts/mac-git.sh`, and only the exact
   commands the coordinator's instructions give you.
8. **No secrets.** Never write tokens, keys, values from `.env`, or real
   personal data into code, plans, responses, screenshots or logs.
9. **Don't touch versions or product docs.** Leave `MARKETING_VERSION`,
   `CURRENT_PROJECT_VERSION`, `PRODUCT.md`, `SCREENS.md`, `ROADMAP.md`,
   `DESIGN.md`,
   `RELEASE.md` and `CHANGELOG.md` alone unless the plan says otherwise.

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
- **Simulator screenshots:** build with `xcodebuild ... -derivedDataPath
  build/` for the simulator, then `xcrun simctl boot`, `install`,
  `launch <bundle id> -FixtureData`, and `xcrun simctl io booted screenshot
  plans/NNN-short-name/NN-what-it-shows.png`.
- **Accessibility checks:** `xcrun simctl ui booted content_size
  accessibility-extra-extra-extra-large` and `xcrun simctl ui booted
  appearance dark`; reset both afterwards.
- **Apple docs:** `DocumentationSearch` before guessing at an API.

`.claude/settings.json` pre-approves these so the session runs without
prompts (all of Xcode's MCP tools), and blocks git writes, Xcode's test
tools (a deny rule wins over the allow) and edits to the scripts and
settings. If the Xcode tools are missing or refused, say so in the
response and fall back to `xcodebuild`; don't skip the check.

## Git on the Mac

The coordinator's threads reach the Mac through folder tools that can't
delete files without asking the owner again in every thread, and a branch
switch, merge or commit deletes files and git's lock files. The Mac may not
reach GitHub either. So every git write on the Mac goes through
`scripts/mac-git.sh`, run by the Remote Control agent (Claude Code running
on the Mac itself, which can delete), pre-approved in
`.claude/settings.json`. Threads never run git writes with their folder
tools and never ask for delete permission; reads (`git --no-optional-locks
status`, `git diff`, `git log`) are fine. The script and its allow rule must
be on `main` before the first plan runs: the Remote Control agent refuses
to run an unapproved script that writes to git.

| Command | What it does |
|---|---|
| `scripts/mac-git.sh status` | Branch, head, clean or not, whether origin is reachable, files in `.sync/`. |
| `scripts/mac-git.sh sync <branch> [.sync/x.bundle]` | Clean tree only: fetches `main`, `plan/...` or `claude/...` from origin, or from the bundle, switches to it and fast-forwards. Deletes the bundle. |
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
- **After the review:** in the same session if it is still running,
  otherwise a short new one: `commit`, then `push` (or the thread stages the
  bundle and pushes it), and the thread opens the pull request; then `sync main` (with a bundle of
  `main` if origin isn't reachable) and `clean`, so the Mac is left on a
  clean, current `main`. Then stop the session. Never leave the Mac and
  origin diverged.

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
  output every 60 s, and report its last lines. If it fails, stop and report
  its output."
- If the Mac session refuses the upload, its permission check wants the owner's
  own words: ask them once to type "Upload it", and don't work around it. See
  `SETUP.md`, "Once per Mac", step 4.
- It syncs a clean `main`, archives the Release build for each of the app's
  platforms, uploads it with the Apple account signed in to Xcode, and deletes
  the archive. `--no-upload` is a dry run; `--only macOS` retries one platform.
- **One app at a time.** The owner's apps share one Mac, and two apps' tests at
  once use up its memory. `scripts/test.sh` and `scripts/testflight.sh` wait for
  each other across all the apps (`scripts/mac-lock.sh`), so run heavy work only
  through them. Jobs run in the order they
  arrived. "Waiting for ..." is normal; exit 75 means it gave up after an
  hour, so try again later.
- **Build numbers** are `N.M`: N is the last build that Xcode Cloud uploaded
  (`scripts/cloud-build-number`), and M is a clock that always grows. Every Mac
  build is above all earlier ones and below Xcode Cloud's next one.
- The coding agent never runs it while implementing a plan.

## When the Mac isn't available

Xcode Cloud is the backup. It has 25 free hours a month for all the owner's
apps together, so nothing starts it on its own: no pull request, no merge.

- **When:** Remote Control can't reach the Mac and the work can't wait, or the
  Mac itself is the problem (disk full, signing, Xcode broken). Never because
  tests failed, and never to skip the queue. If it can wait until the Mac is
  back, wait.
- **Tests:** from the cloud clone, push the commit to test to a branch named
  `cloud-check/<short name>`. The "Pull Requests" workflow tests it, and its
  check shows on the pull request, because it is the same commit.
- **TestFlight:** push `main`'s commit to `cloud-upload/main`, always the same
  branch (`git push origin origin/main:refs/heads/cloud-upload/main`). The
  "TestFlight" workflow archives and uploads it. To upload the same commit
  again, use the workflow's Manual Start.
- **Leave the `cloud-...` branches there.** They start nothing until someone
  pushes to them, and Claude can't delete remote branches, so don't ask the
  owner to.
- **After an upload,** put its build number (TestFlight or the workflow shows
  it) in `scripts/cloud-build-number` through a pull request, before the next
  upload from the Mac. If this is forgotten, App Store Connect refuses the next Mac upload as too low; nothing
  else breaks.
- **Reading the result:** an archive action stays "in progress" until Apple has
  processed the build, which can take 40 minutes. The upload itself is done
  long before. Actual use is in App Store Connect > Users and Access > Xcode
  Cloud.
- **If the hours are used up,** Xcode Cloud doesn't build. Wait for the Mac;
  never buy hours without the owner's word.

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
app's folder, with this prompt for each plan. If Remote Control isn't
available, it gives the owner the same prompt to paste into Xcode's agent.

> Implement `plans/NNN-short-name.md`. Follow `plans/README.md` exactly: read
> the plan, ARCHITECTURE.md, DESIGN.md, SPEC.md (if present) and the
> SCREENS.md states the plan names first; do only what the plan says, and if anything is unclear or
> contradicts the code, implement what is unambiguous and stop with Open
> questions. Show your step plan and progress lines. Open the project in
> Xcode with `XcodeOpenWorkspace` and use Xcode's tools as described under
> "Tools on the Mac", but run tests only through `scripts/test.sh`. Run every verification
> step on a named simulator and save one screenshot per changed screen into
> `plans/NNN-short-name/`. Do not commit, push or switch branches. When done,
> write `plans/NNN-short-name.response.md` in the format from
> `plans/README.md` and give the same text as your final report.
