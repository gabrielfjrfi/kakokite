#!/bin/bash
# Archive main and upload it to TestFlight (internal testing), run by the
# Remote Control agent on the owner's Mac with the Apple account signed in to
# Xcode. This is the normal way to TestFlight; Xcode Cloud is the backup for
# when the Mac isn't available. Exit 69 means that this Mac can't sign or upload
# now (locked, Apple account, network, disk): use Xcode Cloud. Claude decides when to upload, without asking
# (plans/README.md, "TestFlight builds"). App Store release needs the owner.
#
#   scripts/testflight.sh [--no-upload] [--only iOS|macOS] [.sync/main.bundle]
#
# 1. scripts/mac-git.sh sync main [bundle]: clean tree, current main.
# 2. Build number = N.M. N is the last build that Xcode Cloud uploaded
#    (scripts/cloud-build-number); M is the minutes since 1 Jan 2026, always
#    growing. N.M is above every earlier build and below Xcode Cloud's next
#    one (N+1 or higher), so neither side overtakes the other. Passed on the
#    command line, never committed.
# 3. For each platform: xcodebuild archive (Release, automatic signing), with
#    packages built in the temporary folder too.
# 4. Stops before the upload if the app names this Mac's home folder.
# 5. xcodebuild -exportArchive with destination "upload": App Store
#    Connect, where the build reaches internal testers once processed.
#    --no-upload stops after the export, for a dry run.
# Everything goes to a temporary folder that is always deleted. Waits its turn
# if another app is building on this Mac (scripts/mac-lock.sh).
# Never commits, pushes or changes a tracked file.
set -euo pipefail

PROJECT="Kakokite.xcodeproj"   # or -workspace: change PROJECT_FLAG too
PROJECT_FLAG="-project"
TEAM_ID="YL2729T2LZ"
BUILDS=("iOS:Kakokite")         # "platform:scheme"; add "macOS:<Scheme>" for a Mac app

cd "$(git rev-parse --show-toplevel)"
export GIT_TERMINAL_PROMPT=0
die() { echo "testflight: $*" >&2; exit 1; }
usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d'; exit 2; }
case "$PROJECT${BUILDS[*]}$TEAM_ID" in *"<"*) die "fill in PROJECT, TEAM_ID and BUILDS at the top of this script" ;; esac

UPLOAD=1
BUNDLE=""
ONLY=""
while [ $# -gt 0 ]; do
  case "$1" in
    --no-upload) UPLOAD=0 ;;
    --only) [ $# -ge 2 ] || usage; ONLY="$2"; shift ;;
    .sync/*.bundle|./.sync/*.bundle) BUNDLE="$1" ;;
    *) usage ;;
  esac
  shift
done
if [ -n "$ONLY" ]; then
  case " ${BUILDS[*]}" in *" $ONLY:"*) ;; *) die "--only $ONLY: this app has ${BUILDS[*]}" ;; esac
fi

scripts/mac-git.sh sync main ${BUNDLE:+"$BUNDLE"}
COMMIT="$(git rev-parse --short HEAD)"
CLOUD="$(tr -d '[:space:]' < scripts/cloud-build-number)"
case "$CLOUD" in ''|*[!0-9]*) die "scripts/cloud-build-number must hold one whole number" ;; esac
BUILD="$CLOUD.$(( ($(date -u +%s) - 1767225600) / 60 ))"

source scripts/mac-lock.sh
mac_lock "$PROJECT TestFlight build"

WORK="$(mktemp -d "${TMPDIR:-/tmp}/testflight.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

DEST=upload
[ "$UPLOAD" = 1 ] || DEST=export
cat > "$WORK/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>$DEST</string>
  <key>signingStyle</key><string>automatic</string>
  <key>teamID</key><string>$TEAM_ID</string>
  <key>manageAppVersionAndBuildNumber</key><false/>
  <key>uploadSymbols</key><true/>
</dict>
</plist>
PLIST

# Runs xcodebuild and keeps its output, so that can_not() can tell a Mac that
# can't sign or upload from an app that doesn't build.
xcode() { xcodebuild "$@" 9>&- 2>&1 | tee "$WORK/xcodebuild.log" 9>&-; }
MAC_TROUBLE='User interaction is not allowed|errSecInteractionNotAllowed|errSecInternalComponent|App Store Connect access for|No Accounts|No signing certificate|Unable to log in|session has expired|Internet connection appears to be offline|network connection was lost|The request timed out|No space left on device'
can_not() {
  if grep -Eiq "$MAC_TROUBLE" "$WORK/xcodebuild.log"; then
    echo "testflight: $1. This Mac can't sign or upload now (locked, Apple account, network or disk): use Xcode Cloud (plans/README.md, \"When the Mac isn't available\")" >&2
    exit 69
  fi
  die "$1${2:+ ($2)}"
}

# Files inside an app that name this Mac's home folder.
home_paths() {
  LC_ALL=C grep -rlaF -- "$HOME/" "$1" || true
}

for ENTRY in "${BUILDS[@]}"; do
  PLATFORM="${ENTRY%%:*}"
  SCHEME="${ENTRY#*:}"
  [ -z "$ONLY" ] || [ "$ONLY" = "$PLATFORM" ] || continue
  ARCHIVE="$WORK/$PLATFORM.xcarchive"

  echo "testflight: archiving $SCHEME for $PLATFORM, main $COMMIT as build $BUILD"
  xcode archive \
    "$PROJECT_FLAG" "$PROJECT" \
    -scheme "$SCHEME" \
    -configuration Release \
    -destination "generic/platform=$PLATFORM" \
    -archivePath "$ARCHIVE" \
    -derivedDataPath "$WORK/DerivedData" \
    -allowProvisioningUpdates \
    -quiet \
    CURRENT_PROJECT_VERSION="$BUILD" \
    || can_not "$PLATFORM archive failed; $PLATFORM not uploaded"

  APPS="$ARCHIVE/Products/Applications"
  [ -d "$APPS" ] || die "the $PLATFORM archive has no app; $PLATFORM not uploaded"
  FOUND="$(home_paths "$APPS")"
  [ -z "$FOUND" ] || { echo "${FOUND//"$WORK"\//}" >&2; die "these files of the $PLATFORM app name this Mac's home folder; $PLATFORM not uploaded"; }

  echo "testflight: exporting $PLATFORM ($DEST)"
  xcode -exportArchive \
    -archivePath "$ARCHIVE" \
    -exportOptionsPlist "$WORK/ExportOptions.plist" \
    -exportPath "$WORK/export-$PLATFORM" \
    -allowProvisioningUpdates \
    -quiet \
    || can_not "$PLATFORM export/upload failed" "too low a build number means scripts/cloud-build-number is out of date: add 1 and try again"

  VERSION="$(/usr/libexec/PlistBuddy -c 'Print :ApplicationProperties:CFBundleShortVersionString' "$ARCHIVE/Info.plist" 2>/dev/null || echo '?')"
  if [ "$UPLOAD" = 1 ]; then
    echo "testflight: uploaded $SCHEME $PLATFORM $VERSION ($BUILD) from main $COMMIT; App Store Connect processes it in ~5-30 min"
  else
    echo "testflight: dry run OK, $SCHEME $PLATFORM $VERSION ($BUILD) from main $COMMIT exported, not uploaded"
  fi
done
