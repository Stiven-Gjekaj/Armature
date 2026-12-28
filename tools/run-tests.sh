# shellcheck shell=sh
# The common part of test.sh and module-test.sh. They read it with ".".
# It builds the test program from these variables, then runs it:
#   TARGET                            "mac" or "phone"
#   RUN_NAME RUN_DIRS RUN_FRAMEWORKS RUN_FLAGS RUN_LIBS
#   MOD_...                           from load_modules
# The arguments of the script go to the test program.
# shellcheck disable=SC2086,SC2046,SC2154  # The lists have no spaces inside.

OUT="build/tests/$TARGET/$RUN_NAME"
mkdir -p "$OUT"
# The tests find the resources and the libraries next to the test program.
for path in $MOD_DYLIBS $MOD_FILES; do cp "$path" "$OUT/"; done
FILES="$(sources_in "$KITDIR/testing" $RUN_DIRS $MOD_DIRS)"
FLAGS="$RUN_FLAGS -I$KITDIR/testing $(includes_of $RUN_DIRS) $MOD_CFLAGS"

if [ "$TARGET" = mac ]; then
    clang -fobjc-arc -Wall -Werror -mmacosx-version-min=10.9 $FLAGS $FILES $MOD_LINK $RUN_LIBS \
        $(frameworks_of Foundation $RUN_FRAMEWORKS $MOD_FRAMEWORKS) -o "$OUT/$RUN_NAME"
    "$OUT/$RUN_NAME" "$@"
    exit
fi

"$TOOLS/build.sh" "$OUT/$RUN_NAME" $FLAGS $FILES $MOD_LINK $RUN_LIBS \
    $(frameworks_of Foundation $RUN_FRAMEWORKS $MOD_FRAMEWORKS)
if [ -n "${BUILD_ONLY:-}" ]; then
    echo "$ROOT/$OUT/$RUN_NAME"
    exit
fi
if [ -n "${FIXTURES:-}" ]; then
    # Make the fixtures again when their script changes.
    STAMP=$(shasum "$FIXTURES" | cut -d' ' -f1)
    if [ "$(cat build/fixtures/stamp 2>/dev/null)" != "$STAMP" ]; then
        sh "$FIXTURES" >/dev/null
        echo "$STAMP" >build/fixtures/stamp
    fi
    rm -rf "$OUT/fixtures"
    cp -R build/fixtures "$OUT/fixtures"
fi
# The sftp server of the phone cannot make a new directory, so copy with tar.
# COPYFILE_DISABLE stops macOS tar from adding "._" files.
export COPYFILE_DISABLE=1
"$TOOLS/phone.sh" run sh -c 'tar --no-xattrs -C "$1" -cf - . | ssh "$2" "$3"' run "$OUT" "$PHONE" \
    "rm -rf /tmp/$RUN_NAME && mkdir /tmp/$RUN_NAME && cd /tmp/$RUN_NAME && tar -xf - &&
     for f in *.dylib $RUN_NAME; do if [ -f \"\$f\" ]; then ldid -S \"\$f\" || exit 1; fi; done;
     AM_LIVE=${AM_LIVE:-} ./$RUN_NAME $*"
