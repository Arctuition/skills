#!/bin/bash
# List labelled / editable nodes on screen: label | text | class | focused | bounds.
# Tap the centre of bounds with: adb.sh shell input tap X Y (device pixels).
. "$(dirname "$0")/common.sh"
select_device
"$ADB" shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
"$ADB" shell cat /sdcard/ui.xml | tr '>' '\n' | grep '<node' | \
  grep -E 'content-desc="[^"]+"|text="[^"]+"|EditText' | \
  sed -E 's/.*text="([^"]*)".*class="([^"]*)".*content-desc="([^"]*)".*focused="([^"]*)".*bounds="([^"]*)".*/\3 | \1 | \2 | focused=\4 | \5/' | \
  sed 's/android.widget.//'
