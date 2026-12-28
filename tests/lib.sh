# shellcheck shell=sh
# The common part of the tests of the kit. Each test reads this file with ".".
set -e

HOME_DIR=$(cd "$(dirname "$0")/.." && pwd)
# A space in the path is part of the test.
T=$(mktemp -d "${TMPDIR:-/tmp}/armature test.XXXXXX")
trap 'rm -rf "$T"' EXIT
export ARMATURE_DL="${ARMATURE_DL:-$HOME_DIR/build/dl}"
FAILURES=0
CHECKS=0

# check TEXT COMMAND... fails when the command fails.
check() {
    TEXT=$1
    shift
    CHECKS=$((CHECKS + 1))
    if ! "$@" >"$T/output" 2>&1; then
        FAILURES=$((FAILURES + 1))
        echo "FAIL $TEXT"
        sed 's/^/    /' "$T/output" | tail -20
    fi
}

# refuse TEXT WORDS COMMAND... fails when the command passes, or when its
# output does not have WORDS.
refuse() {
    TEXT=$1 WORDS=$2
    shift 2
    CHECKS=$((CHECKS + 1))
    if "$@" >"$T/output" 2>&1; then
        FAILURES=$((FAILURES + 1))
        echo "FAIL $TEXT: the command passed"
    elif ! grep -qF -- "$WORDS" "$T/output"; then
        FAILURES=$((FAILURES + 1))
        echo "FAIL $TEXT: the message is not correct"
        sed 's/^/    /' "$T/output" | tail -20
    fi
}

# has TEXT FILE and has_not TEXT FILE look for a line with TEXT.
has() { grep -qF -- "$1" "$2"; }
has_not() { ! grep -qF -- "$1" "$2"; }
absent() { [ ! -e "$1" ]; }

finish() {
    echo "$(basename "$0" .sh): $CHECKS checks, $FAILURES failed"
    [ "$FAILURES" -eq 0 ]
}
