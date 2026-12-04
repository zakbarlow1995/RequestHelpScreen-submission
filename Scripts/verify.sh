#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TASK="${1:-verify}"

package_test() {
    echo "==> Swift package tests"
    (
        cd "$ROOT/Packages/RequestHelpKit"
        swift test
    )
}

simulator_destination() {
    if [[ -n "${SIMULATOR_DESTINATION:-}" ]]; then
        printf '%s\n' "$SIMULATOR_DESTINATION"
        return
    fi

    local udid
    udid="$(
        xcrun simctl list devices available --json |
            python3 -c '
import json, sys
data = json.load(sys.stdin)
preferred = None
fallback = None
for runtime, devices in data.get("devices", {}).items():
    if "iOS" not in runtime:
        continue
    for device in devices:
        name = device.get("name", "")
        if not device.get("isAvailable", True):
            continue
        if not name.startswith("iPhone"):
            continue
        if device.get("state") == "Booted" and preferred is None:
            preferred = device["udid"]
        if fallback is None:
            fallback = device["udid"]
print(preferred or fallback or "")
'
    )"

    if [[ -z "$udid" ]]; then
        echo "No available iPhone simulator found. Set SIMULATOR_DESTINATION explicitly." >&2
        return 1
    fi

    printf 'platform=iOS Simulator,id=%s\n' "$udid"
}

app_test() {
    local destination
    destination="$(simulator_destination)"
    echo "==> Xcode tests on $destination"
    (
        cd "$ROOT"
        xcodebuild \
            -project RequestHelpScreen.xcodeproj \
            -scheme RequestHelpScreen \
            -destination "$destination" \
            test \
            CODE_SIGNING_ALLOWED=NO
    )
}

build_app() {
    echo "==> Clean simulator build"
    (
        cd "$ROOT"
        xcodebuild \
            -project RequestHelpScreen.xcodeproj \
            -scheme RequestHelpScreen \
            -destination 'generic/platform=iOS Simulator' \
            -configuration Debug \
            clean build \
            CODE_SIGNING_ALLOWED=NO
    )
}

case "$TASK" in
    package-test) package_test ;;
    app-test) app_test ;;
    build) build_app ;;
    verify)
        package_test
        app_test
        build_app
        ;;
    *)
        echo "usage: $0 [verify|package-test|app-test|build]" >&2
        exit 2
        ;;
esac
