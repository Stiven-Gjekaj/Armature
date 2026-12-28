#!/bin/sh
# Run the tests of the kit on this Mac.
# Usage: run.sh [--all]
# With no option, it runs all the tests but the builds of FFmpeg. The builds
# for armv7 run only when the SDK is there.
# With --all, it also builds FFmpeg. That takes some minutes.
# AM_LIVE=1 also runs the tests that use the network.
set -e
cd "$(dirname "$0")/.."
SDK=${IOS_SDK:-sdks/iPhoneOS9.3.sdk}
LOGS=$(mktemp -d "${TMPDIR:-/tmp}/armature-run.XXXXXX")
trap 'rm -rf "$LOGS"' EXIT
STATUS=0

# start NAME COMMAND... runs a part at the same time as the other parts.
NAMES=""
start() {
    name=$1
    shift
    (
        code=0
        "$@" >"$LOGS/$name" 2>&1 || code=$?
        echo $code >"$LOGS/$name.status"
    ) &
    NAMES="$NAMES $name"
}
collect() {
    wait
    for name in $NAMES; do
        echo "== $name"
        cat "$LOGS/$name"
        if [ "$(cat "$LOGS/$name.status")" != 0 ]; then STATUS=1; fi
    done
    NAMES=""
}

start lint tests/lint.sh
start command tests/command.sh
start sdk tests/sdk.sh
start contributing tests/contributing.sh
for conf in modules/*/module.conf; do
    if ! grep -q '^MODULE_MAC=no' "$conf"; then
        module=$(basename "$(dirname "$conf")")
        start "module-$module" tools/module-test.sh "$module"
    fi
done
collect
if [ -d "$SDK" ]; then
    for part in bare https hls daemon install; do start "app-$part" tests/apps.sh $part; done
    collect
    if [ "${1:-}" = --all ]; then
        tests/ffmpeg.sh audio || STATUS=1
        tests/ffmpeg.sh full || STATUS=1
    fi
else
    echo "== there is no SDK at $SDK, so the builds for armv7 did not run"
fi
[ $STATUS -eq 0 ] && echo "All the tests passed." || echo "Some tests failed."
exit $STATUS
