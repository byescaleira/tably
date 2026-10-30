#!/bin/bash
set -euo pipefail
project_root="$(cd "$(dirname "$0")/.." && pwd)"
source "$project_root/scripts/kit-access.sh"
build_root="${TABLY_BUILD_ROOT:-$HOME/Library/Developer/TablyBuild}"
destination="${TABLY_TEST_DESTINATION:-platform=iOS Simulator,name=iPhone 17,OS=27.0}"
results="$build_root/StoreTests/$(date +%Y%m%d-%H%M%S).xcresult"
action="${TABLY_STORE_ACTION:-test}"
xcodebuild "${kit_scm[@]}" -workspace "$project_root/Tably.xcworkspace" -scheme TablyStoreTests \
  -testPlan StoreKit -destination "$destination" -derivedDataPath "$build_root/StoreTest" \
  -skipPackageUpdates -disableAutomaticPackageResolution -parallel-testing-enabled NO \
  -collect-test-diagnostics never -resultBundlePath "$results" \
  CODE_SIGNING_ALLOWED=NO COMPILER_INDEX_STORE_ENABLE=NO "$@" "$action"
