#!/usr/bin/env bash
#
# tabnews-up.sh — bring up the local TabNews backend stack for tably development.
#
# Clones filipedeschamps/tabnews.com.br into .dev/tabnews (gitignored) on first
# run, copies .env.example -> .env, installs Node deps, and starts the dev
# server (blocking). \`npm run dev\` = services:seed && next && services:stop, so
# this brings up Docker Compose (postgres_dev :54320, mailcatcher :1025/:1080,
# umami :3001), runs migrations + seed, then serves the app on
# http://localhost:3000 (API at /api/v1).
#
# Prerequisites: Node.js LTS v22+, Docker Engine + Docker Compose v1.29.2+.
#
# Seed users (activated):  admin@admin.com / password   (admin, all features)
#                          user@user.com   / password   (regular user)
# Register a new user at http://localhost:3000/cadastro; activation emails land
# at http://localhost:1080 (mailcatcher UI).
#
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DEV_DIR="$REPO_ROOT/.dev"
TABNEWS_DIR="$DEV_DIR/tabnews"
TABNEWS_REPO="https://github.com/filipedeschamps/tabnews.com.br.git"

need() { command -v "$1" >/dev/null 2>&1 || { echo "✗ missing prerequisite: $1" >&2; exit 1; }; }
need node
need npm
need git
if ! command -v docker >/dev/null 2>&1 && ! command -v docker-compose >/dev/null 2>&1; then
  echo "✗ Docker (Engine + Compose v1.29.2+) is required for the TabNews dev stack." >&2
  exit 1
fi

mkdir -p "$DEV_DIR"

if [ ! -d "$TABNEWS_DIR/.git" ]; then
  echo "→ cloning tabnews.com.br into $TABNEWS_DIR …"
  git clone --depth 1 "$TABNEWS_REPO" "$TABNEWS_DIR"
else
  echo "→ tabnews clone already present at $TABNEWS_DIR"
fi

cd "$TABNEWS_DIR"

if [ ! -f .env ]; then
  echo "→ copying .env.example -> .env"
  cp .env.example .env
fi

echo "→ npm install …"
npm install

echo "→ starting dev stack (blocking). Ctrl-C to stop."
echo "  web:      http://localhost:3000        (API: /api/v1)"
echo "  mail:     http://localhost:1080"
echo "  umami:    http://localhost:3001"
echo "  postgres: localhost:54320 (local_user/local_password/tabnews)"
exec npm run dev