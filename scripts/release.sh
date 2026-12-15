#!/bin/bash
# Publish a LanBucket release: ./scripts/release.sh 6.3.0
# Sets version.h, commits, tags vX.Y.Z and pushes; GitHub Actions builds
# Windows + macOS and attaches them to the release. Installed apps see it
# at their next daily check and offer "Aggiorna".
set -euo pipefail
cd "$(dirname "$0")/.."

V="${1:?usage: release.sh X.Y.Z}"
[[ "$V" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]] || { echo "version must be X.Y.Z"; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "commit or stash your changes first"; exit 1; }
git rev-parse "v$V" >/dev/null 2>&1 && { echo "tag v$V already exists"; exit 1; }

sed -i '' -E \
  -e "s/^#define VERSION_MAJOR .*/#define VERSION_MAJOR ${BASH_REMATCH[1]}/" \
  -e "s/^#define VERSION_MINOR .*/#define VERSION_MINOR ${BASH_REMATCH[2]}/" \
  -e "s/^#define VERSION_PATCH .*/#define VERSION_PATCH ${BASH_REMATCH[3]}/" \
  -e "s/^VERSION=.*/VERSION=$V/" version.h

git add version.h
git commit -m "release: v$V"
git tag -a "v$V" -m "LanBucket $V"
git push origin HEAD "v$V"
echo "Pushed v$V. Build: https://github.com/loriszigliani/dukto/actions"
