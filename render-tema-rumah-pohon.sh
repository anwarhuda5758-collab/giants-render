#!/bin/bash
# Render FINAL 60dtk Tema Rumah Pohon kembang-kempis CEPAT (anjing 20/mnt, kucing 25/mnt)
# di GitHub Actions Pro. Bukan lokal, bukan VPS live.
# Catatan: api b64 dipecah part0+part1 karena push GitHub 413 untuk body besar; digabung di sini.
set -euo pipefail
cd "$(dirname "$0")"
python3 -c "import PIL, numpy" 2>/dev/null || pip install -q pillow numpy
cd tema-rumah-pohon
if [ ! -f api-terbaru-pexels7330824.mp4.b64 ]; then
  cat api-terbaru-pexels7330824.mp4.b64.part0 api-terbaru-pexels7330824.mp4.b64.part1 > api-terbaru-pexels7330824.mp4.b64
fi
if [ ! -f suara-tetap-v2.m4a ]; then
  base64 -d suara-tetap-v2.m4a.b64 > suara-tetap-v2.m4a
fi
STILL=1 python3 render_tema_rumah_pohon.py
DUR=60 OUT=asmr-live-TEMA-RUMAH-POHON-60dtk.mp4 python3 render_tema_rumah_pohon.py
mkdir -p ../output
cp asmr-live-TEMA-RUMAH-POHON-60dtk.mp4 ../output/
cp qc-rumahpohon-*.jpg ../output/
ls -la ../output/
