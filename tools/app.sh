#!/bin/sh
# Build the app into build/NAME.app, and the daemon when there is one.
# Usage: app.sh [--debug]
# With --debug, the compiler also gets DEBUG_FLAGS of app.conf.
# shellcheck disable=SC2086,SC2046  # The lists have no spaces inside.
. "$(dirname "$0")/config.sh"
load_app
need_sdk
load_modules "$MODULES" phone

case "${1:-}" in
    "") ;;
    --debug) CFLAGS="$CFLAGS $DEBUG_FLAGS" ;;
    *) die "usage: app.sh [--debug]" ;;
esac

APP="build/$APP_NAME.app"
rm -rf "$APP"
mkdir -p "$APP"
DIRS="$CORE_DIRS $PHONE_DIRS $UI_DIRS"
"$TOOLS/build.sh" "$APP/$APP_NAME" $CFLAGS $(includes_of $DIRS) $MOD_CFLAGS \
    $(sources_in $DIRS $MOD_DIRS) $MOD_LINK $LIBS \
    $(frameworks_of Foundation $CORE_FRAMEWORKS $PHONE_FRAMEWORKS $UI_FRAMEWORKS $MOD_FRAMEWORKS)

# Each file in resources/ goes into the app. The names, the version, and the
# bundle ID in Info.plist come from app.conf.
cp resources/* "$APP/"
for path in $MOD_DYLIBS $MOD_FILES; do cp "$path" "$APP/"; done
for path in licenses/*; do
    if [ -f "$path" ]; then cp "$path" "$APP/"; fi
done
PLIST="$APP/Info.plist"
[ -f "$PLIST" ] || die "there is no resources/Info.plist"
set_key() { plutil -replace "$1" -string "$2" "$PLIST"; }
set_key CFBundleName "$APP_NAME"
set_key CFBundleExecutable "$APP_NAME"
set_key CFBundleIdentifier "$BUNDLE_ID"
set_key CFBundleShortVersionString "$VERSION"
set_key CFBundleVersion "$VERSION"
printf 'APPL????' >"$APP/PkgInfo"

if [ -n "$DAEMON" ]; then
    # The daemon is one file in /usr/libexec, so it cannot load a dylib of
    # the app bundle.
    load_modules "$DAEMON_MODULES" phone
    [ -z "$MOD_DYLIBS" ] || die "a daemon cannot use a module that has a dylib"
    DIRS="$CORE_DIRS $DAEMON_CORE_DIRS $DAEMON_PHONE_DIRS $DAEMON_DIRS"
    "$TOOLS/build.sh" "build/$DAEMON" $CFLAGS $(includes_of $DIRS) $MOD_CFLAGS \
        $(sources_in $DIRS $MOD_DIRS) $MOD_LINK $LIBS \
        $(frameworks_of Foundation $CORE_FRAMEWORKS $DAEMON_FRAMEWORKS $MOD_FRAMEWORKS)
fi
echo "$ROOT/$APP"
