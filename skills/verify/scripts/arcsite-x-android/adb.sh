#!/bin/bash
# Run the SDK's adb against the one connected device, or $ANDROID_SERIAL.
. "$(dirname "$0")/common.sh"
select_device
exec "$ADB" "$@"
