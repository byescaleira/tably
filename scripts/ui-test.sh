#!/bin/bash
set -euo pipefail
project_root="$(cd "$(dirname "$0")/.." && pwd)"
source "$project_root/scripts/kit-access.sh"
build_root="${TABLY_BUILD_ROOT:-$HOME/Library/Developer/TablyBuild}"
destination="${TABLY_TEST_DESTINATION:-platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0}"
results="$build_root/UITests/$(date +%Y%m%d-%H%M%S).xcresult"
captures="${results%.xcresult}"
status=0
xcodebuild "${kit_scm[@]}" -workspace "$project_root/Tably.xcworkspace" -scheme TablyUITests \
  -destination "$destination" -derivedDataPath "$build_root/UITest" \
  -skipPackageUpdates -disableAutomaticPackageResolution -parallel-testing-enabled NO \
  -collect-test-diagnostics never -resultBundlePath "$results" \
  CODE_SIGNING_ALLOWED=NO COMPILER_INDEX_STORE_ENABLE=NO "$@" test || status=$?
if [[ -d "$results" ]]; then
  mkdir -p "$captures"
  xcrun xcresulttool export attachments --path "$results" --output-path "$captures" >/dev/null
  echo "Captures: $captures"
fi
exit "$status"
