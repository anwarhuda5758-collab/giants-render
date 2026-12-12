#!/usr/bin/env bash
set -euo pipefail

mkdir -p output
ZIP="ep03-github-render.zip"
URL="https://github.com/anwarhuda5758-collab/giants-render/releases/download/ep03-sarcosuchus/ep03-github-render.zip"

if [ ! -f "$ZIP" ]; then
curl -fL --retry 3 -o "$ZIP" "$URL"
fi
ls -lh "$ZIP"

rm -rf github-render
unzip -o "$ZIP"

cd github-render
bash render.sh

if [ -f qc.sh ]; then
echo "=== QC (qc.sh) ==="
set +e
bash qc.sh
qc_status=$?
set -e
echo "QC_EXIT=$qc_status"
else
echo "qc.sh tidak ditemukan di github-render/"
fi
cd ..

found=0
while IFS= read -r -d '' f; do
cp -v "$f" output/
found=1
done < <(find github-render -type f -iname '*.mp4' -print0)

if [ "$found" -eq 0 ]; then
echo "Tidak ada MP4 hasil render di github-render/"
exit 1
fi

ls -lh output/
for f in output/*.mp4; do
echo "=== ffprobe: $f ==="
ffprobe -hide_banner "$f" || true
done
