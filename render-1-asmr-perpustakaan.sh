#!/usr/bin/env bash
# Render paralel 1/5: 1 file saja = ASMR perpustakaan. Jalan bersamaan dengan render lain.
set -euo pipefail
pip install -q pillow 2>/dev/null || pip install -q --break-system-packages pillow
cd "$(dirname "$0")/asmr-revisi-hewan"
python3 render.py perpustakaan
mkdir -p ../output
cp -v asmr-perpustakaan-anjing-kucing-PREVIEW-30dtk.mp4 ../output/
ls -lh ../output/*.mp4
