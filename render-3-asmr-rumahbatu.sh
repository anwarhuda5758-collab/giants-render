#!/usr/bin/env bash
# Render paralel 3/5: 1 file saja = ASMR rumahbatu. Jalan bersamaan dengan render lain.
set -euo pipefail
pip install -q pillow 2>/dev/null || pip install -q --break-system-packages pillow
cd "$(dirname "$0")/asmr-revisi-hewan"
python3 render.py rumahbatu
mkdir -p ../output
cp -v asmr-rumahbatu-anjing-kucing-PREVIEW-30dtk.mp4 ../output/
ls -lh ../output/*.mp4
