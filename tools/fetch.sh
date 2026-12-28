#!/bin/sh
# Download a file and check its SHA-256. A file that is already there is not
# downloaded again, but its SHA-256 is checked again.
# Usage: fetch.sh URL SHA256 FILE
set -e
if [ ! -f "$3" ]; then
    mkdir -p "$(dirname "$3")"
    curl -sSfL "$1" -o "$3.part"
    mv "$3.part" "$3"
fi
if ! echo "$2  $3" | shasum -a 256 -c - >/dev/null 2>&1; then
    echo "fetch: the SHA-256 of $3 is wrong. Remove the file and try again." >&2
    exit 1
fi
