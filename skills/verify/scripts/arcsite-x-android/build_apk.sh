#!/bin/bash
# Build the debug APK, install it on the running emulator and launch it.
# First build ~2.5 min; Dart-only changes ~40 s. First launch takes ~1 min (may show an ANR: tap Wait).
# Usage: build_apk.sh [arcsite_x dir, default the main checkout]
set -euo pipefail
. "$(dirname "$0")/common.sh"
W="${1:-$ARCX_MAIN}"

cd "$W/arcsite_flutter"
git log --oneline -1
"$FLUTTER_ROOT/bin/flutter" build apk --debug
git status --short   # pub get can rewrite pubspec.lock; revert it if it shows up here
"$ADB" install -r build/app/outputs/flutter-apk/app-debug.apk
# `monkey -c LAUNCHER` does not find the entry; start the activity directly.
"$ADB" shell am start -n "$APP_ID/.FirstActivity"
