#!/bin/sh
# Test the armature command, and the tools that do not need the SDK.
. "$(dirname "$0")/lib.sh"
A="$HOME_DIR/armature"
export IOS_SDK="$T/none.sdk"

check "new makes an app" "$A" new Bare "$T/bare"
check "the name is in app.conf" has 'APP_NAME=Bare' "$T/bare/app.conf"
check "the name is in Info.plist" has '<string>Bare</string>' "$T/bare/resources/Info.plist"
no_marks() { ! grep -rn '@[A-Z]*@' "$T/bare" --include=app.conf --include=README.md --include=Info.plist; }
check "no placeholder stays" no_marks
check "a bare app has no module" absent "$T/bare/kit/modules"
check "the tests of a new app pass" "$T/bare/kit/tools/test.sh"
refuse "a filter with no test fails" "0 tests" "$T/bare/kit/tools/test.sh" no_such_test
refuse "a build with no SDK tells where to get it" "https://github.com/theos/sdks" "$T/bare/kit/tools/app.sh"

refuse "new keeps a directory with files" "is not empty" "$A" new Bare "$T/bare"
refuse "new refuses a bad name" "only letters" "$A" new "Bad Name" "$T/bad"
refuse "new refuses a bad ID" "lower case" "$A" new Bad "$T/bad" --id io.Example.bad
refuse "new refuses a bad ID in a UTF-8 locale" "lower case" \
    env LC_ALL=en_US.UTF-8 "$A" new Bad "$T/bad" --id io.Example.bad
refuse "new refuses an unknown module" "no module nothing" "$A" new Bad "$T/bad" --module nothing
check "a refused command makes nothing" absent "$T/bad"

check "add adds a module" "$A" add "$T/bare" hls
check "app.conf has the module" has 'MODULES="hls"' "$T/bare/app.conf"
check "only this module is there" [ "$(ls "$T/bare/kit/modules")" = hls ]
check "the tests pass with the module" "$T/bare/kit/tools/test.sh"
check "the tests of the module operate in the app" "$T/bare/kit/tools/module-test.sh" hls
refuse "add adds a module one time only" "already" "$A" add "$T/bare" hls

check "update operates" "$A" update "$T/bare"
mkdir -p "$T/bare/kit/modules/own/src"
echo "# A module of the app." >"$T/bare/kit/modules/own/module.conf"
check "update keeps a module of the app" "$A" update "$T/bare"
check "the module of the app is there" [ -f "$T/bare/kit/modules/own/module.conf" ]
echo "# a change" >>"$T/bare/kit/tools/app.sh"
refuse "update keeps a changed tool" "tools/app.sh" "$A" update "$T/bare"

# app.conf with bad values.
bad_conf() {
    cp "$T/bare/app.conf" "$T/bare/good.conf"
    echo "$1" >>"$T/bare/app.conf"
    refuse "app.conf refuses $1" "$2" "$T/bare/kit/tools/test.sh"
    refuse "app.conf refuses $1 in a UTF-8 locale" "$2" env LC_ALL=en_US.UTF-8 "$T/bare/kit/tools/test.sh"
    mv "$T/bare/good.conf" "$T/bare/app.conf"
}
bad_conf 'APP_NAME="A B"' "APP_NAME"
bad_conf 'BUNDLE_ID=' "BUNDLE_ID"
bad_conf 'BUNDLE_ID=io.Example.app' "lower case"
bad_conf 'VERSION=1.0-beta' "VERSION"
bad_conf 'MODULES=nothing' "no module nothing"
bad_conf 'DAEMON=xd' "DAEMON_PLIST"

# fetch.sh refuses a file with a wrong SHA-256.
# curl does not accept a space in a URL.
URL="file://$(echo "$T/file" | sed 's/ /%20/g')"
echo one >"$T/file"
good=$(shasum -a 256 "$T/file" | cut -d' ' -f1)
check "fetch accepts the correct SHA-256" "$HOME_DIR/tools/fetch.sh" "$URL" "$good" "$T/dl/good"
echo two >"$T/file"
refuse "fetch refuses a wrong SHA-256" "is wrong" "$HOME_DIR/tools/fetch.sh" "$URL" "$good" "$T/dl/bad"
finish
