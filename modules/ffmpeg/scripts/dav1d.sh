#!/bin/sh
# Build dav1d, the AV1 decoder of VideoLAN, as a static library for armv7
# iOS 6. ffmpeg.sh runs this script for the full profile. The AV1 decoder of
# FFmpeg needs a hardware decoder, and no armv7 device has one.
# dav1d is BSD-2-Clause.
# Meson and Ninja go into a Python environment in WORK, so the Mac does not
# change.
# In: DL, TOOLS, and WORK, a directory that has the SDK at WORK/sdk.
# Out: WORK/dav1d.
set -e

VERSION=1.5.1
SHA256=401813f1f89fa8fd4295805aa5284d9aed9bc7fc1fdbe554af4292f64cbabe21
TARBALL="$DL/dav1d-$VERSION.tar.xz"
"$TOOLS/fetch.sh" "https://downloads.videolan.org/pub/videolan/dav1d/$VERSION/dav1d-$VERSION.tar.xz" "$SHA256" "$TARBALL"
tar -C "$WORK" -xf "$TARBALL"

python3 -m venv "$WORK/venv"
"$WORK/venv/bin/pip" install -q --disable-pip-version-check meson==1.7.0 ninja==1.11.1.4
PATH="$WORK/venv/bin:$PATH"

cat >"$WORK/cross.txt" <<CROSS
[binaries]
c = 'clang'
ar = 'ar'
strip = 'strip'

[built-in options]
c_args = ['-target', 'armv7-apple-ios6.0', '-isysroot', '$WORK/sdk', '-Wno-incompatible-sysroot', '-marm']
c_link_args = ['-target', 'armv7-apple-ios6.0', '-isysroot', '$WORK/sdk', '-Wno-incompatible-sysroot']

[host_machine]
system = 'darwin'
cpu_family = 'arm'
cpu = 'armv7'
endian = 'little'
CROSS
meson setup "$WORK/dav1d-build" "$WORK/dav1d-$VERSION" --cross-file "$WORK/cross.txt" \
    --prefix="$WORK/dav1d" --libdir=lib --buildtype=release --default-library=static \
    -Denable_tools=false -Denable_tests=false -Denable_examples=false -Dbitdepths=8,16 >"$WORK/dav1d.log" 2>&1 ||
    { tail -30 "$WORK/dav1d.log" >&2; exit 1; }
ninja -C "$WORK/dav1d-build" install >"$WORK/dav1d.log" 2>&1 ||
    { grep -m 20 -B2 -A5 'error' "$WORK/dav1d.log" >&2; exit 1; }
