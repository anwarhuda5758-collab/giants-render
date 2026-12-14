#!/bin/bash
# 1 file 1 render: visual v2/v3 mantap sama persis, mastering LEBIH LEMBUT.
# Kretek jarang super lembut, hujan sedikit super lembut, desis dibuang.
# JANGAN ganti live sebelum Anwar setujui preview v4.
set -e
pip install -q pillow numpy
cd asmr-nomove
python3 render_v4.py
mkdir -p ../output
cp asmr-live-api-NOMOVE-V4-LEBIH-LEMBUT-kretek-jarang-60dtk.mp4 qc-v4-*.jpg ../output/
ls -lh ../output/
