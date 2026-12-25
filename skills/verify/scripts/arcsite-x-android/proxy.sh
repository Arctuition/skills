#!/bin/bash
# Run the slowing CONNECT proxy in the foreground (start it in the background before the emulator).
# Change the delay any time with delay.sh. Log: $STATE_DIR/proxy.log (one line per tunnel).
. "$(dirname "$0")/common.sh"
[ -f "$STATE_DIR/proxy_delay.txt" ] || echo 0 > "$STATE_DIR/proxy_delay.txt"
exec python3 -I "$SCRIPT_DIR/slow_proxy.py" "$PROXY_PORT" "$STATE_DIR/proxy_delay.txt" > "$STATE_DIR/proxy.log" 2>&1
