#!/usr/bin/env bash
# live-sholawat-24jam.sh — Live sholawat 24 jam ke YouTube (akun aanhuda99)
# via GitHub Actions Pro, sambung bergantian per segmen.
#
# Batas job GitHub Actions hosted = 6 jam, jadi 24 jam dipecah 4 segmen
# x 5,5 jam (SEGMENT=0,1,2,3). Tiap segmen: unduh file, lompat ke offset
# segmen, stream RTMP ke YouTube dengan stream key yang sama.
#
# STREAM KEY: hanya dari env YT_STREAM_KEY (GitHub Actions secret).
# Tidak pernah ditulis di file ini, tidak di-echo, tidak masuk log.
# Workflow harus memasang: env: YT_STREAM_KEY: ${{ secrets.YT_STREAM_KEY }}
#
# SUMBER: file Drive SHOLAWAT 24 JAM.mp4 (2.943.518.048 byte).
# Per 2026-12-16 file ini masih PRIVAT (shared=false): unduhan publik
# membalas halaman login Google, runner TIDAK bisa mengunduhnya.
# Sebelum dispatch: ubah sharing Drive jadi "siapa saja yang punya link"
# (anyone-reader), atau isi SOURCE_URL dengan hosting lain yang bisa
# diunduh runner. Script gagal terlihat jelas kalau yang terunduh HTML.
#
# Mode:
#   PREFLIGHT=1  hanya cek unduhan + probe, tidak live.
#   SEGMENT=n    segmen ke-n (0..3), default 0.
#   SEGMENT_SECONDS  durasi per segmen, default 19800 (5,5 jam).
set -euo pipefail
set +x

DRIVE_ID="${DRIVE_ID:-1lXVU6e19nO-3r0jAAvjLgs308qs4kt-T}"
SOURCE_URL="${SOURCE_URL:-https://drive.usercontent.google.com/download?id=${DRIVE_ID}&export=download&confirm=t}"
EXPECTED_SIZE="${EXPECTED_SIZE:-2943518048}"
SEGMENT="${SEGMENT:-0}"
SEGMENT_SECONDS="${SEGMENT_SECONDS:-19800}"
PREFLIGHT="${PREFLIGHT:-0}"
WORK_DIR="${WORK_DIR:-work-live-sholawat}"
SRC="$WORK_DIR/sholawat-24-jam.mp4"
mkdir -p "$WORK_DIR"
log() { echo "[live-sholawat] $*"; }

# --- 1. Cek murah di awal -----------------------------------------------------
bash -n "$0" || { echo "sintaks script rusak" >&2; exit 1; }
for cmd in ffmpeg ffprobe curl python3; do
  command -v "$cmd" >/dev/null || { echo "$cmd tidak ada di runner" >&2; exit 1; }
done
case "$SEGMENT" in 0|1|2|3) ;; *) echo "SEGMENT harus 0..3" >&2; exit 1;; esac
if [ "$PREFLIGHT" != "1" ] && [ -z "${YT_STREAM_KEY:-}" ]; then
  echo "YT_STREAM_KEY kosong: pasang secret di repo, jangan tulis key di script" >&2
  exit 1
fi
log "Cek awal OK: segmen $SEGMENT, ${SEGMENT_SECONDS} dtk, preflight=$PREFLIGHT"

# --- 2. Unduh sumber + pastikan bukan halaman login ---------------------------
if [ ! -s "$SRC" ]; then
  log "Unduh sumber (2,9 GB)..."
  curl -sL --fail --retry 3 --retry-delay 10 -o "$SRC" "$SOURCE_URL" \
    || { echo "ERROR unduh sumber gagal" >&2; exit 1; }
fi
SIZE="$(stat -c%s "$SRC")"
HEAD4="$(head -c 4 "$SRC" | od -An -tx1 | tr -d ' \n')"
# HTML login Google mulai dengan '<!do' = 3c21646f ; MP4 punya 'ftyp' di byte 4-7
FTYP="$(dd if="$SRC" bs=1 skip=4 count=4 2>/dev/null || true)"
if [ "$FTYP" != "ftyp" ]; then
  echo "ERROR sumber bukan MP4 (head=$HEAD4, ukuran=$SIZE). Kemungkinan file Drive masih privat / halaman login." >&2
  echo "Ubah sharing Drive jadi anyone-reader atau isi SOURCE_URL lain, lalu coba lagi." >&2
  exit 1
fi
if [ "$SIZE" != "$EXPECTED_SIZE" ]; then
  log "PERINGATAN ukuran $SIZE != perkiraan $EXPECTED_SIZE (lanjut, probe yang menentukan)"
fi

# --- 3. Probe durasi + codec --------------------------------------------------
DUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$SRC")"
VCODEC="$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_name,width,height -of csv=p=0 "$SRC")"
ACODEC="$(ffprobe -v error -select_streams a:0 -show_entries stream=codec_name -of csv=p=0 "$SRC" || true)"
log "Probe: durasi=${DUR} dtk, video=$VCODEC, audio=$ACODEC, ukuran=$SIZE"
python3 - "$DUR" <<'PY' || { echo "ERROR durasi sumber tidak terbaca / terlalu pendek" >&2; exit 1; }
import sys
d = float(sys.argv[1])
print(f"[live-sholawat] durasi sumber {d/3600:.2f} jam")
sys.exit(0 if d > 3600 else 1)
PY

if [ "$PREFLIGHT" = "1" ]; then
  log "PREFLIGHT LOLOS: runner bisa unduh + probe sumber. Belum live."
  exit 0
fi

# --- 4. Stream segmen ini ------------------------------------------------------
OFFSET=$(( SEGMENT * SEGMENT_SECONDS ))
log "Live segmen $SEGMENT mulai offset ${OFFSET} dtk selama ${SEGMENT_SECONDS} dtk"
# URL RTMP dibangun di variabel, tidak pernah di-echo / di-log.
RTMP_URL="rtmp://a.rtmp.youtube.com/live2/${YT_STREAM_KEY}"

# Copy codec kalau sudah H.264+AAC (hemat CPU runner), selain itu transcode 720p.
if echo "$VCODEC" | grep -q '^h264' && [ "$ACODEC" = "aac" ]; then
  log "Codec cocok: stream copy"
  exec ffmpeg -hide_banner -loglevel warning -nostdin \
    -re -ss "$OFFSET" -i "$SRC" -t "$SEGMENT_SECONDS" \
    -c copy -f flv "$RTMP_URL"
else
  log "Codec tidak cocok: transcode H.264 720p + AAC"
  exec ffmpeg -hide_banner -loglevel warning -nostdin \
    -re -ss "$OFFSET" -i "$SRC" -t "$SEGMENT_SECONDS" \
    -vf "scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2,fps=30" \
    -c:v libx264 -preset veryfast -b:v 2500k -maxrate 2500k -bufsize 5000k \
    -g 60 -keyint_min 60 -sc_threshold 0 \
    -c:a aac -b:a 160k -ar 44100 \
    -f flv "$RTMP_URL"
fi
