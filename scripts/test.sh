#!/usr/bin/env bash
# Builds and runs the app's tests on one named simulator, never a device
# (CLAUDE.md). Always use this script (or xcodebuild with an explicit
# simulator destination), never Xcode's RunAllTests/RunSomeTests, which use
# whatever destination is active, including the owner's phone.
#
#   scripts/test.sh build                  build-for-testing (the scheme's default tests)
#   scripts/test.sh release                Release build for the same destination, no tests
#   scripts/test.sh core                   the core package's tests (swift test)
#   scripts/test.sh Suite1 Suite2 …        test-without-building, one -only-testing per name
#   scripts/test.sh --plan <Full> …        the same on another test plan (build it with `--plan <Full> build` first)
#   scripts/test.sh --plan <Full>          the whole of that plan, no -only-testing
#   scripts/test.sh restart-simulator      shut down and start that simulator, nothing else
#   scripts/test.sh --mac …                any of the above on this Mac (platform=macOS),
#                                          for an app that has a Mac version
#
# Only one app builds or tests on this Mac at a time: it waits its turn
# (scripts/mac-lock.sh; exit 75 after an hour of waiting).
#
# If the simulator itself is stuck, it is restarted and the run repeated, once.
# That happens while this script holds the lock, so no other app's tests are
# running on it.
#
# A name without "/" goes to the unit test target, or to the UI test target
# when it ends in "UITests"; a name with "/" is used as it is
# (Target/Suite/test()). The output goes to a log file whose path is printed
# first; the summary lines follow at the end. The shell on the Mac is zsh:
# call this script rather than building xcodebuild argument strings by hand.
set -euo pipefail

# Kakokite has no UI test target and no core package.
PROJECT="Kakokite.xcodeproj"   # or -workspace: change PROJECT_FLAG too
PROJECT_FLAG="-project"
SCHEME="Kakokite"
UNIT_TARGET="KakokiteTests"
UI_TARGET=""
SIMULATOR="iPhone 18 Pro"   # e.g. iPhone 17; the same one every plan uses
CORE_PACKAGE=""                # the core package's folder; empty if there is none
MAC_SCHEME=""                  # --mac only: the Mac app's scheme and unit test
MAC_UNIT_TARGET=""             # target; empty if they are the same as above

cd "$(git rev-parse --show-toplevel)"
case "$PROJECT$SCHEME$UNIT_TARGET$SIMULATOR$CORE_PACKAGE" in *"<"*) echo "test.sh: fill in the names at the top of this script" >&2; exit 2 ;; esac

destination="platform=iOS Simulator,name=$SIMULATOR"
where="$SIMULATOR simulator"
if [[ "${1:-}" == "--mac" ]]; then
    destination="platform=macOS"
    where="this Mac"
    SCHEME="${MAC_SCHEME:-$SCHEME}"
    UNIT_TARGET="${MAC_UNIT_TARGET:-$UNIT_TARGET}"
    shift
fi

plan=""   # empty: the scheme's own test settings (no .xctestplan needed)
if [[ "${1:-}" == "--plan" ]]; then
    plan="${2:?--plan needs a test plan name}"
    shift 2
fi

common=(
    "$PROJECT_FLAG" "$PROJECT"
    -scheme "$SCHEME"
    -destination "$destination"
)

[[ -z "$plan" ]] || common+=(-testPlan "$plan")

# Never longer than four minutes, even if the simulator doesn't answer.
restart_simulator() {
    echo "restarting the $SIMULATOR simulator"
    perl -e 'alarm 60; exec @ARGV' xcrun simctl shutdown "$SIMULATOR" 9>&- >/dev/null 2>&1 || true
    perl -e 'alarm 180; exec @ARGV' xcrun simctl bootstatus "$SIMULATOR" -b 9>&- >/dev/null 2>&1
}

if [[ "${1:-}" == "restart-simulator" ]]; then
    source scripts/mac-lock.sh
    mac_lock "$SCHEME simulator restart"
    restart_simulator || { echo "test.sh: the $SIMULATOR simulator didn't start" >&2; exit 1; }
    echo "the $SIMULATOR simulator is running"
    exit 0
