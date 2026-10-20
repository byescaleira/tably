#!/bin/bash
set -euo pipefail
project_root="$(cd "$(dirname "$0")/.." && pwd)"
if ! grep -q '"TablyAudit"' "$project_root/TablyKit/Package.swift"; then
  echo "Skipping the data audit: TablyKit has no TablyAudit target yet (recipe in the apple-sdd tooling-and-ci.md)."
  exit 0
fi
swift build -c release --package-path "$project_root/TablyKit" --product TablyAudit
"$project_root/TablyKit/.build/release/TablyAudit" check
