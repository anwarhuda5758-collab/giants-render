#!/bin/bash
set -e
pip install -q pillow numpy
cd asmr-nomove
python3 render_nomove.py
mkdir -p ../output
cp asmr-live-api-NOMOVE-hujan-jendela-kretek-halus-60dtk.mp4 qc-nomove-*.jpg ../output/
ls -lh ../output/
