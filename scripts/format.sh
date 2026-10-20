#!/bin/bash
set -euo pipefail

project_root="$(cd "$(dirname "$0")/.." && pwd)"
formatter="$(xcrun --find swift-format)"

case "${1:-}" in
  "")
    arguments=(format --in-place)
    ;;
  --check)
    arguments=(lint --strict)
    ;;
  *)
    echo "Usage: scripts/format.sh [--check]" >&2
    exit 2
    ;;
esac

paths=()
for path in \
  "$project_root/Tably/Tably" \
  "$project_root/Tably/Shared" \
  "$project_root/Tably/TablyWidgets" \
  "$project_root/Tably/TablyUITests" \
  "$project_root/Tably/TablyStoreTests" \
  "$project_root/TablyKit/Sources" \
  "$project_root/TablyKit/Tests" \
  "$project_root/TablyKit/Package.swift"; do
  [[ -e "$path" ]] && paths+=("$path")
done

"$formatter" "${arguments[@]}" \
  --configuration "$project_root/.swift-format" --recursive --parallel "${paths[@]}"
