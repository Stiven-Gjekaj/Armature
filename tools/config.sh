# shellcheck shell=sh
# The common part of the tools. Each tool reads this file with ".".
# It finds the kit and the app, reads app.conf, and reads the modules.
#
#   KIT      the directory of the kit
#   ROOT     the directory of the app, or of the kit when there is no app
#   KITDIR   the kit relative to ROOT: "kit" in an app, "." in the kit itself
#   SDK      the iOS 9.3 SDK
#
# Each tool works in ROOT with relative paths. So a space in the path of the
# app does not split a word.
# shellcheck disable=SC2034  # The tools use these variables.

set -e
# In a UTF-8 locale, the range a-z of the shell also has the capital letters.
export LC_ALL=C

TOOLS=$(cd "$(dirname "$0")" && pwd)
KIT=$(dirname "$TOOLS")
if [ -f "$KIT/../app.conf" ]; then
    ROOT=$(dirname "$KIT")
    KITDIR=$(basename "$KIT")
else
    ROOT=$KIT
    KITDIR=.
fi
cd "$ROOT"
SDK=${IOS_SDK:-$ROOT/sdks/iPhoneOS9.3.sdk}
export KIT ROOT SDK TOOLS

die() {
    echo "armature: $*" >&2
    exit 1
}

# Stop with a clear message when the SDK is not there or not fixed.
need_sdk() {
    [ -d "$SDK" ] || die "there is no SDK at $SDK
Get iPhoneOS9.3.sdk.tar.xz from https://github.com/theos/sdks/releases, unpack
it into sdks/, and run fix-sdk.sh one time. IOS_SDK can name another place."
    grep -q '_NSURLConnection,' "$SDK/System/Library/Frameworks/Foundation.framework/Foundation.tbd" ||
        die "the SDK is not ready. Run $KITDIR/tools/fix-sdk.sh one time."
}

