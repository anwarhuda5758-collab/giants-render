#!/usr/bin/env bash
# cover-tsukuyomi.sh — uji cover asli Negoro Angin (Demucs + RVC Tsukuyomi-chan)
# Workflow Render hanya meng-upload artifact output/**/*.mp4, jadi hasil akhir
# MP3 dibungkus ke output/*.mp4: video statis (thumbnail bila ada, kalau tidak
# layar warna) + audio cover, dan MP3 asli + QC ditempel sebagai ZIP di ekor
# file MP4. Ekstrak MP3 asli: unzip output/cover-negoro-angin-tsukuyomi.mp4
set -euo pipefail
bash tsukuyomi-2-demucs.sh
# Artikulasi jelas: protect maks aman 0.5, index-rate 0.8, echo tipis 0.04.
# Pitch control: F0_UP_KEY=0 (wanita->wanita, nada asli dipertahankan) + RMVPE.
MODEL_URL="https://tyc.rei-yumesaki.net/files/voice/tyc-rvc.zip" \
  F0_UP_KEY=0 F0_METHOD=rmvpe PROTECT=0.5 INDEX_RATE=0.8 ECHO_DECAY=0.04 \
  bash tsukuyomi-3-inferensi.sh

MP3="output/cover-negoro-angin-tsukuyomi.mp3"
MP4="output/cover-negoro-angin-tsukuyomi.mp4"
[ -s "$MP3" ] || { echo "ERROR: $MP3 tidak terbentuk" >&2; exit 1; }

echo "[cover-tsukuyomi] Bungkus MP3 -> $MP4 (artifact workflow hanya *.mp4)"
TMP_MP4="$(mktemp --suffix=.mp4)"
TMP_ZIP="$(mktemp --suffix=.zip)"
trap 'rm -f "$TMP_MP4" "$TMP_ZIP"' EXIT

if [ -s thumbnail.jpg ]; then
  ffmpeg -hide_banner -nostdin -y -loop 1 -framerate 1 -i thumbnail.jpg -i "$MP3" \
    -vf "scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2,format=yuv420p" \
    -c:v libx264 -preset veryfast -tune stillimage -r 1 \
    -c:a aac -b:a 256k -ar 48000 -shortest -movflags +faststart "$TMP_MP4"
else
  ffmpeg -hide_banner -nostdin -y -f lavfi -i color=c=0x1a1033:s=1280x720:r=1 -i "$MP3" \
    -c:v libx264 -preset veryfast -tune stillimage -pix_fmt yuv420p -r 1 \
    -c:a aac -b:a 256k -ar 48000 -shortest -movflags +faststart "$TMP_MP4"
fi

# Tempel MP3 asli + laporan QC sebagai ZIP di ekor MP4 (player mengabaikan
# ekor ini; unzip bisa membacanya). Tanpa ini MP3 hilang dari artifact.
python3 - "$TMP_ZIP" <<'PY'
import os, sys, zipfile
names = ["cover-negoro-angin-tsukuyomi.mp3", "qc-tsukuyomi.txt",
         "SHA256SUMS-tsukuyomi.txt", "vokal-tsukuyomi.wav"]
with zipfile.ZipFile(sys.argv[1], "w", zipfile.ZIP_DEFLATED) as z:
    for name in names:
        path = os.path.join("output", name)
        if os.path.isfile(path) and os.path.getsize(path) > 0:
            z.write(path, name)
            print(f"[cover-tsukuyomi] ZIP ekor MP4 += {name}")
PY
cat "$TMP_MP4" "$TMP_ZIP" > "$MP4"
[ -s "$MP4" ] || { echo "ERROR: $MP4 tidak terbentuk" >&2; exit 1; }
echo "[cover-tsukuyomi] $MP4 siap; ekstrak MP3 asli: unzip $MP4"
ls -lh output
