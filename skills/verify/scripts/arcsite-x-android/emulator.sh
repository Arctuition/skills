#!/bin/bash
# Run the phone emulator in the foreground with all traffic through the slowing proxy.
# Creates the AVD on first use. Exits at once if that AVD is already running.
. "$(dirname "$0")/common.sh"
EMU="$SDK/emulator/emulator"
AVDM="$SDK/cmdline-tools/latest/bin/avdmanager"

for d in $("$ADB" devices | awk '/^emulator-/{print $1}'); do
    if [ "$("$ADB" -s "$d" emu avd name 2>/dev/null | head -1 | tr -d '\r')" = "$AVD" ]; then
        echo "$AVD already running as $d"; exit 0
    fi
done

if ! "$EMU" -list-avds | grep -qx "$AVD"; then
    IMG=$(cd "$SDK" && ls -d system-images/*/*/arm64-v8a 2>/dev/null | sort | tail -1)
    [ -n "$IMG" ] || { echo "No arm64 system image under $SDK/system-images"; exit 1; }
    echo no | "$AVDM" create avd -n "$AVD" -k "$(echo "$IMG" | tr '/' ';')" -d pixel_7
fi

lsof -iTCP:"$PROXY_PORT" -sTCP:LISTEN >/dev/null 2>&1 || echo "WARNING: nothing listens on $PROXY_PORT; start proxy.sh first or the emulator has no network"
exec "$EMU" -avd "$AVD" -no-snapshot-save -no-boot-anim -http-proxy "http://127.0.0.1:$PROXY_PORT"
