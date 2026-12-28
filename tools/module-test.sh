#!/bin/sh
# Build and run the tests of one module, with no other module.
# So the tests also show that the module works alone.
# Usage: module-test.sh MODULE [--phone | --build-phone] [NAME]
#   --phone        runs the tests on the phone at "ssh iphone4s".
#                  PHONE names another host.
#   --build-phone  builds the tests for the phone and does not run them.
. "$(dirname "$0")/config.sh"
MODULE_NAME=${1:-}
[ -n "$MODULE_NAME" ] || die "usage: module-test.sh MODULE [--phone | --build-phone] [NAME]"
shift
TARGET=mac BUILD_ONLY=""
case "${1:-}" in
    --phone) TARGET=phone; shift ;;
    --build-phone) TARGET=phone BUILD_ONLY=yes; shift ;;
esac
PHONE=${PHONE:-iphone4s} APP_NAME="Armature-$MODULE_NAME"
export PHONE APP_NAME
load_modules "$MODULE_NAME" $TARGET
if [ $TARGET = mac ] && [ "$MODULE_MAC" != yes ]; then
    die "the module $MODULE_NAME does not run on the Mac. Use --phone or --build-phone."
fi
# shellcheck disable=SC2034  # run-tests.sh uses these variables.
RUN_DIRS="$KITDIR/modules/$MODULE_NAME/tests" RUN_FRAMEWORKS="" RUN_FLAGS="" RUN_LIBS=""
RUN_NAME="$MODULE_NAME-tests"
. "$TOOLS/run-tests.sh"
