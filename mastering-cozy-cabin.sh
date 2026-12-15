#!/usr/bin/env bash
set -euo pipefail
python3 -m pip install -q yt-dlp
mkdir -p output src
yt-dlp -f "bv*[height<=720]+ba/b[height<=720]" --merge-output-format mp4 -o "src/cozy-cabin.%(ext)s" "https://www.youtube.com/watch?v=skrVSr55SXo" || yt-dlp -f "b[height<=720]" -o "src/cozy-cabin.%(ext)s" "https://www.youtube.com/@Shadows777-w7c/live"
ls -lh src
SRC=$(ls src/cozy-cabin.* | head -1)
ffmpeg -y -v error -i "$SRC" -af "loudnorm=I=-16:TP=-1.5:LRA=11,acompressor=threshold=-18dB:ratio=3:attack=5:release=200,alimiter=limit=0.89" -c:v copy -c:a aac -b:a 192k output/cozy-cabin-mastered.mp4
ffmpeg -i output/cozy-cabin-mastered.mp4 -af loudnorm=print_format=json -f null - 2>&1 | tail -14
ls -lh output
