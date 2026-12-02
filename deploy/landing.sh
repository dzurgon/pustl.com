#!/usr/bin/env bash
# Publish the landing page (this repo) at pustl.com/
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="${DEST:-$HOME/docker/caddy/sites/pustl/home}"

mkdir -p "$DEST"
rsync -a --delete-after "$ROOT/site/" "$DEST/"
echo "[landing] published $ROOT/site -> $DEST"