# Print the Objective-C and C files in the directories, one time each.
sources_in() {
    for dir in "$@"; do
        for file in "$dir"/*.m "$dir"/*.c; do
            if [ -f "$file" ]; then echo "$file"; fi
        done
    done
}

# Print "-IDIR" for each directory that exists.
includes_of() {
    for dir in "$@"; do
        if [ -d "$dir" ]; then echo "-I$dir"; fi
    done
}

# Print "-framework NAME" for each name.
frameworks_of() {
    for name in "$@"; do echo "-framework $name"; done
}

# Read app.conf, put in the defaults, and check the values.
load_app() {
    [ -f app.conf ] || die "there is no app.conf in $ROOT"
    APP_NAME="" BUNDLE_ID="" VERSION="" DESCRIPTION="" AUTHOR="" HOMEPAGE=""
    SECTION=Utilities
    DEPENDS="firmware (>= 6.0)"
    MODULES=""
    CORE_DIRS=src/core PHONE_DIRS="" UI_DIRS=src/ui
    TEST_DIRS=tests PHONE_TEST_DIRS=""
    CORE_FRAMEWORKS="" PHONE_FRAMEWORKS="" UI_FRAMEWORKS="UIKit CoreGraphics"
    LIBS="" CFLAGS="" DEBUG_FLAGS=""
    ICON=assets/brand/icon-ios6.svg LAUNCH=assets/launch.svg TAB_ICONS="" IMAGES=""
    DAEMON="" DAEMON_DIRS="" DAEMON_CORE_DIRS="" DAEMON_PHONE_DIRS=""
    DAEMON_MODULES="" DAEMON_FRAMEWORKS="" DAEMON_PLIST=""
    FIXTURES=""
    PHONE=iphone4s
    # shellcheck disable=SC1091
    . ./app.conf
    [ -n "$APP_NAME" ] || die "app.conf has no APP_NAME"
    [ -n "$BUNDLE_ID" ] || die "app.conf has no BUNDLE_ID"
    [ -n "$VERSION" ] || die "app.conf has no VERSION"
    case "$APP_NAME" in *[!A-Za-z0-9_-]*) die "APP_NAME can have only letters, digits, - and _" ;; esac
    # BUNDLE_ID is also the name of the package, and dpkg wants lower case.
    case "$BUNDLE_ID" in *[!a-z0-9.-]*) die "BUNDLE_ID can have only lower case letters, digits, . and -" ;; esac
    case "$VERSION" in *[!0-9.]*) die "VERSION can have only digits and dots" ;; esac
    if [ -n "$DAEMON" ]; then
        [ -f "$DAEMON_PLIST" ] || die "DAEMON needs DAEMON_PLIST, the launchd file"
        [ -n "$DAEMON_DIRS" ] || die "DAEMON needs DAEMON_DIRS"
    fi
    export PHONE APP_NAME
}

# Read the module.conf of each module in $1. It fills these variables:
#   MOD_DIRS MOD_CFLAGS MOD_LINK MOD_FRAMEWORKS   for the compiler
#   MOD_DYLIBS MOD_FILES                          for the app bundle
# $2 is "phone" or "mac". A module that does not run on the Mac adds nothing
# there.
load_modules() {
    TARGET=$2
    MOD_DIRS="" MOD_CFLAGS="" MOD_LINK="" MOD_FRAMEWORKS="" MOD_DYLIBS="" MOD_FILES=""
    for module in $1; do
        dir="$KITDIR/modules/$module"
        [ -f "$dir/module.conf" ] || die "there is no module $module in $KITDIR/modules"
        out="build/modules/$module/$TARGET"
        MODULE_MAC=yes MODULE_BUILD="" MODULE_OPTIONS=""
        MODULE_INCLUDES="" MODULE_LIBRARIES="" MODULE_DYLIBS=""
        MODULE_LINK="" MODULE_FRAMEWORKS="" MODULE_RESOURCES=""
        # shellcheck disable=SC1090
        . "./$dir/module.conf"
        if [ "$TARGET" = mac ] && [ "$MODULE_MAC" != yes ]; then continue; fi
        if [ -n "$MODULE_BUILD" ]; then build_module "$module" "$dir" "$out"; fi
        if [ -d "$dir/src" ]; then
            MOD_DIRS="$MOD_DIRS $dir/src"
            MOD_CFLAGS="$MOD_CFLAGS -I$dir/src"
        fi
        for path in $MODULE_INCLUDES; do MOD_CFLAGS="$MOD_CFLAGS -I$out/$path"; done
        for path in $MODULE_LIBRARIES; do MOD_LINK="$MOD_LINK $out/$path"; done
        for path in $MODULE_DYLIBS; do
            MOD_LINK="$MOD_LINK $out/$path"
            MOD_DYLIBS="$MOD_DYLIBS $out/$path"
        done
        MOD_LINK="$MOD_LINK $MODULE_LINK"
        MOD_FRAMEWORKS="$MOD_FRAMEWORKS $MODULE_FRAMEWORKS"
        for path in $MODULE_RESOURCES; do MOD_FILES="$MOD_FILES $dir/$path"; done
        for path in "$dir"/licenses/*; do
            if [ -f "$path" ]; then MOD_FILES="$MOD_FILES $path"; fi
        done
    done
}

# Run the build script of a module, when it did not run with the same inputs.
# The script gets TARGET ("phone" or "mac") and OUT, an empty directory. It has a
# low priority, because a large library uses all the cores for minutes.
build_module() {
    if [ "$TARGET" = phone ]; then need_sdk; fi
    stamp=$({
        echo "$MODULE_OPTIONS $SDK"
        find "$2/module.conf" "$2/scripts" "$2/config" -type f 2>/dev/null | LC_ALL=C sort | while read -r file; do
            shasum -a 256 "$file"
        done
    } | shasum -a 256 | cut -d' ' -f1)
    if [ "$(cat "$3/stamp" 2>/dev/null)" = "$stamp" ]; then return; fi
    echo "armature: building the module $1 for the $TARGET" >&2
    rm -rf "$3"
    mkdir -p "$3" build/dl
    # shellcheck disable=SC2086
    MODULE="$ROOT/$2" OUT="$ROOT/$3" DL=${ARMATURE_DL:-$ROOT/build/dl} TARGET=$TARGET \
        nice sh "$2/$MODULE_BUILD" $MODULE_OPTIONS >&2 || die "the build of the module $1 failed"
    echo "$stamp" >"$3/stamp"
}
