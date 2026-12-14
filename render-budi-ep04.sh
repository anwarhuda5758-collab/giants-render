#!/usr/bin/env bash
set -euo pipefail
[ -f /usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf ] || sudo apt-get install -y fonts-dejavu-core
cd "$(dirname "$0")/budi-ep04-50koin"
for f in $(find . -name "*.b64"); do base64 -d "$f" > "${f%.b64}"; done
bash render.sh
mkdir -p ../output
cp -v output/budi-ep04-50koin.mp4 ../output/
ls -lh ../output/*.mp4
