#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/budi-ep04-50koin"
for f in $(find . -name "*.b64"); do base64 -d "$f" > "${f%.b64}"; done
bash render.sh
mkdir -p ../../output
cp -v output/*.mp4 ../../output/ 2>/dev/null || cp -v *.mp4 ../../output/ 2>/dev/null || true