fi

command=(xcodebuild)
if [[ "${1:-}" == "build" ]]; then
    action=(build-for-testing)
    label="build"
elif [[ "${1:-}" == "release" ]]; then
    action=(build -configuration Release)
    label="release"
elif [[ "${1:-}" == "core" ]]; then
    [[ -n "$CORE_PACKAGE" ]] || { echo "test.sh: this app has no core package (CORE_PACKAGE is empty)" >&2; exit 2; }
    command=(swift test)
    action=(--package-path "$CORE_PACKAGE")
    common=()
    where="this Mac"
    label="core"
else
    action=(test-without-building)
    for name in "$@"; do
        if [[ "$name" == */* ]]; then
            action+=("-only-testing:$name")
        elif [[ "$name" == *UITests ]]; then
            action+=("-only-testing:$UI_TARGET/$name")
        else
            action+=("-only-testing:$UNIT_TARGET/$name")
        fi
    done
    if [[ $# -eq 0 ]]; then label="all"; elif [[ $# -eq 1 ]]; then label="${1//\//-}"; else label="$#-suites"; fi
fi

logs="${TMPDIR:-/tmp}/$SCHEME-tests"
mkdir -p "$logs"
log="$logs/$(date +%Y%m%d-%H%M%S)-${where// /-}-${plan:-default}-$label-$$.log"
results=""   # xcodebuild's own record of a test run
if [[ "${action[0]}" == "test-without-building" ]]; then
    results="${log%.log}.xcresult"
    action+=(-resultBundlePath "$results")
fi
echo "log: $log"
echo "destination: $where, test plan ${plan:-(scheme default)}"

source scripts/mac-lock.sh
mac_lock "$SCHEME $label"

run() {
    status=0
    "${command[@]}" "${action[@]}" ${common[@]+"${common[@]}"} 9>&- > "$log" 2>&1 || status=$?
}
run
simulator_trouble='Too many open files|Unable to boot|Failed to boot|CoreSimulatorService connection|Simulator device failed to|Test runner never began executing|Failed to prepare device'
if [[ "$status" -ne 0 && "$destination" == *Simulator* && "${command[0]}" == xcodebuild ]] && grep -Eq "$simulator_trouble" "$log"; then
    grep -Em1 "$simulator_trouble" "$log" | cut -c1-300
    mv "$log" "${log%.log}-first-try.log"
    [[ -z "$results" ]] || rm -rf "$results"
    restart_simulator || echo "the $SIMULATOR simulator didn't start; trying the run anyway"
    run
fi

# Swift Testing's and XCTest's totals (empty "Executed 0 tests" lines left
# out), or the build's result.
grep -E "Test run with|Executed [0-9]+ tests?|\*\* (BUILD|TEST)[A-Z -]* (SUCCEEDED|FAILED) \*\*|\.swift:[0-9]+:[0-9]+: error:" "$log" | grep -v "Executed 0 tests" | tail -5 || true

# A test run's totals and failures, from its result bundle: some Xcode versions
# print no totals in the log. The bundle is kept only if something went wrong.
if [[ -d "$results" ]]; then
    totals="$(xcrun xcresulttool get test-results summary --path "$results" 2>/dev/null | perl -MJSON::PP -0777 -ne '
        binmode STDOUT, ":utf8";
        my $s = decode_json($_);
        printf "tests: %d ran, %d passed, %d failed, %d skipped, %d expected failures\n",
            map { $s->{$_} // 0 } qw(totalTestCount passedTests failedTests skippedTests expectedFailures);
        my $f = $s->{testFailures} // [];
        print "failed: $_->{targetName}: $_->{testName}: $_->{failureText}\n" for ref $f eq "ARRAY" ? @$f : $f;
    ' 2>/dev/null)" || totals=""
    echo "${totals:-tests: could not read the totals}"
    if [[ "$status" -eq 0 && -n "$totals" ]]; then rm -rf "$results"; else echo "results: $results"; fi
fi
echo "exit: $status"
exit "$status"
