# Setting up a new app from this template

You do the parts only you can do (GitHub, Xcode, Apple accounts); the
coordinator does the rest. Day-to-day driving is in `DRIVING.md`.

## Once per Mac

The coding agent is Claude Code running on your Mac, started by the
coordinator through Remote Control and using Xcode's own tools (build, tests,
previews) through Xcode's MCP server. Set this up once:

1. Xcode > Settings > Intelligence > Model Context Protocol: set "Allow
   External Agents to Use Xcode Tools" to Always.
2. Install Claude Code and sign in, then in Terminal:
   `claude mcp add -s user --transport stdio xcode -- xcrun mcpbridge`.
   `claude mcp list` should show `xcode ... Connected`.
3. The first time the agent opens a project, Xcode asks you to approve Claude
   Code and its access to that project's folder: click Allow. Approving the
   agent is once; folder access is once per app.
4. Give Claude your standing permission for the routine steps: commit and push of
   `plan/...` and `claude/...` branches, tests, the simulator and TestFlight
   uploads. Without it a session on the Mac can refuse them or stop to ask, even
   if the repo's own settings and docs allow them. Only you can do this, in
   Terminal, in your copy of this template:

   ```
   cd ~/Xcode/ios-app-template && git pull --ff-only && scripts/mac-setup.sh
   ```

   It shows what it adds to `~/.claude/settings.json` and `~/.claude/CLAUDE.md`,
   and keeps a backup of both. It never allows pushing `main`, force-pushing or
   App Store releases. It also lists the app folders that Claude Code doesn't
   trust yet: run `claude` once in each of those and accept.

Remote Control folders are added per app (step 3 below): adding the parent
`~/Xcode` folder is not enough.

In the Claude desktop app, Settings > Claude Code, set "Keep computer awake for
Claude Code" to "While Remote Control is on". A Mac with its lid closed on battery
still sleeps, and a locked one may not be able to upload: Xcode Cloud then takes
over (`plans/README.md`, "When the Mac isn't available").

## Per app

1. On GitHub: "Use this template" > Create a new repository (private), named
   after the app.
2. Terminal: `cd ~/Xcode && git clone https://github.com/<you>/<NewApp>.git`
3. In Claude, create the project, paste the instructions below into it (fill
   in the first paragraph), and give it folder access to ~/Xcode/<NewApp>
   (git writes on the Mac go through `scripts/mac-git.sh`, so no delete
   permission is needed). Then in the Claude desktop app,
   Settings > Claude Code > Remote Control > Add folder, add
   `~/Xcode/<NewApp>` itself; the parent `~/Xcode` is not enough.
4. Say `new app: <your idea>`. The coordinator interviews you first, at most
   three questions a round, each with its recommended answer, and writes nothing until the idea is clear (one
   round is often enough). Then it writes `PRODUCT.md` (plus `SCREENS.md` and
   `ROADMAP.md` if the app needs them) for you to approve in one go, then
   mockups of the main screens and a draft app icon (`DESIGN.md`) for a
   second approval, which become the design plan.
   `ARCHITECTURE.md` is its own call; it keeps `SPEC.md` and a core package
   only if the app has real core logic.
5. Xcode: File > New > Project > iOS App. Pick your paid team and the final
   bundle ID. Keep the bundle ID and any App Group ID name-neutral (e.g.
   `com.you.coffee`, not the app's working title): the name may change
   before release, these IDs can't, and an App Group stays with the team
   that created it. Save it inside the cloned folder with "Create Git repository"
   unticked. Xcode makes a subfolder: in Finder, move its contents (the
   .xcodeproj and app folders) up into the cloned folder and delete the
   empty subfolder, so the .xcodeproj sits next to CLAUDE.md. Tell the
   coordinator the app, scheme and test target names.
6. The coordinator fills in the placeholders (including the names at the
   top of `scripts/test.sh` and `scripts/testflight.sh`, and the team ID),
   commits the project on branch
   `plan/001-project-setup` (on the Mac: `scripts/mac-git.sh start`, then
   `commit`; see "Git on the Mac" in `plans/README.md`) and starts the coding agent on your Mac. Be at
   the Mac to click Allow when Xcode asks about the new project's folder.
   From here it's the normal loop in `DRIVING.md`.
7. Once plan 001 is merged, set up Xcode Cloud (Xcode > Integrate > Create
   Workflow; 25 free compute hours a month with the developer program). This
   also creates the App Store Connect app record if it doesn't exist. Plan
   001 gives the app a placeholder icon, because uploads without one fail
   (ITMS-90022, ITMS-90713); the design plan replaces it.
   - **Team name check (once per Apple account):** your team name, as shown
     in the Apple Developer account, must have no accents or other
     non-ASCII letters, or every upload fails with ITMS-90035. If it has
     any, ask Apple Developer Support to rename the team, then revoke the
     old distribution certificates so new ones are made with the new name.
   - **GitHub access:** when Xcode Cloud asks to install its GitHub app,
     choose "Only select repositories" and pick this app's repository.
   - **Tester group:** in App Store Connect (not Xcode), open the app, then
     TestFlight > Internal Testing > +, create a group (e.g. "Me") and add
     yourself. Xcode Cloud can only pick a group that already exists there.
   - **Prove the Mac upload first:** run `scripts/testflight.sh` once. Until
     one upload like this works, Xcode Cloud's archives fail too.
   - **Backup workflows.** TestFlight builds and tests run on the Mac. Xcode
     Cloud only steps in when the Mac isn't available, because its 25 free
     hours a month are shared by all your apps. So neither workflow may start
     on pull requests or on `main`. Delete the default start condition and
     give each workflow one "Branch Changes" condition on custom branches, any
     file, plus a Manual Start:
     - **Pull Requests:** branches beginning with `cloud-check/`. Action: Test,
       scheme `<Scheme>`, one recent iPhone simulator (and a macOS test action
       for a Mac app). No archive, no post-actions.
     - **TestFlight:** branches beginning with `cloud-upload/`. Action:
       Archive, iOS (and macOS for a Mac app), prepared for App Store Connect.
       Post-action: TestFlight Internal Testing, with your group.
     Prove each one once: push `main` to `cloud-check/proof` and to
     `cloud-upload/main`. The branches can stay; they start nothing by
     themselves.
   - **Build numbers.** Mac builds are `N.M`, where N is the number in
     `scripts/cloud-build-number`. Xcode Cloud's own counter (Xcode Cloud >
     Settings > Build Number) must stay above N. New app: N is 1 and the
     counter is set to 2. App with earlier uploads: set the counter above the
     highest build ever uploaded, and N to the counter minus one.
   - **No required check on GitHub.** The tests run on the Mac, so a rule that
     waits for Xcode Cloud's check would block every pull request. (A private
     repo on a free plan can't have one anyway.)

