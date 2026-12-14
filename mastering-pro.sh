#!/bin/bash
# Mastering SAJA di GitHub Actions (mesin lokal Jo ringan).
# Urutan wajib Jo: mastering dulu -> preview audio disetujui Jo ->
# baru gabung footage (job render terpisah).
# Pakai: salin file ini jadi mastering-<nama>.sh, isi 4 variabel di
# bawah, push sumber suara ke repo, dispatch workflow Render dengan
# script itu. Hasil: output/<KELUAR> + output/qc-mastering.json.
# Catatan: workflow Render lama hanya mengunggah MP4; workflow
# Render Pro Paralel mengunggah juga m4a/wav/json (lihat yml.txt).
set -euo pipefail
SUMBER_API="${SUMBER_API:-sumber-api.m4a}"
SUMBER_HUJAN="${SUMBER_HUJAN:-}"          # kosong = tanpa hujan
KELUAR="${KELUAR:-suara-mastering-60dtk.m4a}"
DURASI="${DURASI:-60}"
[ -f "$SUMBER_API" ] || { echo "GAGAL: sumber $SUMBER_API tidak ada di repo"; exit 1; }
[ -f tools/mastering_jernih.py ] || { echo "GAGAL: tools/mastering_jernih.py tidak ada"; exit 1; }
# Dependensi terpin, hanya di runner GitHub (bukan mesin lokal Jo)
pip install -q -r tools/requirements.txt
mkdir -p output
ARGS=("$SUMBER_API" "output/$KELUAR" --durasi "$DURASI" --lufs -22.5 --cap 8 --ambang 10)
[ -n "$SUMBER_HUJAN" ] && ARGS+=(--hujan "$SUMBER_HUJAN" --hujan-di-bawah-db 20)
python3 tools/mastering_jernih.py "${ARGS[@]}" | tee output/qc-mastering.json
ffprobe -v error -show_entries stream=codec_name,sample_rate,channels \
  -of default=noprint_wrappers=1 "output/$KELUAR"
ls -lh output/
echo "SELESAI mastering di GitHub Actions: output/$KELUAR (preview Jo dulu)"
