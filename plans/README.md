# Plans — how changes are made in this repo

Changes are planned in one place and implemented in another. Every plan and
every implementation report lives in this folder, so the history of *why* the
code looks the way it does stays next to the code.

## The loop

The owner directs with a few commands (`DRIVING.md`); the coordinator runs
this loop.

0. **Before the first plan.** `PRODUCT.md` is agreed with the owner, then
   `SCREENS.md` and `ROADMAP.md` if the app needs them (see "Small apps"
   below), then `ARCHITECTURE.md` (and `SPEC.md` if the app has core logic).
1. **Plan.** On the Mac, the coordinator starts a branch
   `plan/NNN-short-name` from an up-to-date `main`, writes
   `plans/NNN-short-name.md` (three-digit number, kebab-case name), commits
   and pushes it.
2. **Implement.** The coordinator starts the coding agent on the Mac: a
   Claude Code session through Remote Control, in the app's folder, with the
   prompt at the end of this file. It implements one plan, on that branch,
   which is already checked out. The owner pastes nothing.
3. **Report.** The coding agent writes `plans/NNN-short-name.response.md` and
   ends its session with the same text as its final report, which reaches the
   coordinator. The coordinator then stops the session and reviews.
4. **Review.** The coordinator checks the response *and the uncommitted diff*
   against the plan, `SCREENS.md`, tests and `SPEC.md`, and looks at every
   screenshot. Good: commit on the branch (screenshots included), add a
   `CHANGELOG.md` line if the user sees a change, push, and open a pull
   request in the format below. Not good: a follow-up plan, either a lettered revision
   (`NNNb-...`) on the same branch for a fix to the same plan, or the next
   number for new work.
5. **Merge.** Xcode Cloud builds and tests the pull request. A failure
   becomes a fix plan on the same branch. The owner merges when it's green
   (the coordinator merges if the owner has said "merge when green"). The Mac
   then switches back to `main` and pulls, and the coordinator updates
   `ROADMAP.md` and project memory.

## Small apps

For an app with one or two screens, `PRODUCT.md` can be five lines, and
`SCREENS.md` and `ROADMAP.md` can be deleted: plans then list screen states
in their acceptance criteria, and `PRODUCT.md`'s must-haves are the roadmap.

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
One per acceptance criterion, captioned with the criterion, embedded from
`plans/NNN-short-name/` on the branch. Largest-text and Dark Mode shots
underneath, grouped by screen.

