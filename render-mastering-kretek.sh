#!/bin/bash
set -e
pip install -q pillow numpy
cd asmr-nomove
python3 mastering_kretek.py
mkdir -p ../output
cp asmr-live-api-NOMOVE-MASTERING-kretek-60dtk.mp4 ../output/
ls -lh ../output/
