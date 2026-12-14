#!/bin/bash
# 1 file 1 render: ShadowLull live7 hari5 Kabin hujan deras di kaca (resep v6 NO MOVE).
# Aset repo asmr-nomove/ yang dipakai: api-asli.mp4, suara-api-utama.mp3,
# suara-kretek.mp3, suara-hujan-lembut.mp3 (atau .b64-nya). Base hari5 nama sendiri,
# tidak menimpa base.jpg hari1.
set -e
pip install -q pillow numpy
cd asmr-nomove
python3 render_hari5.py
mkdir -p ../output
cp asmr-live-hari5-kabin-hujan-deras-kaca-NOMOVE-60dtk.mp4 qc-hari5-*.jpg ../output/
ls -lh ../output/
