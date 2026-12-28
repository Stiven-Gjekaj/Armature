#!/bin/sh
# Build FFmpeg for armv7 iOS 6. The tools of the kit run this script.
# The result is one dylib and its headers.
# FFmpeg is LGPL-2.1-or-later. The build has no --enable-gpl, no
# --enable-version3, and no --enable-nonfree.
# Usage: ffmpeg.sh audio | full
# In: MODULE, OUT, DL, SDK, and TOOLS.
# Out: OUT/include and OUT/libamffmpeg.dylib.
set -e

PROFILE=$1
case "$PROFILE" in
    audio | full) ;;
    *) echo "ffmpeg: FFMPEG_PROFILE is audio or full, not $PROFILE" >&2; exit 1 ;;
esac
VERSION=7.1.6
SHA256=d1406dea139dba8b99409d78222272fe25fe30cc5dad7e11c70874f45e4ed17f
TARBALL="$DL/ffmpeg-$VERSION.tar.xz"
"$TOOLS/fetch.sh" "https://ffmpeg.org/releases/ffmpeg-$VERSION.tar.xz" "$SHA256" "$TARBALL"

# The build of FFmpeg does not accept a space in a path. So it operates in a
# temporary directory, and it finds the SDK through a link.
WORK=$(mktemp -d /tmp/armature-ffmpeg.XXXXXX)
trap 'rm -rf "$WORK"' EXIT
ln -s "$SDK" "$WORK/sdk"
tar -C "$WORK" -xf "$TARBALL"
SRC="$WORK/ffmpeg-$VERSION"

# Change one file of FFmpeg, and stop when the change does not fit.
patch_file() {
    cp "$SRC/$1" "$WORK/before"
    perl -0pi -e "$2" "$SRC/$1"
    if cmp -s "$WORK/before" "$SRC/$1"; then
        echo "ffmpeg: a change does not fit $1 of FFmpeg $VERSION" >&2
        exit 1
    fi
}

# The movrelx macro puts a pointer in the non-lazy pointer section with the
# label ".Lpic". On Darwin, only an "L" label is local. The new Apple linker
# stops with an assertion when a pointer in that section has a name.
# shellcheck disable=SC2016  # The scripts of perl have their own variables.
patch_file libavutil/arm/asm.S 's/(ldpic\s+\\rd, )\.Lpic(\\@, indir=1)/$1Lnlp$2/ and s/(\.non_lazy_symbol_pointer\n)\.Lpic\\@:/$1Lnlp\\@:/'

# The NEON synthesis filter of DTS keeps a pointer in r9 across a call to a
# C function. On iOS, r9 is a scratch register, so the C function can change
# it, and the decoder then crashes. Save r9 around the call.
# shellcheck disable=SC2016
patch_file libavcodec/arm/synth_filter_neon.S 's/(VFP     vpush           \{d0\}\n)(        blx             r12\n)(VFP     vpop            \{d0\}\n)/        push            {r9}\n$1$2$3        pop             {r9}\n/'

TARGET_FLAGS="-target armv7-apple-ios6.0 -isysroot $WORK/sdk -Wno-incompatible-sysroot"
CFLAGS="$TARGET_FLAGS -marm -mfpu=neon"
JOIN=""
if [ "$PROFILE" = audio ]; then
    set -- --disable-everything --disable-swscale --disable-zlib --disable-network \
        --enable-protocol=file \
        --enable-demuxer=flac,ogg,ape,wv,matroska \
        --enable-decoder=flac,opus,vorbis,ape,wavpack \
        --enable-parser=flac,opus,vorbis
else
    WORK="$WORK" sh "$MODULE/scripts/dav1d.sh"
    # configure asks pkg-config for libxml2 and dav1d. The SDK has libxml2 but
    # no .pc file, so a small script gives the answers.
    cat >"$WORK/pkg-config" <<PC
#!/bin/sh
case "\$*" in
    *dav1d*--cflags* | *--cflags*dav1d*) echo "-I$WORK/dav1d/include" ;;
    *dav1d*--libs* | *--libs*dav1d*) echo "-L$WORK/dav1d/lib -ldav1d" ;;
    *dav1d*--modversion* | *--modversion*dav1d*) echo "1.5.1" ;;
    *--cflags*) echo "-I$WORK/sdk/usr/include/libxml2" ;;
    *--libs*) echo "-lxml2" ;;
    *--modversion*) echo "2.9.0" ;;
