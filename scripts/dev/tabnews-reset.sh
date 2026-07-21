#!/usr/bin/env bash
#
# tabnews-reset.sh — re-seed the local TabNews dev database (e.g. after wiping
# the postgres_dev volume or to clear test-created content/users).
#
# Requires a previous \`tabnews-up.sh\` run (the clone + node_modules must exist).
# Re-runs \`npm run services:seed\` (brings up Docker Compose if down, reapplies
# migrations, re-seeds the two activated users, reinstalls firewall stored procs).
#
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TABNEWS_DIR="$REPO_ROOT/.dev/tabnews"

if [ ! -d "$TABNEWS_DIR" ]; then
  echo "✗ $TABNEWS_DIR not found — run scripts/dev/tabnews-up.sh first." >&2
  exit 1
fi

cd "$TABNEWS_DIR"
echo "→ re-seeding the local database …"
npm run services:seed
echo "✓ done. Seed users: admin@admin.com / password, user@user.com / password."