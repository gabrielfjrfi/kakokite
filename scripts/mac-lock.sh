#!/bin/bash
# One heavy Xcode job at a time on the owner's Mac, across all the apps: two
# apps' tests at once use up its memory. Sourced by test.sh and testflight.sh,
# which call `mac_lock "<what>"` once; never run on its own.
#
# The lock belongs to the script's process and ends with it, however it ends,
# so there is never a stale lock to delete. Waiting jobs go in order of arrival:
# each keeps a ticket that it renews while it waits, and a ticket nobody has
# renewed for two minutes no longer counts. Start xcodebuild with `9>&-`, or
# something it leaves running would keep the lock.
#
# While a job waits or runs, the Mac doesn't go to sleep by itself. That can't
# help a Mac whose lid is closed on battery.
MAC_LOCK_FILE="${MAC_LOCK_FILE:-$HOME/Library/Caches/ios-apps-build.lock}"
MAC_LOCK_WAIT="${MAC_LOCK_WAIT:-3600}"   # seconds before giving up

# Whose job is running, for the messages. A job that has ended doesn't count.
mac_lock_owner() {
  local pid="" what=""
  read -r pid what 2>/dev/null < "$MAC_LOCK_FILE.owner" || true
  if [ -n "$what" ] && kill -0 "$pid" 2>/dev/null; then echo "$what"; return; fi
  # Between two jobs: the first in the queue is about to start.
  what="$(ls "$MAC_LOCK_FILE.queue" 2>/dev/null | sort -n | sed -n 1p)"
  what="$(cat "$MAC_LOCK_FILE.queue/$what" 2>/dev/null)" || what=""
  echo "${what:-another app}"
}

mac_lock() {
  local what="$1" waited=0 queue="$MAC_LOCK_FILE.queue" ticket first
  if command -v caffeinate >/dev/null; then caffeinate -i -w $$ >/dev/null 2>&1 & fi
  if ! command -v perl >/dev/null; then
    echo "mac-lock: no perl here, so no lock; check that no other app is building" >&2
    return 0
  fi
  mkdir -p "$queue"
  ticket="$(date +%s)-$$"
  exec 9>>"$MAC_LOCK_FILE"
  while :; do
    echo "$what" > "$queue/$ticket"
    find "$queue" -type f -mmin +1 -delete 2>/dev/null || true
    first="$(ls "$queue" | sort -n | sed -n 1p)"
    if [ "$first" = "$ticket" ] &&
      perl -MFcntl=:flock -e 'open(my $f, ">&=", 9) or die $!; exit(flock($f, LOCK_EX | LOCK_NB) ? 0 : 1)'; then
      break
    fi
    if [ "$waited" -ge "$MAC_LOCK_WAIT" ]; then
      rm -f "$queue/$ticket"
      echo "mac-lock: still busy after ${waited}s ($(mac_lock_owner)); nothing run" >&2
      exit 75
    fi
    if [ $((waited % 60)) -eq 0 ]; then
      sleep 1   # a job that has just started needs a moment to write its name
      echo "mac-lock: waiting (${waited}s) for $(mac_lock_owner)"
    fi
    sleep 5
    waited=$((waited + 5))
  done
  echo "$$ $what, since $(date +%H:%M)" > "$MAC_LOCK_FILE.owner"
  rm -f "$queue/$ticket"
}
