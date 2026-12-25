#!/bin/bash
# Show the app's API calls from logcat since the last `adb.sh logcat -c`: time, request/response, status.
# Usage: requests.sh [path-substring]   e.g. requests.sh users/get_username_use_status
. "$(dirname "$0")/common.sh"
select_device
"$ADB" logcat -d | grep -E "\[Network\] (Request URL|Response Status code)|retry POST|HV request failed" | \
  grep -E "${1:-.}" | \
  sed -E 's/^([0-9-]+ [0-9:.]+).*\[Network\] (Request URL: [^ ]+|Response Status code: [0-9]+).*/\1 \2/; s/^([0-9-]+ [0-9:.]+).*(retry POST [^ ]+|HV request failed).*/\1 \2/'
