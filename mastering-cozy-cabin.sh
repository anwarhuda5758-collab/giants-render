#!/usr/bin/env bash
set -euo pipefail
python3 -m pip install -q -U yt-dlp
mkdir -p output src
yt-dlp --extractor-args "youtube:player_client=android,web" --download-sections "*0-600" -f "bv*[height<=720]+ba/b[height<=720]" --merge-output-format mp4 -o "src/cozy-cabin.%(ext)s" "https://www.youtube.com/watch?v=Uvo_dWbAthw" || yt-dlp --extractor-args "youtube:player_client=ios,tv" --download-sections "*0-600" -f "b[height<=720]" -o "src/cozy-cabin.%(ext)s" "https://www.youtube.com/watch?v=Uvo_dWbAthw"
ls -lh src
SRC=$(ls src/cozy-cabin.* | head -1)
echo "=== CEK SUARA ASLI ==="
ffmpeg -i "$SRC" -af loudnorm=print_format=json -f null - 2>&1 | tail -14
ffmpeg -i "$SRC" -af volumedetect -f null - 2>&1 | grep -E "mean_volume|max_volume"
echo "=== MASTERING BENING BERSIH LEMBUT ==="
ffmpeg -y -v error -i "$SRC" -af "highpass=f=40,lowpass=f=12000,equalizer=f=8000:t=q:w=1:g=-2,loudnorm=I=-16:TP=-1.5:LRA=11,acompressor=threshold=-18dB:ratio=3:attack=5:release=200,alimiter=limit=0.89" -c:v copy -c:a aac -b:a 192k output/cozy-cabin-mastered-10menit.mp4
echo "=== CEK SUARA MASTERED ==="
ffmpeg -i output/cozy-cabin-mastered-10menit.mp4 -af loudnorm=print_format=json -f null - 2>&1 | tail -14
ls -lh output
