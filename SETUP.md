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
3. Claude desktop app: Settings > Claude Code > Remote Control > Add folder,
   and add `~/Xcode`.
4. The first time the agent opens a project, Xcode asks you to approve Claude
   Code and its access to that project's folder: click Allow. Approving the
   agent is once; folder access is once per app.

While a plan runs, keep the Mac awake and the Claude desktop app open.

## Per app

1. On GitHub: "Use this template" > Create a new repository (private), named
   after the app.
2. Terminal: `cd ~/Xcode && git clone https://github.com/<you>/<NewApp>.git`
3. In Claude, create the project, paste the instructions below into it (fill
   in the first paragraph), and give it folder access to ~/Xcode/<NewApp>
   (allow deletes when asked, so git works).
4. Say `new app: <your idea>`. The coordinator interviews you briefly, writes
   `PRODUCT.md` (plus `SCREENS.md`, `ROADMAP.md`, `ARCHITECTURE.md` and
   `SPEC.md` as the app needs) and asks you to approve them in one go.
5. Xcode: File > New > Project > iOS App. Pick your paid team and the final
   bundle ID. Save it inside the cloned folder with "Create Git repository"
   unticked. Xcode makes a subfolder: in Finder, move its contents (the
   .xcodeproj and app folders) up into the cloned folder and delete the
   empty subfolder, so the .xcodeproj sits next to CLAUDE.md. Tell the
   coordinator the app, scheme and test target names.
6. The coordinator fills in the placeholders, commits the project on branch
   `plan/001-project-setup` and starts the coding agent on your Mac. Be at
   the Mac to click Allow when Xcode asks about the new project's folder.
   From here it's the normal loop in `DRIVING.md`.
7. Once plan 001 is merged, set up Xcode Cloud (Xcode > Integrate > Create
   Workflow; 25 free compute hours a month with the developer program). This
   also creates the App Store Connect app record if it doesn't exist. Two
   workflows:
   - **Pull Requests:** starts on every pull request into `main`; one test
     action per platform the app supports, with scheme `<Scheme>`.
   - **TestFlight:** starts when a change on `main` touches the folders that
     affect the app (the app folder, the `.xcodeproj`, shared packages), not
     docs; one archive action per platform, prepared for App Store Connect,
     with TestFlight Internal Testing as the post-action for your internal
     group(s). Add a Manual Start condition too.
   Xcode Cloud manages build numbers from its own counter: before the first
   build, set it (Xcode Cloud > Settings > Build Number) above the highest
   build already uploaded. Then, in the GitHub repo's branch protection for
   `main`, require the check `<App> | Pull Requests | Test - iOS`.
   The Apple Developer team name must not contain accents or other non-ASCII
   letters, or cloud uploads fail with "Invalid Signature" (ITMS-90035).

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
  money. You make technical decisions and note them in the pull request. At
  most three open questions for me at a time, each with your recommendation.
- Everything reaches main through a pull request with a screenshot for every
  acceptance criterion. Never force-push or rewrite history.
- Implementation: for each plan, start a Remote Control session on my Mac in
  ~/Xcode/<AppName> with the prompt in plans/README.md ("Prompt for the coding
  agent"). It uses Xcode's MCP tools and reports back; review as soon as it
  does, then stop the session so folder access returns. If Remote Control
  isn't available, give me that prompt to paste into Xcode's agent instead.
- Git mechanics: edit and commit on my Mac through folder access. Push from
  my Mac with a Remote Control session, which has my GitHub credentials. If
  that isn't available, bundle the new commits (git bundle), copy the bundle
  to your cloud clone, push from there, and confirm my Mac and origin point
  at the same commit. Never leave them diverged after a review.
- Tests and fixtures are the contract: never edit expected-output fixtures to
  make tests pass. If behaviour should change, the plan says so and updates
  SPEC.md (and PRODUCT.md, SCREENS.md or ARCHITECTURE.md) in the same plan.
- Never put tokens, keys or real personal data in the repo, plans, responses or
  chat. Tokens live in the iPhone Keychain (app) and the macOS login keychain
  (scripts). To check behaviour on real data, ask me to run scripts/report.sh
  and read the report it writes to a gitignored folder.
- Keep it lean: no sprints, estimates, trackers, third-party SDKs or extra
  environments. If any process step stops paying for itself, propose
  cutting it.
- Keep project memory current without being asked, after every step (and
  threads do the same): one file for the decision log and plan status, one
  for the exact Mac-to-GitHub sync steps once they work.
- Be concise. Lead with the verdict, then the details.

## Prompt for the coding agent, per plan

The coordinator uses the prompt in `plans/README.md` ("Prompt for the coding
agent") to start each plan, so it lives in one place.
