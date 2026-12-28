#!/bin/sh
# Test fix-sdk.sh with a small copy of the stubs of the SDK.
. "$(dirname "$0")/lib.sh"
export IOS_SDK="$T/small.sdk"
FOUNDATION="$IOS_SDK/System/Library/Frameworks/Foundation.framework"
mkdir -p "$FOUNDATION" "$IOS_SDK/usr/lib/system"
cat >"$FOUNDATION/Foundation.tbd" <<'TBD'
---
archs:           [ armv7, armv7s, arm64, i386, x86_64 ]
exports:
  - archs:           [ armv7, i386 ]
    objc-classes:    [ _NSArray, _NSString ]
...
TBD
cat >"$IOS_SDK/usr/lib/system/libsystem_c.tbd" <<'TBD'
---
archs:           [ armv7, x86_64 ]
exports:
  - archs:           [ armv7 ]
    symbols:         [ _abort, _strlen ]
...
TBD
refuse "a build refuses an SDK that is not fixed" "fix-sdk.sh" "$HOME_DIR/tools/build.sh" "$T/out" "$T/a.m"
check "fix-sdk.sh operates" "$HOME_DIR/tools/fix-sdk.sh"
check "the simulator archs are gone" has_not i386 "$FOUNDATION/Foundation.tbd"
check "the device archs stay" has 'archs:           [ armv7, armv7s, arm64 ]' "$FOUNDATION/Foundation.tbd"
check "NSURLConnection is in Foundation" has '_NSURLConnection,' "$FOUNDATION/Foundation.tbd"
check "memcpy is in libsystem_c" has '_memcpy,' "$IOS_SDK/usr/lib/system/libsystem_c.tbd"
check "liblaunch has a stub" has '/usr/lib/system/liblaunch.dylib' "$IOS_SDK/usr/lib/system/liblaunch.tbd"
cp -R "$IOS_SDK" "$T/before"
check "a second run operates" "$HOME_DIR/tools/fix-sdk.sh"
check "a second run changes nothing" diff -r "$T/before" "$IOS_SDK"
finish
