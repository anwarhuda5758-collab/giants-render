#!/bin/bash
# Hari 7 Kabin Natal Hangat: 1 file 1 render GitHub Actions.
# 720p25 60dtk GOP50 keyframe2dtk 3000k AAC48k, subscribe+lonceng.
set -e
pip install -q pillow numpy
cd asmr-nomove
python3 render_hari7.py
mkdir -p ../output
cp asmr-live-hari7-kabin-natal-hangat-60dtk.mp4 qc-hari7-*.jpg ../output/
ls -lh ../output/
