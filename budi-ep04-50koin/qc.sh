#!/usr/bin/env bash
# QC Budi Ep04: probe, durasi, frame awal-tengah-akhir tiap scene, loudness.
set -euo pipefail
cd "$(dirname "$0")"
F="${1:-$(ls -t output/*.mp4 2>/dev/null | head -1)}"
[ -n "${F:-}" ] && [ -f "$F" ] || { echo "QC FAIL: output MP4 tidak ada"; exit 1; }
echo "QC file: $F"
ffprobe -v error -show_entries format=duration,size -show_entries stream=width,height,r_frame_rate,codec_name -of default=nw=1 "$F"
W=$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$F")
H=$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$F")
DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$F")
[ "$W" = "${WIDTH:-1080}" ] && [ "$H" = "${HEIGHT:-1920}" ] || { echo "QC FAIL resolusi ${W}x${H}"; exit 1; }
awk "BEGIN{exit !(($DUR>20.7)&&($DUR<21.4))}" || { echo "QC FAIL durasi $DUR (target 21,0)"; exit 1; }
mkdir -p qc-frames
# awal/tengah/akhir + tiap pergantian scene & countdown
for t in 0.1 1.6 4.4 6.6 8.9 12.5 15.4 16.2 17.0 18.1 19.9 20.9; do
  ffmpeg -y -v error -ss "$t" -i "$F" -frames:v 1 -q:v 3 "qc-frames/t$t.jpg"
done
ls -lh qc-frames/
echo "--- loudnorm (cek saja) ---"
ffmpeg -i "$F" -af loudnorm=print_format=json -f null - 2>&1 | tail -14 || true
echo "QC_EXIT=0  (cek manual frame: teks persis VO, safe area, label PREVIEW bila tanpa VO, jawaban tidak tampil)"
