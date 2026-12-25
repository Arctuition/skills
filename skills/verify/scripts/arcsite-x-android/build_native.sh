#!/bin/bash
# Build app_framework for arm64-v8a Debug (env "debug": server picker on) and copy the .so files
# into arcsite_flutter's JniLibs (git-ignored). From scratch ~20 min; incremental 1-2 min.
# Usage: build_native.sh [arcsite_x dir, default the main checkout]
set -euo pipefail
. "$(dirname "$0")/common.sh"
W="${1:-$ARCX_MAIN}"

NDK_VER=$(grep -oE 'ndkVersion "[^"]+"' "$W/arcsite_flutter/android/app/build.gradle" | cut -d'"' -f2)
export NDK_ROOT="$SDK/ndk/$NDK_VER"
[ -e "$NDK_ROOT/ndk-build" ] || { echo "NDK $NDK_VER missing; install it with sdkmanager \"ndk;$NDK_VER\""; exit 1; }
# CMake looks for $FLUTTER_ROOT/bin/cache/dart-sdk/include/dart_api_dl.c.
export FLUTTER_ROOT
export PATH="$SDK_CMAKE_BIN:$PATH"

cd "$W/app_framework"
sh ./scripts/_build-android.sh -a arm64-v8a -c Debug -e debug
cd "$W"
sh ./scripts/copy-app-fw-android.sh arm64-v8a Debug >/dev/null
ls -la "$W/arcsite_flutter/android/app/src/main/JniLibs/arm64-v8a/"
