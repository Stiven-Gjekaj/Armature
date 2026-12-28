#!/bin/sh
# Build mbedTLS as one static library. The tools of the kit run this script.
# The TLS of iOS 6 has no AES-GCM and no ChaCha20, and many servers accept
# only these ciphers now.
# mbedTLS is Apache-2.0 OR GPL-2.0-or-later. The kit uses it under GPL.
# In: MODULE, OUT, DL, SDK, TOOLS, and TARGET ("phone" or "mac").
# Out: OUT/include and OUT/libmbedtls.a.
set -e

VERSION=3.6.8
SHA256=bc54b818e87f49c0b3281dd85d24adaede0e63b4e822e3fbd49c005a38b9595b
TARBALL="$DL/mbedtls-$VERSION.tar.bz2"
"$TOOLS/fetch.sh" "https://github.com/Mbed-TLS/mbedtls/releases/download/mbedtls-$VERSION/mbedtls-$VERSION.tar.bz2" "$SHA256" "$TARBALL"

SRC="$OUT/mbedtls-$VERSION"
tar -C "$OUT" -xf "$TARBALL"
mkdir -p "$OUT/include" "$OUT/obj"
cp -R "$SRC/include/mbedtls" "$SRC/include/psa" "$MODULE/config/am_mbedtls_config.h" "$OUT/include/"

if [ "$TARGET" = phone ]; then
    set -- -target armv7-apple-ios6.0 -isysroot "$SDK" -Wno-incompatible-sysroot -marm
else
    set -- -mmacosx-version-min=10.9
fi
# clang writes each object into the current directory.
cd "$OUT/obj"
printf '%s\0' "$SRC"/library/*.c "$MODULE/config/ms_time.c" |
    xargs -0 -n 8 -P "$(sysctl -n hw.ncpu)" clang "$@" -Os \
        '-DMBEDTLS_USER_CONFIG_FILE="am_mbedtls_config.h"' \
        -I"$OUT/include" -I"$SRC/library" -c
ar rcs "$OUT/libmbedtls.a" ./*.o
rm -rf "$SRC" "$OUT/obj"
