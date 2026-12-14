#!/bin/bash
# 1 file 1 render: ZOOM hewan saja. Suara v4 DIKUNCI PERSIS, jangan dirubah.
# Crop 960x540 -> 1280x720, api no-move utuh, jendela hujan gerak,
# perut anjing+kucing kembang kempis lebih kelihatan.
# JANGAN ganti live sebelum Anwar setujui preview v5.
set -e
pip install -q pillow numpy
cd asmr-nomove
python3 render_v5.py
mkdir -p ../output
cp asmr-live-api-NOMOVE-V5-ZOOM-HEWAN-kretek-jarang-60dtk.mp4 qc-v5-*.jpg ../output/
ls -lh ../output/
