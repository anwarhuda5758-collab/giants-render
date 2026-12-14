#!/bin/bash
# 1 file 1 render: ShadowLull live hari3 rumah-batu-malam resep v6 (NO MOVE, GOP50, 3000k).
# Aset repo giants-render asmr-nomove/ yang dipakai ulang: api-asli.mp4.b64,
# suara-api-utama.mp3.b64, suara-kretek.mp3.b64, suara-hujan-lembut.mp3.b64
# (koordinator: pastikan keempatnya ada di folder render sebelum jalan).
# base.jpg.b64 = base hari3 BARU, ikut stage ini.
set -e
pip install -q pillow numpy
cd asmr-nomove
python3 render_hari3.py
mkdir -p ../output
cp asmr-live-hari3-RUMAH-BATU-MALAM-NOMOVE-kretek-jarang-60dtk.mp4 qc-hari3-*.jpg ../output/
ls -lh ../output/
