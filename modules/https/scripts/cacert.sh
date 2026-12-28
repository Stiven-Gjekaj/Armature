#!/bin/sh
# Get the newest root certificates of Mozilla from the curl project, and
# check them against the SHA-256 that the project publishes.
# Usage: modules/https/scripts/cacert.sh
set -e

FILE="$(cd "$(dirname "$0")/.." && pwd)/resources/cacert.pem"
trap 'rm -f "$FILE.new"' EXIT
curl -sSfL https://curl.se/ca/cacert.pem -o "$FILE.new"
SHA256=$(curl -sSfL https://curl.se/ca/cacert.pem.sha256 | cut -d' ' -f1)
echo "$SHA256  $FILE.new" | shasum -a 256 -c - >/dev/null
grep -q 'BEGIN CERTIFICATE' "$FILE.new"
mv "$FILE.new" "$FILE"
echo "$(grep -c 'BEGIN CERTIFICATE' "$FILE") certificates"
