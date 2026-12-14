#!/bin/bash
# 1 file 1 render: v5 + tombol subscribe merah & lonceng kecil pojok kanan bawah berkedip lembut.
# Suara v4/v5 DIKUNCI PERSIS, jangan dirubah.
set -e
pip install -q pillow numpy
cd asmr-nomove
python3 render_v6.py
mkdir -p ../output
cp asmr-live-api-NOMOVE-V6-SUBSCRIBE-kretek-jarang-60dtk.mp4 qc-v6-*.jpg ../output/
ls -lh ../output/
