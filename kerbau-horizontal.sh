#!/usr/bin/env bash
# kerbau-horizontal.sh — kerbau1.mp4 (Drive) jadi horizontal 16:9.
# Visual kembar 2 bagian saja: kiri normal 960x1080 penuh,
# kanan hflip (mirror) 960x1080 penuh, crop penuh (scale increase + crop).
# TANPA background blur / overlay / kotak-kotak: hstack langsung = 1920x1080.
# Hasil 1920x1080 + contoh 5 detik untuk cek frame.
# CONTOH_SAJA=1 berhenti setelah contoh 5 detik (cek gaya sebelum render penuh).
# Audio dimastering loudnorm -14 LUFS / TP -1.5 bila ada audio.
set -euo pipefail

OUTPUT_DIR="${OUTPUT_DIR:-output}"
WORK_DIR="${WORK_DIR:-work-kerbau}"
SRC="$WORK_DIR/kerbau1.mp4"
OUT="$OUTPUT_DIR/kerbau1-horizontal.mp4"
CONTOH="$OUTPUT_DIR/kerbau1-horizontal-contoh.mp4"
FILE_ID="1jqOVMp0NY8xH3CXOxvvAjbUICRngyySB"
EXPECTED_SIZE=633414262

mkdir -p "$OUTPUT_DIR" "$WORK_DIR"
log() { echo "[kerbau] $*"; }

# --- 1. Cek murah di awal ---
bash -n "$0" || { echo "sintaks rusak" >&2; exit 1; }
for cmd in ffmpeg ffprobe curl python3; do
  command -v "$cmd" >/dev/null || { echo "$cmd tidak ada" >&2; exit 1; }
done
FILTERS="$(ffmpeg -hide_banner -filters 2>/dev/null)"
for f in split scale crop format setsar loudnorm hflip hstack; do
  grep -qw "$f" <<<"$FILTERS" || { echo "filter $f tidak tersedia" >&2; exit 1; }
done
ENCODERS="$(ffmpeg -hide_banner -encoders 2>/dev/null)"
for e in libx264 aac; do
  grep -qw "$e" <<<"$ENCODERS" || { echo "encoder $e tidak tersedia" >&2; exit 1; }
done
ffmpeg -version | head -1
log "Cek awal OK"

# --- 2. Unduh dari Drive + verifikasi ukuran & magic ---
if [ ! -s "$SRC" ] || [ "$(stat -c%s "$SRC")" != "$EXPECTED_SIZE" ]; then
  log "Unduh kerbau1.mp4 dari Drive (633 MB)..."
  curl -sL --fail --retry 3 --retry-delay 5 \
    -o "$SRC" \
    "https://drive.usercontent.google.com/download?id=${FILE_ID}&export=download&confirm=t" \
    || { echo "ERROR unduh Drive gagal" >&2; exit 1; }
fi
SIZE="$(stat -c%s "$SRC")"
[ "$SIZE" = "$EXPECTED_SIZE" ] || { echo "ERROR ukuran tidak cocok: $SIZE != $EXPECTED_SIZE (halaman login/kuota?)" >&2; exit 1; }
MAGIC="$(head -c 12 "$SRC" | tail -c 8)"
case "$MAGIC" in *ftyp*) ;; *) echo "ERROR bukan MP4: magic=$MAGIC" >&2; exit 1;; esac
log "Unduhan OK: $SIZE byte, MP4 valid"

# --- 3. Probe resolusi asli ---
probe() { ffprobe -v error -select_streams v:0 -show_entries stream="$1" -of csv=p=0 "$SRC"; }
W="$(probe width)"; H="$(probe height)"
DUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$SRC")"
ROT="$(ffprobe -v error -select_streams v:0 -show_entries stream_tags=rotate -of csv=p=0 "$SRC" || true)"
HAS_AUDIO="$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$SRC" | head -1 || true)"
log "Asli: ${W}x${H}, durasi ${DUR}s, rotate=${ROT:-0}, audio=${HAS_AUDIO:-tidak ada}"
[ -n "$W" ] && [ -n "$H" ] || { echo "ERROR probe resolusi gagal" >&2; exit 1; }

# 2 bagian penuh: tiap sisi scale increase lalu crop tepat 960x1080.
FILTER="[0:v]split=2[kiri0][kanan0];[kiri0]scale=960:1080:force_original_aspect_ratio=increase,crop=960:1080,setsar=1[kiri];[kanan0]hflip,scale=960:1080:force_original_aspect_ratio=increase,crop=960:1080,setsar=1[kanan];[kiri][kanan]hstack,format=yuv420p,setsar=1[v]"

render() {
  local out="$1"; shift
  if [ -n "$HAS_AUDIO" ]; then
    ffmpeg -y -v error -stats "$@" -i "$SRC" -filter_complex "$FILTER" \
      -map "[v]" -map 0:a:0 -af "loudnorm=I=-14:TP=-1.5:LRA=11" \
      -c:v libx264 -preset medium -crf 20 -r 30 \
      -c:a aac -b:a 192k -ar 48000 -movflags +faststart "$out"
  else
    ffmpeg -y -v error -stats "$@" -i "$SRC" -filter_complex "$FILTER" \
      -map "[v]" -an \
      -c:v libx264 -preset medium -crf 20 -r 30 \
      -movflags +faststart "$out"
  fi
}

# --- 4. Contoh 5 detik dulu, verifikasi 1920x1080 ---
log "Render contoh 5 detik..."
render "$CONTOH" -ss 5 -t 5
CW="$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$CONTOH")"
CH="$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$CONTOH")"
[ "$CW" = "1920" ] && [ "$CH" = "1080" ] || { echo "ERROR contoh bukan 1920x1080: ${CW}x${CH}" >&2; exit 1; }
log "Contoh OK: 1920x1080 (kiri 960x1080 + kanan mirror 960x1080, penuh)"
if [ "${CONTOH_SAJA:-0}" = "1" ]; then
  ls -lh "$CONTOH"
  log "SELESAI CONTOH SAJA: $CONTOH — cek dulu, render penuh belum jalan"
  exit 0
fi

# --- 5. Render penuh ---
log "Render penuh horizontal 1920x1080 visual kembar kanan-kiri mirror..."
render "$OUT"

# --- 6. QC hasil ---
[ -s "$OUT" ] || { echo "ERROR hasil tidak ada" >&2; exit 1; }
OW="$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$OUT")"
OH="$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$OUT")"
ODUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT")"
[ "$OW" = "1920" ] && [ "$OH" = "1080" ] || { echo "ERROR hasil bukan 1920x1080: ${OW}x${OH}" >&2; exit 1; }
python3 -c "
import sys
src, out = float('$DUR'), float('$ODUR')
print(f'[kerbau] QC durasi asli {src:.2f}s hasil {out:.2f}s selisih {abs(src-out):.2f}s')
sys.exit(0 if abs(src-out) < 3 else 1)
" || { echo "ERROR durasi hasil meleset" >&2; exit 1; }
if [ -n "$HAS_AUDIO" ]; then
  ffmpeg -hide_banner -i "$OUT" -af loudnorm=print_format=json -f null - 2>&1 | tail -15 || true
fi
ls -lh "$OUT" "$CONTOH"
log "SELESAI: $OUT (1920x1080) + $CONTOH"