## Checks
Build, Release build, tests, accessibility: one line each, from the response.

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
it builds or changes (by ID). Omit if the app has neither file.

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
```

## Rules for the coding agent

Follow these whenever you implement a plan.

1. **Read first.** Read the plan in full, then `ARCHITECTURE.md`, and
   `SPEC.md` if the plan touches core behaviour.
2. **Do only what the plan says.** No drive-by refactors, renames, formatting
   sweeps or extra features. If you notice something worth changing, list it
   under *Suggestions* in your response instead.
3. **Ambiguity stops you.** If the plan is unclear, contradicts the code, or
   would break something, do not guess. Implement what is unambiguous, stop,
   and explain the problem under *Open questions*.
4. **The core is protected.** Do not modify anything under `<CorePackage>/`
   (including its tests and fixtures) unless the plan explicitly says so.
   Never edit `Fixtures/` or any `*expected.json` to make a test pass.
5. **Plans are read-only.** Never edit a plan file. Write only the response
   file for the plan you implemented.
6. **Verify before reporting.** All of these are required. Use Xcode's
   tools (see "Tools on the Mac" below).
   - **Build** the `<Scheme>` scheme for an iPhone simulator. Read the build
     log and list every warning in files you changed, or "none".
   - **Release build:** also build `<Scheme>` with the Release configuration
     for an iPhone simulator. It must succeed.
   - **Core tests:** `swift test --package-path <CorePackage>`. All pass.
   - **App tests:** run the `<TestTarget>` target. All pass. If the plan
     changes app logic (view models, formatting, rules), add or update tests.
   - **Simulator checks:** on a named iPhone simulator (the newest installed;
     name it in the response), launch the app, carry out **every** acceptance
     criterion, and take a screenshot as evidence for each. Use the
     `-FixtureData` launch argument (fake data, no network) for anything that
     needs content on screen. Save screenshots as
     `plans/NNN-short-name/NN-what-it-shows.png` and link them.
   - **Accessibility checks:** for every screen the plan touches, one
     screenshot at the largest accessibility text size and one in Dark Mode,
     and confirm every control without visible text has an accessibility
     label. List any problem found.
   - **Strings:** every new user-facing string is in `Localizable.xcstrings`.
   - A check may be skipped only if it is impossible (say exactly why), and
     then the status is **Blocked**, not "Partially done". "I didn't run it"
     is not a reason.
7. **Never commit, push or switch branches.** Leave changes in the working
   tree of the branch you were given. The coordinator reviews, commits, pushes
   and opens the pull request.
8. **No secrets.** Never write tokens, keys, values from `.env`, or real
   personal data into code, plans, responses, screenshots or logs.
9. **Don't touch versions or product docs.** Leave `MARKETING_VERSION`,
   `CURRENT_PROJECT_VERSION`, `PRODUCT.md`, `SCREENS.md`, `ROADMAP.md`,
   `RELEASE.md` and `CHANGELOG.md` alone unless the plan says otherwise.

## Tools on the Mac

The coding agent runs in Claude Code with Xcode's MCP server (`mcp__xcode__*`
tools). Xcode must have the project open, so start with `XcodeOpenWorkspace`
on the `.xcodeproj` (the first time for an app, the owner clicks Allow).

- **Build and issues:** `BuildProject`, then `GetBuildLog` and
  `XcodeListNavigatorIssues` for warnings.
- **Release build:** `xcodebuild -scheme <Scheme> -configuration Release
  -destination 'platform=iOS Simulator,name=<simulator>' build`.
- **Tests:** `RunSomeTests` / `RunAllTests` for `<TestTarget>`;
  `swift test --package-path <CorePackage>` for the core.
- **Previews:** `RenderPreview` to check a SwiftUI view quickly. A preview is
  not acceptance evidence; screenshots come from the running app.
- **Simulator screenshots:** build with `xcodebuild ... -derivedDataPath
  build/` for the simulator, then `xcrun simctl boot`, `install`,
  `launch <bundle id> -FixtureData`, and `xcrun simctl io booted screenshot
  plans/NNN-short-name/NN-what-it-shows.png`.
- **Accessibility screenshots:** `xcrun simctl ui booted content_size
  accessibility-extra-extra-extra-large` and `xcrun simctl ui booted
  appearance dark`; reset both afterwards.
- **Apple docs:** `DocumentationSearch` before guessing at an API.

`.claude/settings.json` pre-approves these so the session runs without
prompts. If the Xcode tools are missing or refused, say so in the response
and fall back to `xcodebuild`; don't skip the check.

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
- Core tests: N passed, N failed (name any failures).
- App tests: N passed, N failed (name any failures; list tests added).
- Simulator checks (<simulator name>):
  1. <criterion> — pass / fail — [screenshot](NNN-short-name/01-....png)
  2. ...
- Accessibility: largest text size and Dark Mode screenshots per screen;
  missing labels or layout problems: none / list.
- Strings: all new user-facing strings in the String Catalog: yes / list.

## Open questions
Anything that needs a decision before this can be called done. "None" if none.

## Suggestions
Optional: things noticed but deliberately not changed.
```

## Prompt for the coding agent

The coordinator starts a Remote Control session on the owner's Mac, in the
app's folder, with this prompt for each plan. If Remote Control isn't
available, it gives the owner the same prompt to paste into Xcode's agent.

> Implement `plans/NNN-short-name.md`. Follow `plans/README.md` exactly: read
> the plan, ARCHITECTURE.md, SPEC.md and the SCREENS.md states the plan names
> first; do only what the plan says, and if anything is unclear or
> contradicts the code, implement what is unambiguous and stop with Open
> questions. Open the project in Xcode with `XcodeOpenWorkspace` and use
> Xcode's tools as described under "Tools on the Mac". Run every verification
> step and screenshot every acceptance criterion on a named simulator into
> `plans/NNN-short-name/`. Do not commit, push or switch branches. When done,
> write `plans/NNN-short-name.response.md` in the format from
> `plans/README.md` and give the same text as your final report.
