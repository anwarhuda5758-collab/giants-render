#!/bin/bash
# 1 file 1 render: ShadowLull live7 hari4 Kabin salju jendela (resep v6 NO MOVE).
# Aset repo asmr-nomove/ yang dipakai: api-asli.mp4, suara-api-utama.mp3,
# suara-kretek.mp3 (atau .b64-nya). Base hari4 nama sendiri,
# tidak menimpa base.jpg hari1.
set -e
pip install -q pillow numpy
cd asmr-nomove
python3 render_hari4.py
mkdir -p ../output
cp asmr-live-hari4-kabin-salju-jendela-NOMOVE-60dtk.mp4 qc-hari4-*.jpg ../output/
ls -lh ../output/
