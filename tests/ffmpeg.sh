#!/bin/sh
# Build one profile of FFmpeg for armv7, and check the dylib. It needs the SDK
# and some minutes.
# Usage: ffmpeg.sh audio | full
. "$(dirname "$0")/lib.sh"
PROFILE=${1:-audio}
IOS_SDK=${IOS_SDK:-$HOME_DIR/sdks/iPhoneOS9.3.sdk}
export IOS_SDK FFMPEG_PROFILE="$PROFILE"

# An app of its own, so that two profiles can build at the same time.
check "new" "$HOME_DIR/armature" new Player "$T/app" --module ffmpeg
echo "FFMPEG_PROFILE=$PROFILE" >>"$T/app/app.conf"
cat >"$T/app/src/core/Codec.m" <<'M'
#import <Foundation/Foundation.h>
#if TARGET_OS_IPHONE
#include <libavcodec/avcodec.h>
const char *CodecLicense(void) { return avcodec_license(); }
#endif
M
check "the tests on the Mac do not need FFmpeg" "$T/app/kit/tools/test.sh"
check "deb.sh" "$T/app/kit/tools/deb.sh"
APP="$T/app/build/deb/Applications/Player.app"
DYLIB="$APP/libamffmpeg.dylib"
check "the tests for the phone link" "$T/app/kit/tools/module-test.sh" ffmpeg --build-phone

lipo -info "$DYLIB" >"$T/file"
check "armv7" has armv7 "$T/file"
otool -D "$DYLIB" >"$T/name"
check "install name" has '@executable_path/libamffmpeg.dylib' "$T/name"
otool -L "$APP/Player" >"$T/links"
check "the app loads the dylib" has '@executable_path/libamffmpeg.dylib' "$T/links"
codesign -dvvv "$DYLIB" 2>"$T/sign"
check "SHA-1 is in the signature" has 'Hash choices=sha1,sha256' "$T/sign"
strings -a "$DYLIB" >"$T/strings"
check "LGPL" has 'LGPL version 2.1 or later' "$T/strings"
for option in --enable-gpl --enable-version3 --enable-nonfree; do
    check "no $option" has_not "$option" "$T/strings"
done
nm "$DYLIB" >"$T/symbols"
for name in _clock_gettime ___extendhfsf2; do
    check "no import of $name" has_not "U $name" "$T/symbols"
done
check "FLAC" has _ff_flac_decoder "$T/symbols"
check "FFmpeg license" [ -s "$APP/FFmpeg-LGPL-2.1.txt" ]
if [ "$PROFILE" = audio ]; then
    check "no H.264 in audio" has_not _ff_h264_decoder "$T/symbols"
    check "no dav1d in audio" has_not _dav1d_open "$T/symbols"
    check "no network in audio" has_not _ff_tcp_protocol "$T/symbols"
else
    check "H.264 in full" has _ff_h264_decoder "$T/symbols"
    check "dav1d in full" has _dav1d_open "$T/symbols"
    check "https in full" has _ff_https_protocol "$T/symbols"
    check "DASH in full" has _ff_dash_demuxer "$T/symbols"
fi
echo "$PROFILE: $(du -h "$DYLIB" | cut -f1)"
finish
