#!/usr/bin/env bash
set -euo pipefail

mkdir -p output
ZIP="ep03-github-render-v2.zip"
URL="https://github.com/anwarhuda5758-collab/giants-render/releases/download/ep03-sarcosuchus-v2/ep03-github-render-v2.zip"

if [ ! -f "$ZIP" ]; then
  curl -fL --retry 3 -o "$ZIP" "$URL"
fi
ls -lh "$ZIP"

rm -rf github-render
unzip -o "$ZIP"

cd github-render
bash render.sh

if [ -f qc.sh ]; then
  echo "=== QC (qc.sh, timeout 180s) ==="
  set +e
  timeout 180 bash qc.sh
  qc_status=$?
  set -e
  echo "QC_EXIT=$qc_status"
else
  echo "qc.sh tidak ditemukan di github-render/"
fi
cd ..

ls -lh github-render/output/
cp -v github-render/output/*.mp4 output/

ls -lh output/
for f in output/*.mp4; do
  echo "=== ffprobe: $f ==="
  ffprobe -hide_banner "$f" || true
done
