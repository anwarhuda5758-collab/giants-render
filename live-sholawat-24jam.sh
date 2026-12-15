#!/usr/bin/env bash
# live-sholawat-24jam.sh — Live sholawat 24 jam ke YouTube (akun aanhuda99)
# via GitHub Actions Pro, sambung bergantian per segmen.
#
# Batas job GitHub Actions hosted = 6 jam, jadi 24 jam dipecah 5 job
# dengan handover tiap 5 jam dan OVERLAP 10 menit supaya seamless:
# job berikutnya mulai stream 10 menit SEBELUM job lama berhenti, ke
# ingest satunya (primary/backup bergantian, key sama, setting identik),
# lalu YouTube failover ke feed yang masih jalan saat job lama berhenti.
# Jadwal konten: seg0 primary 0:00-5:00, seg1 backup 4:50-10:00,
# seg2 primary 9:50-15:00, seg3 backup 14:50-20:00, seg4 primary 19:50-24:00.
# Dispatch tiap job 40 menit sebelum stream-nya mulai (unduh 2,9 GB);
# total umur job maks 40m + 5j10m = 5j50m, di bawah batas 6 jam.
# WAIT_UNTIL (epoch detik) menyinkronkan mulai stream ke jam dinding
# supaya offset konten kedua feed yang overlap persis sama.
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
# Mode 2 LIVE (koreksi bro 2026-12-16, bukan 2 upload):
#   LIVE_PART=1  Live Bagian 1, konten jam 0-12, SEGMENT 0..2
#   LIVE_PART=2  Live Bagian 2, konten jam 12-24, SEGMENT 0..2
#   Tiap live 12 jam = 3 job (batas job 6 jam): seg0 0-5, seg1 4:50-10,
#   seg2 9:50-12 (relatif), overlap 10 menit primary/backup di dalam live.
#   POTONG di CUT_OFFSET (env, default 43200 = 12:00:00; isi hasil
#   cari-jeda-sholawat.sh, boleh desimal mis. 43123.456, rentang sah
#   39600..46800): seg2 Bagian 1 BERAKHIR tepat di CUT_OFFSET, seg0
#   Bagian 2 MULAI tepat di CUT_OFFSET. Seg0/seg1 Bagian 2 ikut bergeser
#   mengikuti CUT_OFFSET (overlap 10 menit tetap), durasi seg2 Bagian 2
#   menyesuaikan supaya tetap berakhir di 86400 (ekor sumber utuh).
#   Tanpa hilang, tanpa dobel di titik potong antar-live.
#   Transcode dengan -ss sebelum -i itu frame-accurate
#   (ffmpeg decode-buang sampai timestamp tujuan), bukan keyframe kasar.
#   Teruji 2026-12-16 tes 24 dtk: bagian1 12,000 dtk/360 frame +
#   bagian2 12,000 dtk/360 frame = sumber 24,000 dtk/720 frame.
#   Catatan: sumber asli durasinya 23:59:55 (terbaca di YouTube), jadi
#   Bagian 2 isinya 11:59:55 dan berakhir 5 dtk lebih awal; itu dari
#   sumbernya, bukan hilang di potongan.
#   Antar-live: event/link berbeda, jadi tidak bisa seamless di player
#   yang sama; Live 2 mulai tepat di CUT_OFFSET saat Live 1 selesai
#   (tanpa jeda konten), link Live 2 dipasang di deskripsi/pinned Live 1.
#   DRY_RUN=1    cetak mapping part/segmen/offset lalu keluar, tanpa unduh/live.
#   PREFLIGHT=1  hanya cek unduhan + probe, tidak live.
#   SEGMENT=n    segmen ke-n, default 0. Tanpa LIVE_PART: mode lama 0..4.
#   WAIT_UNTIL   epoch detik mulai stream (sinkron overlap), opsional.
#   CUT_OFFSET   titik potong antar-live (detik, boleh desimal), opsional.
#   START_OFFSET / STREAM_SECONDS  override offset/durasi, opsional
#                (menimpa mapping CUT_OFFSET; pakai hanya untuk uji).
set -euo pipefail
set +x

DRIVE_ID="${DRIVE_ID:-1lXVU6e19nO-3r0jAAvjLgs308qs4kt-T}"
SOURCE_URL="${SOURCE_URL:-https://drive.usercontent.google.com/download?id=${DRIVE_ID}&export=download&confirm=t}"
EXPECTED_SIZE="${EXPECTED_SIZE:-2943518048}"
SEGMENT="${SEGMENT:-0}"
LIVE_PART="${LIVE_PART:-}"
DRY_RUN="${DRY_RUN:-0}"
CUT_OFFSET="${CUT_OFFSET:-43200}"
# CUT_OFFSET boleh desimal (tengah jeda), jadi hitung pakai awk, bukan $(( )).
is_number() { [[ "$1" =~ ^[0-9]+(\.[0-9]+)?$ ]]; }
fmt_num() { awk -v v="$1" 'BEGIN { s = sprintf("%.3f", v); sub(/\.?0+$/, "", s); print s }'; }
add_num() { fmt_num "$(awk -v a="$1" -v b="$2" 'BEGIN { printf "%.3f", a + b }')"; }
sub_num() { fmt_num "$(awk -v a="$1" -v b="$2" 'BEGIN { printf "%.3f", a - b }')"; }
# offset & durasi konten per segmen (overlap 600 dtk di tiap handover)
if [ -n "$LIVE_PART" ]; then
  if ! is_number "$CUT_OFFSET" || ! awk -v c="$CUT_OFFSET" 'BEGIN { exit !(c >= 39600 && c <= 46800) }'; then
    echo "CUT_OFFSET harus angka 39600..46800 (jeda terdekat 12 jam ±1 jam), dapat: $CUT_OFFSET" >&2
    exit 1
  fi
  CUT_OFFSET="$(fmt_num "$CUT_OFFSET")"
  case "$LIVE_PART" in
    1) PART_BASE=0;            PART_END="$CUT_OFFSET" ;;
    2) PART_BASE="$CUT_OFFSET"; PART_END=86400 ;;
    *) echo "LIVE_PART harus 1 atau 2" >&2; exit 1 ;;
  esac
  case "$SEGMENT" in
    0) REL_OFFSET=0;     DEF_SECONDS=18000 ;;
    1) REL_OFFSET=17400; DEF_SECONDS=18600 ;;
    # segmen terakhir: berakhir tepat di PART_END (Bagian 1: CUT_OFFSET,
    # Bagian 2: 86400), berapa pun CUT_OFFSET hasil cari jeda.
    2) REL_OFFSET=35400; DEF_SECONDS="$(sub_num "$PART_END" "$(add_num "$PART_BASE" 35400)")" ;;
    *) echo "SEGMENT harus 0..2 untuk mode 2 live" >&2; exit 1 ;;
  esac
  DEF_OFFSET="$(add_num "$PART_BASE" "$REL_OFFSET")"
