#!/usr/bin/env bash
set -euo pipefail

mkdir -p output

ffmpeg -y \
  -f lavfi -i "testsrc=size=1920x1080:rate=30:duration=10" \
  -f lavfi -i "sine=frequency=440:sample_rate=48000:duration=10" \
  -c:v libx264 -pix_fmt yuv420p -r 30 \
  -c:a aac -b:a 128k \
  -shortest output/test.mp4

ls -lh output/test.mp4
ffprobe -hide_banner output/test.mp4 || true
