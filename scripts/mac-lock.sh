#!/bin/bash
# One heavy Xcode job at a time on the owner's Mac, across all the apps: two
# apps' tests at once use up its memory. Sourced by test.sh and testflight.sh,
# which call `mac_lock "<what>"` once; never run on its own.
#
# The lock belongs to the script's process and ends with it, however it ends,
# so there is never a stale lock to delete. Start xcodebuild with `9>&-`, or
# something it leaves running would keep the lock.
MAC_LOCK_FILE="${MAC_LOCK_FILE:-$HOME/Library/Caches/ios-apps-build.lock}"
MAC_LOCK_WAIT="${MAC_LOCK_WAIT:-3600}"   # seconds before giving up

mac_lock() {
  local what="$1" waited=0
  if ! command -v perl >/dev/null; then
    echo "mac-lock: no perl here, so no lock; check that no other app is building" >&2
    return 0
  fi
  mkdir -p "$(dirname "$MAC_LOCK_FILE")"
  exec 9>>"$MAC_LOCK_FILE"
  until perl -MFcntl=:flock -e 'open(my $f, ">&=", 9) or die $!; exit(flock($f, LOCK_EX | LOCK_NB) ? 0 : 1)'; do
    if [ "$waited" -ge "$MAC_LOCK_WAIT" ]; then
      echo "mac-lock: still busy after ${waited}s ($(cat "$MAC_LOCK_FILE.owner" 2>/dev/null)); nothing run" >&2
      exit 75
    fi
    [ $((waited % 60)) -ne 0 ] || echo "mac-lock: waiting (${waited}s) for $(cat "$MAC_LOCK_FILE.owner" 2>/dev/null || echo 'another app')"
    sleep 5
    waited=$((waited + 5))
  done
  echo "$what, since $(date +%H:%M)" > "$MAC_LOCK_FILE.owner"
}
