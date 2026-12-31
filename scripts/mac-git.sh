#!/bin/bash
# Git mechanics on the owner's Mac, run by the Remote Control agent on the
# coordinator's word. Threads' own folder tools can't delete
# files without a per-session prompt, and a branch switch, commit or merge
# deletes files and lock files; Claude Code running natively on the Mac can.
# So every git write on the Mac goes through this script, which the repo's
# .claude/settings.json pre-approves. Plain git checkout/switch/commit/push stay
# denied for the coding agent, so that the limits below always apply. This
# script is the owner's approved way to commit and push, not a way around that.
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
# never discards uncommitted work. `sync` accepts uncommitted changes only if the
# branch on origin already has exactly the same ones (a cloud thread pushed them
# because the Mac couldn't). Commits use the Mac's own git identity (the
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

# The current branch has uncommitted changes and origin's copy is ahead: move to
# it only if every changed file is already identical there. Otherwise nothing
# changes and it returns 1.
adopt() {
  local branch="$1" target="origin/$1" path paths=()
  [ "$(git branch --show-current)" = "$branch" ] || return 1
  git merge-base --is-ancestor HEAD "$target" || return 1
  git diff --cached --quiet || return 1
  while IFS= read -r -d '' path; do
    path="${path:3}"
    if [ -L "$path" ]; then return 1
    elif [ -f "$path" ]; then
      [ "$(git hash-object -- "$path")" = "$(git rev-parse -q --verify "$target:$path")" ] || return 1
    else
      ! git cat-file -e "$target:$path" 2>/dev/null || return 1
    fi
    paths+=("$path")
  done < <(git status --porcelain -z --no-renames --untracked-files=all -- . ":(exclude)$SYNC")
  git --literal-pathspecs add -A -- "${paths[@]}"
  git read-tree -m -u HEAD "$target" || { git reset -q; return 1; }
  git update-ref "refs/heads/$branch" "$target"
}

cmd_sync() {
  local branch="${1:-}" bundle="${2:-}"
  valid_branch "$branch" || die "sync: branch must be main, plan/... or claude/..., got '$branch'"

  if [ -n "$bundle" ]; then
    in_sync_dir "$bundle" || die "sync: bundle must be a file under $SYNC/"
    git bundle verify -q "$bundle" >/dev/null || die "sync: bundle $bundle does not apply here"
    git fetch -q "$bundle" "$branch:refs/remotes/origin/$branch"
  else
    git fetch -q origin "$branch" || die "sync: can't fetch $branch from origin; pass a bundle"
  fi

  if [ -n "$(dirty)" ] && ! adopt "$branch"; then
    dirty; die "sync: working tree not clean, and not the same as origin/$branch; no file changed"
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
  *) sed -n '2,28p' "$0"; exit 2 ;;
esac
