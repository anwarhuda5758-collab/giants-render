#!/bin/bash
# 1 file 1 render: ShadowLull live hari2 dapur-kayu-malam resep v6 (NO MOVE, GOP50, 3000k).
# Aset repo giants-render asmr-nomove/ yang dipakai ulang: api-asli.mp4.b64,
# suara-api-utama.mp3.b64, suara-kretek.mp3.b64, suara-hujan-lembut.mp3.b64
# (koordinator: pastikan keempatnya ada di folder render sebelum jalan).
# base.jpg.b64 = base hari2 BARU, ikut stage ini.
set -e
pip install -q pillow numpy
cd asmr-nomove
python3 render_hari2.py
mkdir -p ../output
cp asmr-live-hari2-DAPUR-KAYU-MALAM-NOMOVE-kretek-jarang-60dtk.mp4 qc-hari2-*.jpg ../output/
ls -lh ../output/
