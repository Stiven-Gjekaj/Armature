#!/bin/sh
# Build apps for armv7 with different modules. It needs the SDK.
# Each app must have its own modules and no part of another module.
# Usage: apps.sh [bare | https | hls | daemon | install] ...
. "$(dirname "$0")/lib.sh"
A="$HOME_DIR/armature"
IOS_SDK=${IOS_SDK:-$HOME_DIR/sdks/iPhoneOS9.3.sdk}
export IOS_SDK

# make_app NAME MODULE... builds the package and unpacks it into $T/NAME/deb.
make_app() {
    NAME=$1 APP="$T/$1"
    shift
    OPTIONS=""
    for module in "$@"; do OPTIONS="$OPTIONS --module $module"; done
    # shellcheck disable=SC2086  # The names of modules have no spaces.
    check "$NAME: new" "$A" new "$NAME" "$APP" --id "io.example.$NAME" $OPTIONS
}
build_app() {
    check "$NAME: deb.sh" "$APP/kit/tools/deb.sh"
    check "$NAME: unpack" dpkg-deb -R "$APP/build/io.example.${NAME}_0.1.0_iphoneos-arm.deb" "$APP/deb"
    BUNDLE="$APP/deb/Applications/$NAME.app"
    check_program "$BUNDLE/$NAME"
}
check_program() {
    lipo -info "$1" >"$T/file"
    check "$NAME: the program is armv7" has armv7 "$T/file"
    otool -l "$1" >"$T/load"
    minimum() { grep -A2 -e LC_VERSION_MIN_IPHONEOS "$T/load" | grep -q 'version 6.0'; }
    check "$NAME: the program is for iOS 6.0" minimum
    codesign -dvvv "$1" 2>"$T/sign"
    check "$NAME: SHA-1 is in the signature" has 'Hash choices=sha1,sha256' "$T/sign"
    nm "$1" >"$T/symbols"
    # iOS 6 does not have these functions.
    for name in _clock_gettime ___extendhfsf2 _os_unfair_lock_lock _getentropy; do
        check "$NAME: no import of $name" has_not "U $name" "$T/symbols"
    done
}

[ $# -gt 0 ] || set -- bare https hls daemon install
for part in "$@"; do
    case "$part" in
        bare)
            make_app bare
            build_app
            check "bare: no TLS" has_not mbedtls "$T/symbols"
            check "bare: no HLS server" has_not AMHLSServer "$T/symbols"
            check "bare: no certificates" absent "$BUNDLE/cacert.pem"
            check "bare: version of app.conf" has '<string>0.1.0</string>' "$BUNDLE/Info.plist"
            check "bare: postinst" [ -x "$APP/deb/DEBIAN/postinst" ]
            check "bare: control" has 'Package: io.example.bare' "$APP/deb/DEBIAN/control"
            ;;
        https)
            make_app https https
            build_app
            check "https: TLS" has _mbedtls_ssl_handshake "$T/symbols"
            check "https: certificates" [ -s "$BUNDLE/cacert.pem" ]
            check "https: license" [ -s "$BUNDLE/mbedTLS-LICENSE.txt" ]
            check "https: no HLS server" has_not AMHLSServer "$T/symbols"
            check "https: no FFmpeg" absent "$BUNDLE/libamffmpeg.dylib"
            check "https: no FFmpeg module" absent "$APP/kit/modules/ffmpeg"
            # The module also builds its tests for the phone.
            check "https: tests for the phone" "$APP/kit/tools/module-test.sh" https --build-phone
            ;;
        hls)
            make_app hls hls
            build_app
            check "hls: server" has AMHLSServer "$T/symbols"
            check "hls: no TLS" has_not mbedtls "$T/symbols"
            check "hls: no certificates" absent "$BUNDLE/cacert.pem"
            ;;
        daemon)
            make_app withd
            mkdir -p "$APP/src/daemon" "$APP/src/service"
            cat >"$APP/src/service/Service.m" <<'M'
#import <Foundation/Foundation.h>
NSString *ServiceName(void) { return @"service"; }
M
            cat >"$APP/src/daemon/main.m" <<'M'
#import <Foundation/Foundation.h>
#import "Counter.h"
NSString *ServiceName(void);
int main(void) {
    @autoreleasepool { NSLog(@"%@ %@", ServiceName(), [[Counter new] text]); }
    return 0;
}
M
            cat >"$APP/tests/ServiceTests.m" <<'M'
#import "AMTest.h"
NSString *ServiceName(void);
AM_TEST(test_service) { AM_EQUAL(ServiceName(), @"service"); }
M
            echo '<plist version="1.0"><dict/></plist>' >"$APP/io.example.withdd.plist"
            cat >>"$APP/app.conf" <<'C'
DAEMON=withdd
DAEMON_PLIST=io.example.withdd.plist
DAEMON_CORE_DIRS=src/service
DAEMON_DIRS=src/daemon
C
            check "withd: the tests have the code of the daemon" "$APP/kit/tools/test.sh" test_service
            build_app
            check "withd: the app has no code of the daemon" has_not ServiceName "$T/symbols"
            check_program "$APP/deb/usr/libexec/withdd"
            check "withd: the daemon has its code" has ServiceName "$T/symbols"
            check "withd: launchd file" [ -f "$APP/deb/Library/LaunchDaemons/io.example.withdd.plist" ]
            check "withd: postinst starts the daemon" has 'LABEL=io.example.withdd' "$APP/deb/DEBIAN/postinst"
            check "withd: prerm stops the daemon" has 'killall withdd' "$APP/deb/DEBIAN/prerm"
            ;;
        install)
            # ssh and scp of the test write their arguments to a file. No
            # phone takes part.
            make_app install
            mkdir -p "$T/bin"
            for name in ssh scp; do
                printf '#!/bin/sh\necho "%s $*" >>"$PHONE_LOG"\n' "$name" >"$T/bin/$name"
                chmod +x "$T/bin/$name"
            done
            echo 'PHONE=testphone' >>"$APP/app.conf"
            PHONE_LOG="$T/phone.log" PATH="$T/bin:$PATH" check "install: install.sh" "$APP/kit/tools/install.sh"
            check "install: copies the package" has "scp -q" "$T/phone.log"
            check "install: installs it" has "dpkg -i /tmp/io.example.install.deb" "$T/phone.log"
            check "install: opens the app" has "open io.example.install" "$T/phone.log"
            check "install: takes the lock" has "> /tmp/phone.lock" "$T/phone.log"
            check "install: gives the lock back" has "rm -f /tmp/phone.lock" "$T/phone.log"
            check "install: uses the host of app.conf" has_not iphone4s "$T/phone.log"
            ;;
        *) echo "apps.sh does not know $part" >&2; exit 2 ;;
    esac
done
finish
