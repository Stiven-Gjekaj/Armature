#!/bin/sh
# Make the files of a release from the last commit into build/release/.
# Usage: release.sh TAG
# It stops when the tag, VERSION, and CHANGELOG.md do not agree.
set -e
cd "$(dirname "$0")/.."
VERSION=$(cat VERSION)
[ "$1" = "v$VERSION" ] || { echo "release: the tag is $1, but VERSION is $VERSION" >&2; exit 1; }
NAME="armature-$VERSION"
rm -rf build/release
mkdir -p build/release
awk -v v="$VERSION" '/^## / { on = ($2 == v); next } on' CHANGELOG.md >build/release/notes.md
grep -q '[^[:space:]]' build/release/notes.md || { echo "release: CHANGELOG.md has no entry for $VERSION" >&2; exit 1; }
git archive --format=tar.gz --prefix="$NAME/" -o "build/release/$NAME.tar.gz" HEAD
cd build/release
shasum -a 256 "$NAME.tar.gz" >"$NAME.tar.gz.sha256"
