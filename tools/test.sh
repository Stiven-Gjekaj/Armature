#!/bin/sh
# Build and run the tests of the app.
# Usage: test.sh [--phone] [NAME]
# With no option, the tests in TEST_DIRS operate on this Mac.
# With --phone, the tests in TEST_DIRS and PHONE_TEST_DIRS operate on the phone.
# NAME runs only the tests with NAME in their name.
# AM_LIVE=1 also runs the tests that use the network.
# shellcheck disable=SC2086,SC2046  # The lists have no spaces inside.
. "$(dirname "$0")/config.sh"
load_app

TARGET=mac
if [ "${1:-}" = "--phone" ]; then
    TARGET=phone
    shift
fi
load_modules "$MODULES" $TARGET
if [ $TARGET = mac ]; then
    CODE="$CORE_DIRS $DAEMON_CORE_DIRS"
    TESTS="$TEST_DIRS"
else
    CODE="$CORE_DIRS $DAEMON_CORE_DIRS $PHONE_DIRS $DAEMON_PHONE_DIRS"
    TESTS="$TEST_DIRS $PHONE_TEST_DIRS"
    CORE_FRAMEWORKS="$CORE_FRAMEWORKS $PHONE_FRAMEWORKS $DAEMON_FRAMEWORKS"
fi
RUN_DIRS="$CODE $TESTS" RUN_FRAMEWORKS="$CORE_FRAMEWORKS" RUN_FLAGS="$CFLAGS" RUN_LIBS="$LIBS"
RUN_NAME="$APP_NAME-tests"
. "$TOOLS/run-tests.sh"
