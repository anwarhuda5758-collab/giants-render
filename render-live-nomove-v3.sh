#!/bin/bash
# 1 file 1 render: visual v2 mantap (sama persis) + hujan sedikit super
# lembut di bawah kretek jarang. JANGAN ganti live sebelum Anwar setujui.
set -e
pip install -q pillow numpy
cd asmr-nomove
python3 render_v3.py
mkdir -p ../output
cp asmr-live-api-NOMOVE-V3-hujan-lembut-kretek-jarang-60dtk.mp4 qc-v3-*.jpg ../output/
ls -lh ../output/
