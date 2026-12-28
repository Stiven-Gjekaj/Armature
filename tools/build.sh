#!/bin/sh
# Build one armv7 program for iOS 6.
# Usage: build.sh OUTPUT [OPTION | SOURCE.m | SOURCE.c | LIBRARY] ...
#   -I DIR and -D NAME    for the compiler, as one word: -Isrc/core
#   -framework NAME, -L, -l, -Wl, and files that end in .a or .dylib
#                         for the linker
# Put each -I and -D option before the sources that need it.
# A path is relative to the app and has no space.
#
# The script compiles each source with ARC, then links without ARC.
# The link step has no -fobjc-arc, so clang does not ask for libarclite.
# All code is ARM mode (-marm). The new Apple linker makes Thumb code that
# crashes on iOS 6 before main starts.
# shellcheck disable=SC2086  # The lists of options have no spaces inside.
. "$(dirname "$0")/config.sh"
need_sdk

[ $# -ge 2 ] || die "usage: build.sh OUTPUT [OPTION | SOURCE] ..."
OUT=$1
shift

compile() {
    clang -target armv7-apple-ios6.0 -isysroot "$SDK" -Wno-incompatible-sysroot \
        -marm -Os -Wall -Werror=unguarded-availability $FLAGS "$@"
}

FLAGS="" OBJECTS="" LINK=""
# Each program has its own objects, because two programs can compile one
# source with different options.
DIR="build/obj/$(basename "$OUT")"
rm -rf "$DIR"
mkdir -p "$DIR"
while [ $# -gt 0 ]; do
    case "$1" in
        -I* | -D*) FLAGS="$FLAGS $1" ;;
        -framework)
            LINK="$LINK -framework $2"
            shift
            ;;
        -l* | -L* | -Wl,* | *.dylib | *.a) LINK="$LINK $1" ;;
        *.m | *.c)
            object="$DIR/$(echo "${1%.*}" | sed 's|^\./||; s|/|_|g').o"
            case "$1" in
                *.m) compile -fobjc-arc -c "$1" -o "$object" ;;
                *.c) compile -c "$1" -o "$object" ;;
            esac
            OBJECTS="$OBJECTS $object"
            ;;
        *) die "build.sh does not know $1" ;;
    esac
    shift
done

# The stub of liblaunch in the SDK gives a warning in each link. Hide only
# that line, and keep the status of the linker.
STATUS=0
clang -target armv7-apple-ios6.0 -isysroot "$SDK" -Wno-incompatible-sysroot \
    $OBJECTS $LINK -o "$OUT" 2>"$DIR/link.log" || STATUS=$?
grep -v 'liblaunch.dylib' "$DIR/link.log" >&2 || true
exit $STATUS
