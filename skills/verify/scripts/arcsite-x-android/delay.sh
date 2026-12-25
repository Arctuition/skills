#!/bin/bash
# Set the proxy delay in seconds (per client->server chunk after the ClientHello). 0 turns it off.
# 4 makes an API call reach the server ~8 s late without hitting the client's 5 s connect timeout.
. "$(dirname "$0")/common.sh"
echo "${1:?usage: delay.sh <seconds>}" > "$STATE_DIR/proxy_delay.txt"
echo "delay=$(cat "$STATE_DIR/proxy_delay.txt")s"
