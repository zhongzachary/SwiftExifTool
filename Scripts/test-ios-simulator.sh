#!/bin/sh
# SPDX-License-Identifier: MIT
set -eu
root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
if [ "${1:-}" ]; then
    destination="$1"
else
    device_id=$(xcrun simctl list devices available --json | python3 -c '
import json
import sys

data = json.load(sys.stdin)
runtimes = sorted(
    (name for name in data.get("devices", {}) if "SimRuntime.iOS-" in name),
    reverse=True,
)
for runtime in runtimes:
    for device in data["devices"][runtime]:
        if device.get("isAvailable") and device.get("name", "").startswith("iPhone"):
            print(device["udid"])
            sys.exit(0)
sys.exit(1)
')
    if [ -z "$device_id" ]; then
        echo "No available iPhone Simulator device found." >&2
        exit 1
    fi
    xcrun simctl boot "$device_id" >/dev/null 2>&1 || true
    xcrun simctl bootstatus "$device_id" -b >/dev/null
    destination="platform=iOS Simulator,id=$device_id"
fi
cd "$root"
xcodebuild test -scheme SwiftExifTool -destination "$destination"
