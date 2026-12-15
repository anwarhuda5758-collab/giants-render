#!/usr/bin/env bash
set -euo pipefail
mkdir -p output audio
curl -L -o album.tar.gz "https://muse.ai/files/1528776000309971/1549045403783767/6yyri7hc2mytl6cjgwuim8v8/album-elevenlabs.tar.gz"
curl -L -o thumbnail.jpg "https://muse.ai/files/1528776000309971/1632670435543708/v1z7s2376wb5obcdzilhlm9f/thumbnail-full-album-24-lagu-1280x720.jpg"
tar xzf album.tar.gz
cp album/*.mp3 audio/
for f in audio/*.mp3; do ffmpeg -v error -y -i "$f" -af "highpass=f=30,loudnorm=I=-14:TP=-1.5:LRA=11" -codec:a libmp3lame -b:a 192k "audio/m-$(basename $f)"; done
ls audio/m-*.mp3 | sort | while read f; do echo "file '$PWD/$f'"; done > list.txt
ffmpeg -v error -y -f concat -safe 0 -i list.txt -codec:a libmp3lame -b:a 192k album.mp3
ffmpeg -v error -y -loop 1 -i thumbnail.jpg -i album.mp3 -codec:v libx264 -tune stillimage -codec:a aac -b:a 192k -pix_fmt yuv420p -shortest -r 25 output/full-album-elevenlabs.mp4
ls -lh output
