#!/bin/bash
# Hari 6 Api Dekat Fireplace Hero: 1 file 1 render GitHub Actions.
# 720p25 60dtk GOP50 keyframe2dtk 3000k AAC48k, subscribe+lonceng.
set -e
pip install -q pillow numpy
cd asmr-nomove
python3 render_hari6.py
mkdir -p ../output
cp asmr-live-hari6-api-dekat-hero-60dtk.mp4 qc-hari6-*.jpg ../output/
ls -lh ../output/