else
  case "$SEGMENT" in
    0) DEF_OFFSET=0;     DEF_SECONDS=18000 ;;
    1) DEF_OFFSET=17400; DEF_SECONDS=18600 ;;
    2) DEF_OFFSET=35400; DEF_SECONDS=18600 ;;
    3) DEF_OFFSET=53400; DEF_SECONDS=18600 ;;
    4) DEF_OFFSET=71400; DEF_SECONDS=15000 ;;
    *) echo "SEGMENT harus 0..4" >&2; exit 1 ;;
  esac
fi
START_OFFSET="${START_OFFSET:-$DEF_OFFSET}"
STREAM_SECONDS="${STREAM_SECONDS:-$DEF_SECONDS}"
WAIT_UNTIL="${WAIT_UNTIL:-0}"
if ! is_number "$START_OFFSET" || ! is_number "$STREAM_SECONDS"; then
  echo "START_OFFSET/STREAM_SECONDS harus angka (boleh desimal): $START_OFFSET/$STREAM_SECONDS" >&2
  exit 1
fi
START_OFFSET="$(fmt_num "$START_OFFSET")"
STREAM_SECONDS="$(fmt_num "$STREAM_SECONDS")"
if ! [[ "$WAIT_UNTIL" =~ ^[0-9]+$ ]]; then
  echo "WAIT_UNTIL harus epoch detik bilangan bulat: $WAIT_UNTIL" >&2
  exit 1
fi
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
if [ "$PREFLIGHT" != "1" ] && [ "$DRY_RUN" != "1" ] && [ -z "${YT_STREAM_KEY:-}" ]; then
  echo "YT_STREAM_KEY kosong: pasang secret di repo, jangan tulis key di script" >&2
  exit 1
fi
log "Cek awal OK: live_part=${LIVE_PART:-lama} segmen $SEGMENT, cut_offset=${CUT_OFFSET} dtk, offset ${START_OFFSET} dtk, stream ${STREAM_SECONDS} dtk, preflight=$PREFLIGHT"
if [ "$DRY_RUN" = "1" ]; then
  if [ $(( SEGMENT % 2 )) -eq 0 ]; then DRY_INGEST=primary; else DRY_INGEST=backup; fi
  log "DRY_RUN live_part=${LIVE_PART:-lama} segment=$SEGMENT ingest=$DRY_INGEST cut_offset=$CUT_OFFSET offset=$START_OFFSET seconds=$STREAM_SECONDS end=$(add_num "$START_OFFSET" "$STREAM_SECONDS")"
  exit 0
fi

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

# --- 4. Stream segmen ini (overlap handover primary/backup) -------------------
# Ingest bergantian: segmen genap primary, ganjil backup. Key sama.
if [ $(( SEGMENT % 2 )) -eq 0 ]; then INGEST="primary"; else INGEST="backup"; fi
log "Live segmen $SEGMENT ingest=$INGEST offset ${START_OFFSET} dtk selama ${STREAM_SECONDS} dtk"
# URL RTMP dibangun di variabel, tidak pernah di-echo / di-log.
if [ "$INGEST" = "primary" ]; then
  RTMP_URL="rtmp://a.rtmp.youtube.com/live2/${YT_STREAM_KEY}"
else
  RTMP_URL="rtmp://b.rtmp.youtube.com/live2/${YT_STREAM_KEY}?backup=1"
fi

# Sinkron jam dinding: tunggu sampai WAIT_UNTIL supaya feed overlap
# mulai di offset konten yang persis sama dengan feed yang sedang jalan.
NOW="$(date +%s)"
if [ "$WAIT_UNTIL" -gt "$NOW" ]; then
  log "Menunggu $(( WAIT_UNTIL - NOW )) dtk sampai jadwal mulai stream..."
  sleep $(( WAIT_UNTIL - NOW ))
fi

# Setting WAJIB identik di semua segmen (syarat failover primary/backup
# YouTube): transcode tetap 720p30, bitrate/keyframe/audio sama persis,
# bukan stream copy yang bisa beda antar segmen.
exec ffmpeg -hide_banner -loglevel warning -nostdin \
  -re -ss "$START_OFFSET" -i "$SRC" -t "$STREAM_SECONDS" \
  -vf "scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2,fps=30" \
  -c:v libx264 -preset veryfast -b:v 2500k -maxrate 2500k -bufsize 5000k \
  -g 60 -keyint_min 60 -sc_threshold 0 \
  -c:a aac -b:a 160k -ar 44100 -ac 2 \
  -f flv "$RTMP_URL"
