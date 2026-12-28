#!/bin/sh
# Build the Cydia package into build/.
# Usage: deb.sh [--debug]
# packaging/ in the app can hold preinst, postinst, prerm, and postrm. They
# replace the scripts of the kit with the same name.
. "$(dirname "$0")/config.sh"
load_app
command -v dpkg-deb >/dev/null || die "there is no dpkg-deb. Run: brew install dpkg"
"$TOOLS/app.sh" "$@" >/dev/null

# iOS 6 reads only the first code directory, so SHA-1 must be first.
sign() {
    codesign -s - --digest-algorithm=sha1,sha256 -f "$1" 2>/dev/null || die "codesign failed for $1"
}

STAGE=build/deb
rm -rf "$STAGE"
mkdir -p "$STAGE/DEBIAN" "$STAGE/Applications"
cp -R "build/$APP_NAME.app" "$STAGE/Applications/"
APP="$STAGE/Applications/$APP_NAME.app"
for file in "$APP"/*.dylib "$APP/$APP_NAME"; do
    if [ -f "$file" ]; then sign "$file"; fi
done
chmod 755 "$APP/$APP_NAME"

SCRIPTS="postinst postrm"
LABEL=""
if [ -n "$DAEMON" ]; then
    SCRIPTS="$SCRIPTS prerm"
    LABEL=$(basename "$DAEMON_PLIST" .plist)
    mkdir -p "$STAGE/usr/libexec" "$STAGE/Library/LaunchDaemons"
    cp "build/$DAEMON" "$STAGE/usr/libexec/$DAEMON"
    sign "$STAGE/usr/libexec/$DAEMON"
    chmod 755 "$STAGE/usr/libexec/$DAEMON"
    cp "$DAEMON_PLIST" "$STAGE/Library/LaunchDaemons/$LABEL.plist"
    # launchd refuses a file that others can write.
    chmod 644 "$STAGE/Library/LaunchDaemons/$LABEL.plist"
fi
for name in $SCRIPTS; do
    source="$TOOLS/packaging/$name"
    if [ -n "$DAEMON" ] && [ -f "$source-daemon" ]; then source="$source-daemon"; fi
    sed "s/@DAEMON@/$DAEMON/g; s/@LABEL@/$LABEL/g" "$source" >"$STAGE/DEBIAN/$name"
done
for name in preinst postinst prerm postrm; do
    if [ -f "packaging/$name" ]; then cp "packaging/$name" "$STAGE/DEBIAN/$name"; fi
    if [ -f "$STAGE/DEBIAN/$name" ]; then chmod 755 "$STAGE/DEBIAN/$name"; fi
done

{
    echo "Package: $BUNDLE_ID"
    echo "Name: $APP_NAME"
    echo "Version: $VERSION"
    echo "Architecture: iphoneos-arm"
    echo "Description: ${DESCRIPTION:-$APP_NAME}"
    if [ -n "$AUTHOR" ]; then
        echo "Maintainer: $AUTHOR"
        echo "Author: $AUTHOR"
    fi
    echo "Section: $SECTION"
    echo "Depends: $DEPENDS"
    if [ -n "$HOMEPAGE" ]; then echo "Homepage: $HOMEPAGE"; fi
    echo "Icon: file:///Applications/$APP_NAME.app/Icon@2x.png"
} >"$STAGE/DEBIAN/control"
xattr -cr "$STAGE"

# The dpkg of Cydia on iOS 6 reads gzip, not xz or zstd.
DEB="build/${BUNDLE_ID}_${VERSION}_iphoneos-arm.deb"
dpkg-deb -Zgzip --root-owner-group -b "$STAGE" "$DEB" >/dev/null
echo "$ROOT/$DEB"
