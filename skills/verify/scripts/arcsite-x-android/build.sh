#!/bin/bash
# Build the arm64 debug APK with the agent MCP driver (-m), through arcsite_x's own ar-build.sh.
# This script only supplies the tool locations ar-build.sh expects.
set -euo pipefail
. "$(dirname "$0")/common.sh"
cd "$ARCX_MAIN"

NDK_VER=$(sed -n 's/.*ndkVersion "\([^"]*\)".*/\1/p' arcsite_flutter/android/app/build.gradle)
# The Flutter version CI builds releases with.
FLUTTER_VER=$(sed -n 's/.*FLUTTER_VERSION=\([0-9.]*\).*/\1/p' .github/workflows/build_on_master_push.yml | head -1)
export ANDROID_HOME="$SDK"
export NDK_ROOT="${NDK_ROOT:-$SDK/ndk/$NDK_VER}"
export FLUTTER_ROOT="${FLUTTER_ROOT:-$HOME/fvm/versions/$FLUTTER_VER}"
# CMake 4.x rejects some dependencies' old cmake_minimum_required; use the SDK's 3.x.
SDK_CMAKE_BIN="${SDK_CMAKE_BIN:-$SDK/cmake/3.22.1/bin}"
for tool in "$NDK_ROOT/ndk-build" "$FLUTTER_ROOT/bin/flutter" "$SDK_CMAKE_BIN/cmake"; do
    [ -x "$tool" ] || { echo "Missing $tool"; exit 1; }
done
# app_framework's build.sh pip-installs lib-get, which macOS's Python puts in a user directory off PATH.
export PATH="$SDK_CMAKE_BIN:$FLUTTER_ROOT/bin:$PATH:$(/usr/bin/python3 -m site --user-base)/bin"

sh ./ar-build.sh -p android -a arm64-v8a -c Debug -e debug -v "$(sed -n 's/^versionCode: *//p' version.yaml)" -m -u
echo "APK: $ARCX_MAIN/arcsite_flutter/build/app/outputs/flutter-apk/app-debug.apk"
