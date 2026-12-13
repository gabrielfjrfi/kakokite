# Driving an app

You direct; Claude runs the process. You decide what the app does, approve
what ships, and test on your phone. The coordinator (the Claude project chat)
and its threads handle everything else: docs, plans, numbering, branches,
pull requests, syncing your Mac with GitHub, CI failures, the changelog,
project memory and release paperwork.

This file is also the coordinator's playbook. The project instructions tell
it to follow this file.

## What you say

| You say | What happens |
|---|---|
| `new app: <idea>` | Short interview about the idea, then the coordinator writes `PRODUCT.md` (and `SCREENS.md`, `ROADMAP.md` if the app needs them) and asks you to approve them in one go. Then it sets up plan 001. |
| `next` | The coordinator picks the next step from `ROADMAP.md`, writes the plan, and starts the coding agent on your Mac (Claude Code through Remote Control, using Xcode's build, test and preview tools). When the agent reports back, the coordinator reviews on its own. |
| `fix: <what's wrong>` / `change: <what>` | A lite plan for small things, a full plan for bigger ones. Same flow as `next`. |
| `review NNN` | Happens on its own when the coding agent finishes; say it to re-run a review. The coordinator checks the work, sends anything wrong back as a follow-up plan, or opens a pull request with screenshots of every acceptance criterion. |
| `merge` (or merge it yourself on GitHub) | Once Xcode Cloud is green. The build goes to TestFlight automatically. |
| `status` | Where the app is: current milestone, open pull request, open questions for you, what's next. |
| `release` | The coordinator works through `RELEASE.md`, fills in everything it can, and gives you a short list of what only you can do in App Store Connect. |

Your only manual steps are looking at the pull request screenshots, merging,
and trying TestFlight builds on your phone. While a plan runs, keep your Mac
awake with the Claude desktop app open, and click Allow the first time Xcode
asks about a new app's project.

## What the coordinator does on its own

- Writes and updates `PRODUCT.md`, `SCREENS.md`, `ROADMAP.md`, `CHANGELOG.md`
  and `RELEASE.md` from what you've decided. You approve content, never
  formatting.
- Starts the coding agent on your Mac for each plan and stops it after the
  review. If Remote Control is unavailable, it gives you the prompt to paste
  into Xcode's agent instead.
- Picks plan numbers, creates `plan/NNN-...` branches, commits, pushes, opens
  pull requests, and keeps your Mac and GitHub in sync (see `SETUP.md` for
  the mechanics).
- Chooses lite or full plans, and splits work so each pull request is small
  enough to judge from its screenshots.
- Reads Xcode Cloud results. A failure becomes a fix plan without asking you,
  unless the fix needs a product decision.
- Keeps project memory current after every step: one file with the decision
  log and plan status, one with the Mac↔GitHub sync steps.
- Makes technical decisions itself (architecture, libraries from Apple's SDKs,
  file layout, test design) and mentions them in one line in the pull
  request.

## What it asks you

Only these, as a short question with a recommended answer:
- Product decisions: what a feature does, what's in or out of v1, wording the
  user sees, anything that changes `PRODUCT.md`.
- Approvals for steps that can't be undone or cost money: merging (unless
  you've said "merge when green"), App Store submission, paid services, adding
  a third-party dependency, deleting data or files outside the plan.
- Things only you can do: Apple Developer and App Store Connect settings,
  signing, account keys, testing on your phone.

At most three open questions at a time. If more come up, it keeps the rest
until those are answered and works on the recommended option meanwhile where
that can be undone.

## Deliberately not part of this

No sprints, estimates, story points, ticket trackers or burndown. No
analytics or crash SDKs. No staging or multiple environments: Debug with
fake data, then TestFlight, then the App Store. If something here starts
costing you time, say so and the coordinator trims it.
