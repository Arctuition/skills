# Shared paths and tool locations. Every value can be overridden from the environment.
ARCX_MAIN="${ARCX_MAIN:-$HOME/code/arcsite/arcsite_x}"
SDK="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
ADB="$SDK/platform-tools/adb"
STATE_DIR="${ARCX_VERIFY_STATE:-$HOME/.cache/arcsite-x-verify}"
mkdir -p "$STATE_DIR"

# Point adb at $ANDROID_SERIAL, or at the only physical device connected.
select_device() {
    if [ -z "${ANDROID_SERIAL:-}" ]; then
        local devices
        devices=$("$ADB" devices | awk 'NR > 1 && $2 == "device" && $1 !~ /^emulator-/ {print $1}')
        case "$(printf '%s' "$devices" | grep -c .)" in
            1) ANDROID_SERIAL="$devices" ;;
            0) echo "No Android device is connected and authorized; ask the user to connect one." >&2; exit 1 ;;
            *) printf 'Several devices are connected; set ANDROID_SERIAL to one of:\n%s\n' "$devices" >&2; exit 1 ;;
        esac
    fi
    export ANDROID_SERIAL
}
