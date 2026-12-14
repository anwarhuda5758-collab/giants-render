#!/bin/bash
# 1 file 1 render: ShadowLull HARI2 BESOK dapur kayu malam FINAL.
# Visual hari2 tim4 (api NO MOVE terkunci, jendela malam diam hujan
# hanya di kaca, perut anjing+kucing hidup, subscribe+lonceng) +
# asap kopi mengepul dari mug enamel meja kiri + suara mastering-dulu
# seamless crossfade 2 dtk equal-power (racikan hari2, tanpa fade
# ujung). Encode sekali 720p3000k keyframe tepat 2 dtk (GOP50),
# AAC 256k stereo 48 kHz. Jalan via workflow Render (input
# script=render-hari2-besok.sh). Aset base-hari2/api-asli/suara
# jernih/hujan-jauh sudah ada di repo asmr-nomove/.
set -euo pipefail
python3 -c "import PIL, numpy" 2>/dev/null || pip install -q pillow numpy
cd asmr-nomove
# Preflight cepat: compose 5 frame QC dulu. Crash compose (mis. fungsi
# asap duplikat menimpa definisi) gagal di detik awal, bukan di encode.
STILL=1 python3 render_hari2_besok.py
python3 render_hari2_besok.py
mkdir -p ../output
cp asmr-live-hari2-BESOK-DAPUR-KAYU-MALAM-NOMOVE-asap-kopi-seamless-60dtk.mp4 qc-hari2-besok-*.jpg qc-hari2-besok-audio.json ../output/
ls -lh ../output/
