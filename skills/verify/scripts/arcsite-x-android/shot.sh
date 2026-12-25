#!/bin/bash
# Save a downscaled device screenshot and print its path (read it with the Read tool).
. "$(dirname "$0")/common.sh"
select_device
mkdir -p "$STATE_DIR/shots"
OUT="$STATE_DIR/shots/${1:?usage: shot.sh <name>}.png"
"$ADB" exec-out screencap -p > "$OUT" && sips -Z 900 "$OUT" >/dev/null && echo "$OUT"
