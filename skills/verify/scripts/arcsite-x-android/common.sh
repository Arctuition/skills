# Shared paths and tool locations. Every value can be overridden from the environment.
ARCX_MAIN="${ARCX_MAIN:-$HOME/code/arcsite/arcsite_x}"
SDK="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
ADB="$SDK/platform-tools/adb"
FLUTTER_ROOT="${FLUTTER_ROOT:-$HOME/fvm/versions/3.35.5}"
# CMake 4.x rejects some dependencies' old cmake_minimum_required; use the SDK's 3.x.
SDK_CMAKE_BIN="${SDK_CMAKE_BIN:-$SDK/cmake/3.22.1/bin}"
STATE_DIR="${ARCX_VERIFY_STATE:-$HOME/.cache/arcsite-x-verify}"
AVD="${AVD:-ArcSite_Android_Verify}"
PROXY_PORT="${PROXY_PORT:-8899}"
APP_ID=com.arcsite.app.android
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "$STATE_DIR"
