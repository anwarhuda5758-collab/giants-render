#!/usr/bin/env bash
set -euo pipefail
mkdir -p output
pip install -q yt-dlp
yt-dlp -x --audio-format mp3 --audio-quality 0 -o "output/lagu-asli.%(ext)s" "https://youtu.be/5hFBse-M3S8" || yt-dlp --extractor-args "youtube:player_client=android,web" -x --audio-format mp3 -o "output/lagu-asli.%(ext)s" "https://youtu.be/5hFBse-M3S8"
ls -lh output
