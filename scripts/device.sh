#!/bin/bash
set -euo pipefail
project_root="$(cd "$(dirname "$0")/.." && pwd)"
source "$project_root/scripts/kit-access.sh"
build_root="${TABLY_BUILD_ROOT:-$HOME/Library/Developer/TablyBuild}"
device="${TABLY_DEVICE:?Set TABLY_DEVICE to the iPhone UDID (xcrun devicectl list devices)}"
xcodebuild "${kit_scm[@]}" -workspace "$project_root/Tably.xcworkspace" -scheme Production -configuration Debug \
  -destination "platform=iOS,id=$device" -derivedDataPath "$build_root/Device" \
  -allowProvisioningUpdates -skipPackageUpdates -disableAutomaticPackageResolution \
  COMPILER_INDEX_STORE_ENABLE=NO build
app="$build_root/Device/Build/Products/Debug-iphoneos/Tably.app"
xcrun devicectl device install app --timeout 300 --device "$device" "$app"
xcrun devicectl device process launch --terminate-existing --device "$device" \
  com.byescaleira.tably -- "$@"