esac
exit 0
PC
    chmod +x "$WORK/pkg-config"
    CFLAGS="$CFLAGS -I$WORK/sdk/usr/include/libxml2"
    # The app opens each URL itself with the io_open hook, so FFmpeg has no
    # TLS. The HLS and DASH demuxers check that an http protocol exists
    # before they call the hook, so the http protocol stays in the build.
    set -- --pkg-config="$WORK/pkg-config" \
        --disable-protocols --enable-protocol=file,http,tcp \
        --disable-encoders --enable-encoder=aac \
        --disable-muxers --enable-muxer=mpegts \
        --enable-libxml2 --enable-zlib --enable-libdav1d
    JOIN="$WORK/libswscale.a $WORK/dav1d/lib/libdav1d.a -lz -lxml2"
fi

mkdir "$WORK/build"
cd "$WORK/build"
"$SRC/configure" \
    --prefix="$WORK/install" \
    --enable-cross-compile --target-os=darwin --arch=arm --cpu=cortex-a9 \
    --cc=clang --as=clang --extra-cflags="$CFLAGS" --extra-ldflags="$TARGET_FLAGS" \
    --enable-static --disable-shared --enable-pic \
    --disable-programs --disable-doc --disable-debug \
    --disable-avdevice --disable-avfilter --disable-postproc \
    --disable-videotoolbox --disable-audiotoolbox --disable-securetransport \
    --disable-sdl2 --disable-xlib --disable-bzlib --disable-lzma --disable-iconv \
    --disable-hwaccels --disable-indevs --disable-outdevs --disable-filters \
    "$@" >"$OUT/configure.log" 2>&1 || { tail -30 "$OUT/configure.log" >&2; exit 1; }

# The 9.3 SDK has clock_gettime, but iOS 6 does not have it.
sed -i '' 's/^#define HAVE_CLOCK_GETTIME 1/#define HAVE_CLOCK_GETTIME 0/' config.h

if [ "$PROFILE" = full ]; then
    # The https protocol needs a TLS library. The app never lets FFmpeg open a
    # URL, so the https protocol only has to exist for the check of the
    # demuxers. Turn it on without TLS.
    sed -i '' 's/^#define CONFIG_HTTPS_PROTOCOL 0/#define CONFIG_HTTPS_PROTOCOL 1/' config_components.h
    sed -i '' 's/^    &ff_http_protocol,/&\
    \&ff_https_protocol,/' libavformat/protocol_list.c
    grep -q 'ff_https_protocol' libavformat/protocol_list.c
fi

make -j"$(sysctl -n hw.ncpu)" >"$OUT/make.log" 2>&1 || { grep -m 20 -B2 -A5 'error' "$OUT/make.log" >&2; exit 1; }
make install >/dev/null
cp -R "$WORK/install/include" "$OUT/include"

# Join the static libraries into one dylib. The app loads it from its bundle.
L="$WORK/install/lib"
if [ "$PROFILE" = full ]; then
    # libswscale and libavcodec both have half2float.o. Keep one of them.
    cp "$L/libswscale.a" "$WORK/libswscale.a"
    ar d "$WORK/libswscale.a" half2float.o
fi
# shellcheck disable=SC2086  # The lists have no spaces inside.
clang $TARGET_FLAGS -marm -Os -c "$MODULE/config/builtins.c" -o "$WORK/builtins.o"
# shellcheck disable=SC2086
clang $TARGET_FLAGS -dynamiclib "$WORK/builtins.o" \
    -install_name @executable_path/libamffmpeg.dylib \
    -Wl,-all_load "$L/libavformat.a" "$L/libavcodec.a" "$L/libswresample.a" "$L/libavutil.a" $JOIN \
    -framework CoreFoundation -framework Foundation \
    -o "$OUT/libamffmpeg.dylib" 2>"$OUT/link.log" || { cat "$OUT/link.log" >&2; exit 1; }
