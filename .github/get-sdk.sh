#!/bin/sh
# Get the SDK for a run of CI, and prepare it.
set -e
cd "$(dirname "$0")/.."
tools/fetch.sh https://github.com/theos/sdks/releases/download/master-146e41f/iPhoneOS9.3.sdk.tar.xz \
    39df195271aadab894e740ae957005b9af8090593399dffc9aa6204008de3cc1 build/dl/iPhoneOS9.3.sdk.tar.xz
mkdir -p sdks
tar -xf build/dl/iPhoneOS9.3.sdk.tar.xz -C sdks
tools/fix-sdk.sh
