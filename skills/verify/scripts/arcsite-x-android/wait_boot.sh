#!/bin/bash
# Block until the emulator has finished booting.
. "$(dirname "$0")/common.sh"
"$ADB" wait-for-device
until [ "$("$ADB" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; do sleep 2; done
"$ADB" shell wm size
