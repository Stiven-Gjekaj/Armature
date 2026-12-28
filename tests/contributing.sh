#!/bin/sh
# Make the example module from the text of CONTRIBUTING.md, and run it.
# A file in the text is a line with only `PATH`: and then a block of code.
. "$(dirname "$0")/lib.sh"
cd "$HOME_DIR"
mkdir "$T/kit"
cp -R armature VERSION LICENSE THIRD-PARTY.md README.md tools testing docs template modules "$T/kit/"
rm -rf "$T/kit/modules/gzip"
awk -v root="$T/kit" '
    /^`modules\/[^`]*`:$/ { split($0, part, "`"); file = root "/" part[2]; next }
    /^```/ && inside { inside = 0; close(file); file = ""; next }
    /^```/ && file != "" {
        directory = file
        sub(/\/[^\/]*$/, "", directory)
        system("mkdir -p \"" directory "\"")
        inside = 1
        next
    }
    inside { print > file }
' CONTRIBUTING.md

for file in module.conf README.md src/AMGzip.h src/AMGzip.m tests/AMGzipTests.m; do
    check "the page has $file" [ -s "$T/kit/modules/gzip/$file" ]
done
check "the tests of the module pass" "$T/kit/tools/module-test.sh" gzip
check "the page has the correct result" has "    $(tail -1 "$T/output")" CONTRIBUTING.md
"$T/kit/armature" modules >"$T/list"
check "armature lists the module" has 'gzip       Make and read gzip data' "$T/list"
export IOS_SDK="${IOS_SDK:-$HOME_DIR/sdks/iPhoneOS9.3.sdk}"
if [ -d "$IOS_SDK" ]; then
    check "new" "$T/kit/armature" new GzipDemo "$T/demo" --module gzip
    check "deb.sh" "$T/demo/kit/tools/deb.sh"
    nm "$T/demo/build/GzipDemo.app/GzipDemo" >"$T/symbols"
    check "the app has the module" has _AMGunzip "$T/symbols"
fi
finish
