#!/bin/bash
# 1 file 1 render: preview v2 visual lolos QC + mastering kretek jarang.
# JANGAN ganti media live sebelum Anwar menyetujui preview ini.
set -e
pip install -q pillow numpy
cd asmr-nomove
python3 render_v2.py
mkdir -p ../output
cp asmr-live-api-NOMOVE-V2-hujan-kaca-kretek-jarang-60dtk.mp4 qc-v2-*.jpg ../output/
ls -lh ../output/
