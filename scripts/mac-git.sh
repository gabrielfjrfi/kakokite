#!/bin/bash
# Git mechanics on the owner's Mac, run by the Remote Control agent on the
# coordinator's word. Threads' own folder tools can't delete
# files without a per-session prompt, and a branch switch, commit or merge
# deletes files and lock files; Claude Code running natively on the Mac can.
# So every git write on the Mac goes through this script, which the repo's
# .claude/settings.json pre-approves. Plain git checkout/switch/commit stay
# denied for the coding agent.
#
#   scripts/mac-git.sh status
#   scripts/mac-git.sh sync <branch> [.sync/<file>.bundle]
#   scripts/mac-git.sh start <plan/branch>
#   scripts/mac-git.sh commit <branch> <.sync/message-file> <path>...
#   scripts/mac-git.sh push <branch>
#   scripts/mac-git.sh clean
#
# Bundles and message files travel through .sync/ at the repo root
# (git-ignored): the thread writes them there with device_commit_files and
# reads results back with device_stage_files. Works on main and on plan/...
# and claude/... branches (cloud threads can push only claude/...). Pushes only
# those two kinds, never main and never with force; never rewrites history,
# never discards uncommitted work. Commits use the Mac's own git identity (the
# owner's user.name and user.email).
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
SYNC=.sync
export GIT_TERMINAL_PROMPT=0

die() { echo "mac-git: $*" >&2; exit 1; }

# Uncommitted changes outside .sync/ (which is git-ignored anyway).
dirty() { git status --porcelain --untracked-files=all -- . ":(exclude)$SYNC"; }

origin_reachable() {
  git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=10 \
    ls-remote --exit-code origin HEAD >/dev/null 2>&1
}

valid_branch() {
  case "$1" in
    main|plan/*|claude/*) git check-ref-format --branch "$1" >/dev/null 2>&1 ;;
    *) return 1 ;;
  esac
}

in_sync_dir() {
  case "$1" in
    "$SYNC"/*|./"$SYNC"/*) [ -f "$1" ] ;;
    *) return 1 ;;
  esac
}

cmd_status() {
  echo "branch: $(git branch --show-current)"
  echo "head:   $(git rev-parse --short HEAD)"
  if [ -z "$(dirty)" ]; then echo "tree:   clean"; else echo "tree:   dirty"; dirty; fi
  if origin_reachable; then echo "origin: reachable"; else echo "origin: not reachable (use bundles)"; fi
  ls "$SYNC" 2>/dev/null | sed 's/^/sync:   /' || true
}

cmd_sync() {
  local branch="${1:-}" bundle="${2:-}"
  valid_branch "$branch" || die "sync: branch must be main, plan/... or claude/..., got '$branch'"
  [ -z "$(dirty)" ] || { dirty; die "sync: working tree not clean; nothing changed"; }

  if [ -n "$bundle" ]; then
    in_sync_dir "$bundle" || die "sync: bundle must be a file under $SYNC/"
    git bundle verify -q "$bundle" >/dev/null || die "sync: bundle $bundle does not apply here"
    git fetch -q "$bundle" "$branch:refs/remotes/origin/$branch"
  else
    git fetch -q origin "$branch" || die "sync: can't fetch $branch from origin; pass a bundle"
  fi

  if git show-ref --verify -q "refs/heads/$branch"; then
    git switch -q "$branch"
    git merge -q --ff-only "origin/$branch" || die "sync: $branch has diverged from origin/$branch; not merged"
  else
    git switch -q -c "$branch" --track "origin/$branch"
  fi
  [ -z "$bundle" ] || rm -f "$bundle"
  echo "on $branch at $(git rev-parse --short HEAD), tree clean"
}

# Plan 001 only: the owner has just created the Xcode project on main, so its
# files are untracked and `sync` would refuse. Creates the plan branch from
# the current main and carries the untracked files over, ready for `commit`.
cmd_start() {
  local branch="${1:-}"
  case "$branch" in plan/*) valid_branch "$branch" || die "start: bad branch name '$branch'" ;; *) die "start: only plan/... branches, got '$branch'" ;; esac
  [ "$(git branch --show-current)" = main ] || die "start: not on main"
  git show-ref --verify -q "refs/heads/$branch" && die "start: $branch already exists here; use sync"
  [ -z "$(git status --porcelain --untracked-files=no)" ] || { git status --short --untracked-files=no; die "start: tracked files changed; nothing done"; }
  git switch -q -c "$branch"
  echo "on new $branch at $(git rev-parse --short HEAD); untracked files carried over:"
  dirty
}

cmd_commit() {
  local branch="${1:-}" msg="${2:-}"
  shift 2 || die "commit: usage: commit <branch> <$SYNC/message-file> <path>..."
  [ "$#" -gt 0 ] || die "commit: name the paths to commit"
  case "$branch" in plan/*|claude/*) ;; *) die "commit: only plan/... or claude/... branches, got '$branch'" ;; esac
  [ "$(git branch --show-current)" = "$branch" ] || die "commit: not on $branch"
  in_sync_dir "$msg" || die "commit: message file must be under $SYNC/"

  git add -A -- "$@"
  git commit -q -F "$msg"
  rm -f "$msg"

  # A bundle of the new commits for the thread to stage, push from the cloud.
  local base out="$SYNC/out.bundle"
  if git show-ref --verify -q "refs/remotes/origin/$branch"; then
    base="origin/$branch"
  else
    base="$(git merge-base HEAD origin/main)"
  fi
  rm -f "$out"
  git bundle create -q "$out" "$base..$branch"
  echo "committed $(git rev-parse --short HEAD) on $branch; bundle $out ($base..$branch)"
  if [ -n "$(dirty)" ]; then echo "left uncommitted:"; dirty; fi
}

cmd_push() {
  local branch="${1:-}"
  case "$branch" in plan/*|claude/*) valid_branch "$branch" || die "push: bad branch name '$branch'" ;; *) die "push: only plan/... or claude/... branches, got '$branch'" ;; esac
  [ "$(git branch --show-current)" = "$branch" ] || die "push: not on $branch"
  git push -q -u origin "$branch:refs/heads/$branch" || die "push: origin refused $branch (not reachable, or it moved: never forced); use $SYNC/out.bundle"
  echo "pushed $branch at $(git rev-parse --short HEAD)"
}

cmd_clean() {
  rm -f "$SYNC"/*.bundle "$SYNC"/*.txt 2>/dev/null || true
  echo "cleaned $SYNC/"
}

mkdir -p "$SYNC"
case "${1:-}" in
  status) cmd_status ;;
  sync)   shift; cmd_sync "$@" ;;
  start)  shift; cmd_start "$@" ;;
  commit) shift; cmd_commit "$@" ;;
  push)   shift; cmd_push "$@" ;;
  clean)  cmd_clean ;;
  *) sed -n '2,24p' "$0"; exit 2 ;;
esac
