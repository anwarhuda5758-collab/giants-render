#!/bin/bash
# 1 file 1 render: ShadowLull v6 SEAMLESS (perbaikan jeda loop).
# Visual v6 jernih persis + suara mastering jernih loopify crossfade
# 2 dtk equal-power PCM, tanpa fade ujung, encode AAC sekali,
# 720p3000k keyframe 2 dtk. Jalan via Render Pro (render-pro.sh)
# atau workflow Render lama (input script=render-seamless-v6.sh).
set -euo pipefail
python3 -c "import PIL, numpy" 2>/dev/null || pip install -q pillow numpy
cd asmr-nomove
python3 render_seamless_v6.py
mkdir -p ../output
cp asmr-live-api-NOMOVE-V6-SEAMLESS-jernih-60dtk.mp4 qc-seamless-*.jpg qc-seamless-audio.json ../output/
ls -lh ../output/
