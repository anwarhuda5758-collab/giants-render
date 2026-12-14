#!/bin/bash
# 1 file 1 render: ShadowLull v7 ASAP KOPI.
# Visual v6 seamless persis (api NO MOVE, hujan hanya di kaca, perut
# hewan hidup, zoom, subscribe+lonceng) + asap mengepul halus dari
# gelas kopi kiri bawah (bbox final x253-319 y491-540, asap y~375-492,
# loop 4 dtk = 15 siklus/60 dtk mulus). Suara seamless jernih sama
# persis (mastering dulu, crossfade 2 dtk, tanpa jeda).
# 720p3000k keyframe tepat 2 dtk. Jalan via workflow Render lama
# (input script=render-asap-kopi-v7.sh) atau Render Pro.
set -euo pipefail
python3 -c "import PIL, numpy" 2>/dev/null || pip install -q pillow numpy
cd asmr-nomove
python3 render_asap_kopi_v7.py
mkdir -p ../output
cp asmr-live-api-NOMOVE-V7-ASAP-KOPI-seamless-jernih-60dtk.mp4 qc-asap-kopi-*.jpg qc-seamless-audio.json ../output/
ls -lh ../output/
