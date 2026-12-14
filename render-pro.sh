#!/bin/bash
# Render Pro: 1 file 1 render. Urutan wajib Jo:
# mastering dulu (di dalam script render, tools/mastering_jernih.py)
# -> gabung footage -> QC Pro gate -> artifact.
# Gagal QC = job merah, file tetap ter-upload untuk diperiksa (if: always).
set -euo pipefail
SCRIPT="${1:?pakai: render-pro.sh script.sh nama-file}"
NAMA="${2:?nama file untuk QC/artifact}"
[ -f "$SCRIPT" ] || { echo "GAGAL: script $SCRIPT tidak ada"; exit 1; }
rm -rf output && mkdir -p output
bash "$SCRIPT"
MP4=$(ls -t output/*.mp4 2>/dev/null | head -1 || true)
[ -n "$MP4" ] || { echo "GAGAL: tidak ada MP4 di output/"; exit 1; }
echo "== QC Pro: $MP4 =="
python3 tools/qc_pro.py "$MP4" --json "output/qc-${NAMA}.json"
echo "LOLOS QC Pro: $MP4"
ls -lh output/
