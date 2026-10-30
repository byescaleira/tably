#!/bin/bash
set -euo pipefail
project_root="$(cd "$(dirname "$0")/.." && pwd)"
source "$project_root/scripts/kit-access.sh"
build_root="${TABLY_BUILD_ROOT:-$HOME/Library/Developer/TablyBuild}"
configuration="${1:-Debug}"
platforms="${2:-ios macos tvos visionos}"
build() {
  xcodebuild "${kit_scm[@]}" -workspace "$project_root/Tably.xcworkspace" -scheme Production \
    -configuration "$configuration" -destination "$1" -derivedDataPath "$2" \
    -skipPackageUpdates -disableAutomaticPackageResolution CODE_SIGNING_ALLOWED=NO \
    COMPILER_INDEX_STORE_ENABLE=NO ARCHS=arm64 build
}
for platform in $platforms; do
  case "$platform" in
    ios) build 'generic/platform=iOS Simulator' "$build_root/$configuration" ;;
    macos) build 'generic/platform=macOS' "$build_root/macOS-$configuration" ;;
    tvos) build 'generic/platform=tvOS Simulator' "$build_root/tvOS-$configuration" ;;
    visionos) build 'generic/platform=visionOS Simulator' "$build_root/visionOS-$configuration" ;;
    *) echo "Unknown platform: $platform (use ios, macos, tvos or visionos)" >&2; exit 1 ;;
  esac
done