## Project instructions (paste into the Claude project)


This project builds my iPhone app <AppName>
(github.com/<you>/<repo>; local copy on my Mac at ~/Xcode/<AppName>).
<One sentence on what the app does.>

I direct; you run the process. At the start of every conversation, read
DRIVING.md, plans/README.md and project memory from the repo's main branch,
and follow them. DRIVING.md lists the commands I use, what you do on your
own and what you ask me.

Rules for you:
- I decide product questions and approve steps that can't be undone or cost
  money (App Store, paid services, server deploys, new dependencies). You make technical decisions and note
  them in the pull request. At most three open questions for me at a time,
  each with your recommendation.
- Merge pull requests yourself once their tests pass; no need to ask me.
- TestFlight: after a merge that changes the app, upload main to internal
  testing yourself, then tell me to update my phone and what to check.
- Mac first: tests and uploads run on my Mac with scripts/test.sh and
  scripts/testflight.sh. Use Xcode Cloud only when my Mac isn't available
  (plans/README.md); its 25 free hours a month are shared by all my apps.
- New app: interview me first, at most three questions a round, each with
  your recommendation, and write no docs until the idea is clear. Then PRODUCT.md, then mockups and a
  draft app icon, each approved by me, then the design plan (DESIGN.md),
  before any feature plan. Every screen uses the in-code style guide.
- Everything reaches main through a pull request with passing tests and one
  screenshot per changed screen. Never force-push or rewrite history.
- Implementation: for each plan, start a Remote Control session on my Mac in
  ~/Xcode/<AppName> with the prompt in plans/README.md ("Prompt for the coding
  agent"). It uses Xcode's MCP tools and reports back; review as soon as it
  does, then stop the session so folder access returns.
- Take each plan all the way to TestFlight without me. If my Mac is offline,
  asleep, locked or waiting for a click, don't ask me: move to Xcode Cloud as
  plans/README.md says ("When the Mac isn't available") and tell me afterwards.
- Git mechanics: write plans and push from your cloud clone. On my Mac,
  every git write goes through scripts/mac-git.sh in the Remote Control
  session, which commits and pushes the plan's branch itself, with bundles in .sync/ ("Git on the Mac" in plans/README.md).
  Never leave my Mac and origin diverged after a review.
- Tests: only through scripts/test.sh on the simulator, never on a device,
  in tiers (touched suites while working, the whole unit plan before every
  merge, the full UI plan only when I ask, after I've checked the
  TestFlight build).
- Tests and fixtures are the contract: never edit expected-output fixtures to
  make tests pass. If behaviour should change, the plan says so and updates
  the docs it affects (SPEC.md if the app has one, PRODUCT.md, SCREENS.md,
  DESIGN.md or ARCHITECTURE.md) in the same plan.
- Never put tokens, keys or real personal data in the repo, plans, responses or
  chat. Tokens live in the iPhone Keychain (app) and the macOS login keychain
  (scripts). To check behaviour on real data, ask me to run scripts/report.sh
  and read the report it writes to a gitignored folder.
- Optional, delete if unwanted: keep a one-page status dashboard artifact and
  refresh it after every merge.
- Keep it lean: no sprints, estimates, ticket trackers, third-party SDKs or
  extra environments. If any process step stops paying for itself, propose
  cutting it.
- Keep project memory current without being asked, after every step (and
  threads do the same): one file for the decision log and plan status, one
  for the exact Mac-to-GitHub sync steps once they work.
- Token use: one thread per plan (or small group of related plans), resolved
  once its PR merges and nothing is left for me. Follow-up work starts a
  fresh thread with a short handoff. Close finished threads without being
  asked. Delete scratch files (bundles, logs, worktrees) once no longer
  needed.
- Be concise. Lead with the verdict, then the details.

## Prompt for the coding agent, per plan

The coordinator uses the prompt in `plans/README.md` ("Prompt for the coding
agent") to start each plan, so it lives in one place.
