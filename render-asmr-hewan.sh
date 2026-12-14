#!/usr/bin/env bash
set -euo pipefail
pip install -q pillow 2>/dev/null || pip install -q --break-system-packages pillow
cd "$(dirname "$0")/asmr-revisi-hewan"
python3 render.py
mkdir -p ../output
cp -v asmr-*-PREVIEW-30dtk.mp4 ../output/
ls -lh ../output/*.mp4
