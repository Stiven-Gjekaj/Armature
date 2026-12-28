#!/bin/sh
# Render the icon, the launch images, and the other images of app.conf from
# their SVG files into resources/.
# The PNG files are in git, so that a build does not need rsvg-convert.
# Usage: icons.sh
. "$(dirname "$0")/config.sh"
load_app
command -v rsvg-convert >/dev/null || die "there is no rsvg-convert. Run: brew install librsvg"
mkdir -p resources

# render SVG NAME WIDTH HEIGHT writes NAME.png and NAME@2x.png.
render() {
    [ -f "$1" ] || die "there is no $1"
    rsvg-convert -w "$3" -h "$4" "$1" -o "resources/$2.png"
    rsvg-convert -w "$(($3 * 2))" -h "$(($4 * 2))" "$1" -o "resources/$2@2x.png"
}

render "$ICON" Icon 57 57
render "$LAUNCH" Default 320 480
# iOS 6 uses only the alpha channel of a tab bar icon.
for name in $TAB_ICONS; do render "assets/tabs/$name.svg" "Tab-$name" 30 30; done
# Each entry of IMAGES is FILE.svg:NAME:SIZE. SIZE is in points.
for entry in $IMAGES; do
    size=${entry##*:}
    rest=${entry%:*}
    render "${rest%%:*}" "${rest##*:}" "$size" "$size"
done
