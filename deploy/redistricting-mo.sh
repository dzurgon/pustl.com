#!/usr/bin/env bash
# Pull, build, and publish github.com/dzurgon/redistricting-mo at pustl.com/redistricting-mo/
#
#   deploy/redistricting-mo.sh            # normal deploy
#   BUILD_DIR=dist deploy/redistricting-mo.sh   # force a specific output dir
#
# How it decides what to publish:
#   - repo has no commits yet        -> publish the placeholder page in deploy/redistricting-placeholder/
#   - package.json present           -> npm ci (or npm install) && npm run build, then publish
#                                       the first of: dist/ build/ out/
#   - otherwise (plain static repo)  -> publish the first of: site/ docs/ public/ _site/ or the repo
#                                       root, whichever has an index.html
# A JS build must be configured with base path /redistricting-mo/ (e.g. Vite `base`), or its
# assets will load from the site root, where /data and /images belong to the tornado project.
set -euo pipefail

REPO_URL="${REPO_URL:-git@github.com:dzurgon/redistricting-mo.git}"
SRC="${SRC:-$HOME/code/redistricting-mo}"
DEST="${DEST:-$HOME/docker/caddy/sites/pustl/redistricting-mo}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLACEHOLDER="$HERE/redistricting-placeholder"

log() { printf '[redistricting-mo] %s\n' "$*"; }

publish() {  # publish <dir>
  local from="$1"
  [ -f "$from/index.html" ] || { log "ERROR: $from has no index.html; not publishing"; exit 1; }
  mkdir -p "$DEST"
  rsync -a --delete-after --exclude '.git' --exclude '.github' --exclude 'node_modules' \
    "$from/" "$DEST/"
  log "published $from -> $DEST"
}

# 1. clone or update
if [ ! -d "$SRC/.git" ]; then
  log "cloning $REPO_URL -> $SRC"
  git clone -q "$REPO_URL" "$SRC"
fi
cd "$SRC"
git fetch -q --prune origin

branch="$(git remote show origin 2>/dev/null | sed -n 's/.*HEAD branch: //p')"
if [ -z "$branch" ] || [ "$branch" = "(unknown)" ]; then
  log "remote has no commits yet; publishing placeholder"
  publish "$PLACEHOLDER"
  exit 0
fi

if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  log "ERROR: $SRC has local changes to tracked files; refusing to pull. Commit/stash them on the Mac side instead."
  exit 1
fi
git checkout -q "$branch" 2>/dev/null || git checkout -q -b "$branch" "origin/$branch"
git pull -q --ff-only origin "$branch"
log "at $(git log -1 --format='%h %s')"

# 2. build
out=""
if [ -f package.json ]; then
  if ! command -v npm >/dev/null 2>&1 && [ -s "$HOME/.nvm/nvm.sh" ]; then
    # shellcheck disable=SC1091
    . "$HOME/.nvm/nvm.sh" >/dev/null
  fi
  if [ -f package-lock.json ]; then npm ci --no-audit --no-fund; else npm install --no-audit --no-fund; fi
  npm run build
  candidates=(dist build out)
else
  candidates=(site docs public _site .)
fi
if [ -n "${BUILD_DIR:-}" ]; then candidates=("$BUILD_DIR"); fi
for d in "${candidates[@]}"; do
  if [ -f "$d/index.html" ]; then out="$d"; break; fi
done
[ -n "$out" ] || { log "ERROR: no index.html in any of: ${candidates[*]} (set BUILD_DIR=...)"; exit 1; }

# 3. sanity check: root-absolute asset URLs will escape /redistricting-mo/
if grep -Eq '(src|href)="/(assets|static|_next|data|images)/' "$out/index.html"; then
  log "WARNING: $out/index.html references root-absolute assets (e.g. /assets/...)."
  log "         Set the build's base path to /redistricting-mo/ or they will 404."
fi

# 4. publish
publish "$SRC/${out#./}"
