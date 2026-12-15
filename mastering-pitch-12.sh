#!/usr/bin/env bash
# mastering-pitch-12.sh — 12 lagu Jawa viral: pitch naik +3 semitone +
# mastering bening bersih lembut (loudnorm -14 LUFS, TP -1.5 dBTP).
# Judul persis: Negoro Angin, Laut Kidul, Terbelah Jadi Dua, Dahlia, Pulung,
# Pamit Rabi, Tamu Undangan, Denok, Ego Wong Tuo, Tunggal Eka, Rasah Bali, Nemen.
#
# Cara pakai:
#   bash mastering-pitch-12.sh            # 12 lagu paralel di satu runner
#   ONLY=negoro-angin bash mastering-pitch-12.sh   # satu lagu saja
# Untuk paralel penuh antar-runner, dispatch workflow Render 12 kali dengan
# script pembungkus mastering-pitch-<slug>.sh (satu run per lagu).
#
# Workflow Render hanya meng-upload artifact output/**/*.mp4, jadi tiap MP3
# hasil dibungkus ke output/<slug>-pitch3-mastering.mp4 (video statis + audio)
# dan MP3 asli + QC + SHA256 ditempel sebagai ZIP di ekor MP4.
# Ekstrak MP3 asli: unzip output/<slug>-pitch3-mastering.mp4
# Tanpa secret/token. 10 lagu yang gagal di run #48-#56,#58 di-hosting
# sementara di muse.ai/files (kedaluwarsa 2026-12-16 15:04 UTC) dan
# diunduh dari sana dulu; Drive publik jadi fallback. Negoro Angin &
# Rasah Bali (sukses) tetap dari Drive. Terbelah Jadi Dua di Drive privat
# (bukan anyone-reader), 11 lain anyone-reader tapi unduhan Drive dari
# runner tetap gagal untuk 9 di antaranya, jadi hosting dipakai.
set -uo pipefail

PITCH_SEMITONES="${PITCH_SEMITONES:-3}"
OUTPUT_DIR="${OUTPUT_DIR:-output}"
WORK_DIR="${WORK_DIR:-work-mastering-pitch-12}"
ONLY="${ONLY:-}"

# slug|Judul Persis|drive_file_id|hosted_url (boleh kosong)
SONGS=(
  "negoro-angin|Negoro Angin|1iDDeCYH7xMmujGOaDqpVbBDLxs4zzLyo|"
  "laut-kidul|Laut Kidul|1sm3cVtCY7-0NYV-gJGWJ1lDxiUK9WEs3|https://muse.ai/files/1528776000309971/2101203737950603/cvtamtkzyb83r5d0qcjb5gtq/laut-kidul.m4a"
  "terbelah-jadi-dua|Terbelah Jadi Dua|1HeyCBgsvuGGnurUWYlBMRosyKdvr2lYH|https://muse.ai/files/1528776000309971/1835856177633927/cmypys23ouqat1s1eheilet7/terbelah-jadi-dua.m4a"
  "dahlia|Dahlia|1NDv93xeGwqZ98mdkTfVlBvzQN-Jt2WLL|https://muse.ai/files/1528776000309971/2374847060021867/8n461f418g9ujxsu7ggalrcj/dahlia.m4a"
  "pulung|Pulung|1ltkdDGNIH-k2n-BkbkQl5ASuNVynZ5N-|https://muse.ai/files/1528776000309971/1169122052376730/k8n27a8u5co4bqtml9nokz23/pulung.m4a"
  "pamit-rabi|Pamit Rabi|11d66EW-vpgKb5hZslH-hMCaQTKIIJN9L|https://muse.ai/files/1528776000309971/1531876355425354/gp1iexlxvhwhneek6yx34zml/pamit-rabi.m4a"
  "tamu-undangan|Tamu Undangan|1BmgGtGg3DseboZRlgUFJtODk2C_xDeL7|https://muse.ai/files/1528776000309971/1719661363020857/40mgc0yu8i2p0nk5xeg7r327/tamu-undangan.m4a"
  "denok|Denok|1pBryhpcNcFJtpEZ6ZmPW_6pSiSpJzsIL|https://muse.ai/files/1528776000309971/2219517842318245/99tpjezdg42n4xahokra8myy/denok.m4a"
  "ego-wong-tuo|Ego Wong Tuo|1EPjGiuBi78h9ycTjrYWUH04VrGn6HGcf|https://muse.ai/files/1528776000309971/2158530991690908/japzuuvymayb7ey68v1rcyoh/ego-wong-tuo.m4a"
  "tunggal-eka|Tunggal Eka|1LZvVhtgbq2o02v-KOnJJJUMOTLqfXGEo|https://muse.ai/files/1528776000309971/1534671858523894/thpe30htc82h6juuzt4z7kqm/tunggal-eka.m4a"
  "rasah-bali|Rasah Bali|1Cx-Xh5EkE0bE4lJN9vlpGqVm3Gci3U-j|"
  "nemen|Nemen|1_lJl0xETJyK8_4ZzJkhmwbadReAgnx6i|https://muse.ai/files/1528776000309971/1642572030506726/nid25hn7hqyww61gfzchp3yh/nemen.mp3"
)

export PIP_DISABLE_PIP_VERSION_CHECK=1 PYTHONNOUSERSITE=1 DO_NOT_TRACK=1
mkdir -p "$OUTPUT_DIR" "$WORK_DIR"
log() { echo "[mastering-pitch-12] $*"; }

# --- 1. Cek murah di awal -----------------------------------------------------
bash -n "$0" || { echo "sintaks script rusak" >&2; exit 1; }
for cmd in ffmpeg ffprobe python3 curl; do
  command -v "$cmd" >/dev/null || { echo "$cmd tidak ada di runner" >&2; exit 1; }
done
python3 -c "import json, math, os, re, sys, zipfile; print('[mastering-pitch-12] modul python OK')" || exit 1
FILTERS="$(ffmpeg -hide_banner -filters 2>/dev/null)"
for f in loudnorm highpass equalizer treble aresample; do
  grep -qw "$f" <<<"$FILTERS" || { echo "filter ffmpeg '$f' tidak tersedia" >&2; exit 1; }
done
PITCH_FACTOR="$(python3 -c "print(f'{2 ** (${PITCH_SEMITONES} / 12):.12f}')")"
TEMPO_FACTOR="$(python3 -c "print(f'{2 ** (-${PITCH_SEMITONES} / 12):.12f}')")"
if grep -qw rubberband <<<"$FILTERS"; then
  PITCH_CHAIN="rubberband=pitch=${PITCH_FACTOR}"
else
  PITCH_CHAIN="asetrate=48000*${PITCH_FACTOR},aresample=48000,atempo=${TEMPO_FACTOR}"
fi
log "Pitch +${PITCH_SEMITONES} semitone, chain: $PITCH_CHAIN"
python3 --version; ffmpeg -version | head -1

if [ -n "$ONLY" ]; then
  ok=0
  for entry in "${SONGS[@]}"; do [ "${entry%%|*}" = "$ONLY" ] && ok=1; done
  [ "$ok" = 1 ] || { echo "ONLY='$ONLY' tidak dikenal" >&2; exit 1; }
fi

# Venv gdown disiapkan sekali sebelum paralel (hindari race install).
VENV_DIR="$WORK_DIR/.venv-gdown"
if [ ! -x "$VENV_DIR/bin/python" ]; then
  python3 -m venv "$VENV_DIR" && "$VENV_DIR/bin/python" -m pip install -q "gdown==5.2.0" \
    || log "gdown tidak terinstall, fallback unduh hanya curl"
fi

is_audio() {
  [ -s "$1" ] || return 1
  ffprobe -v error -select_streams a -show_entries stream=codec_type \
    -of csv=p=0 "$1" 2>/dev/null | grep -q audio
}
dur() { ffprobe -v error -show_entries format=duration -of csv=p=0 "$1"; }

process_one() {
  local slug="$1" title="$2" drive_id="$3" hosted_url="${4:-}"
  local base="${slug}-pitch${PITCH_SEMITONES}-mastering"
  local wd="$WORK_DIR/$slug"
  mkdir -p "$wd"
  lg() { echo "[$slug] $*"; }
  local src="$wd/source.bin"
  lg "Unduh $title (hosted=${hosted_url:-kosong} drive_id=$drive_id)..."
  if [ -n "$hosted_url" ]; then
    curl -sL --fail --retry 3 --retry-delay 5 -o "$src" "$hosted_url" || true
    lg "Hosted: ukuran $(stat -c%s "$src" 2>/dev/null || echo 0) byte"
  fi
  if ! is_audio "$src"; then
    curl -sL --fail --retry 3 --retry-delay 5 -o "$src" \
      "https://drive.usercontent.google.com/download?id=${drive_id}&export=download&confirm=t" || true
  fi
  if ! is_audio "$src"; then
    curl -sL --fail --retry 3 --retry-delay 5 -o "$src" \
      "https://drive.google.com/uc?export=download&id=${drive_id}&confirm=t" || true
  fi
  if ! is_audio "$src" && [ -x "$VENV_DIR/bin/python" ]; then
    "$VENV_DIR/bin/python" -m gdown "$drive_id" -O "$src" --fuzzy || true
  fi
  if ! is_audio "$src"; then
    lg "ERROR: unduhan bukan audio (hosted+Drive+gdown gagal). Ukuran=$(stat -c%s "$src" 2>/dev/null || echo 0) head=$(head -c 120 "$src" 2>/dev/null | tr '\n' ' ')"
    return 1
  fi
  local src_dur; src_dur="$(dur "$src")"
  lg "Sumber OK: $(du -h "$src" | cut -f1), durasi ${src_dur} dtk"

  local pre="aresample=48000,${PITCH_CHAIN},highpass=f=35,equalizer=f=3500:width_type=o:width=1:g=1.5,treble=g=1:f=9000"
  local pitched="$wd/pitched.wav"
  ffmpeg -hide_banner -nostdin -y -v error -i "$src" -vn -map_metadata -1 \
    -af "$pre" -ac 2 -ar 48000 -c:a pcm_s16le "$pitched" || { lg "ERROR pitch/EQ"; return 1; }

  ffmpeg -hide_banner -nostdin -i "$pitched" \
    -af "loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json" -f null - 2>"$wd/measure.log"
  python3 - "$wd/measure.log" "$wd/measure.json" <<'PY' || return 1
import json, re, sys
text = open(sys.argv[1], encoding="utf-8", errors="replace").read()
blocks = re.findall(r"\{[^{}]*\"input_i\"[^{}]*\}", text, re.S)
if not blocks:
    sys.exit("hasil ukur loudnorm tidak ditemukan")
json.dump(json.loads(blocks[-1]), open(sys.argv[2], "w"))
PY
  local m_i m_tp m_lra m_thresh m_offset
  read -r m_i m_tp m_lra m_thresh m_offset <<<"$(python3 -c "
import json
d = json.load(open('$wd/measure.json'))
print(d['input_i'], d['input_tp'], d['input_lra'], d['input_thresh'], d['target_offset'])")"

  local master="$wd/master.wav"
  ffmpeg -hide_banner -nostdin -y -v error -i "$pitched" \
    -af "loudnorm=I=-14:TP=-1.5:LRA=11:measured_I=${m_i}:measured_TP=${m_tp}:measured_LRA=${m_lra}:measured_thresh=${m_thresh}:offset=${m_offset}:linear=true,aresample=48000" \
    -ac 2 -ar 48000 -c:a pcm_s16le "$master" || { lg "ERROR loudnorm pass 2"; return 1; }

  local mp3="$OUTPUT_DIR/${base}.mp3"
  ffmpeg -hide_banner -nostdin -y -v error -i "$master" \
    -map_metadata -1 -c:a libmp3lame -b:a 320k -ar 48000 "$mp3" || { lg "ERROR encode MP3"; return 1; }
  local mp3_dur; mp3_dur="$(dur "$mp3")"
  awk -v a="$src_dur" -v b="$mp3_dur" 'BEGIN{d=a-b; if(d<0)d=-d; exit !(d<2)}' \
    || { lg "ERROR durasi hasil ${mp3_dur} beda jauh dari sumber ${src_dur}"; return 1; }

  local qc="$OUTPUT_DIR/qc-${base}.txt"
  {
    echo "$title pitch +${PITCH_SEMITONES} semitone + mastering bening bersih lembut"
    echo "sumber_drive_id=${drive_id} durasi_sumber=${src_dur} durasi_hasil=${mp3_dur}"
    echo "target_loudnorm=-14 LUFS TP=-1.5 dBTP"
    ffmpeg -hide_banner -nostdin -i "$mp3" \
      -af "loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json" -f null - 2>&1 | sed -n '/{/,/}/p'
    ffmpeg -hide_banner -nostdin -i "$mp3" -af volumedetect -f null - 2>&1 \
      | grep -E "mean_volume|max_volume" || true
  } > "$qc"
  ( cd "$OUTPUT_DIR" && sha256sum "${base}.mp3" "qc-${base}.txt" > "SHA256SUMS-${base}.txt" )

  local mp4="$OUTPUT_DIR/${base}.mp4" tmp_mp4="$wd/tmp.mp4" tmp_zip="$wd/tmp.zip"
  if [ -s thumbnail.jpg ]; then
    ffmpeg -hide_banner -nostdin -y -v error -loop 1 -framerate 1 \
      -i thumbnail.jpg -i "$mp3" \
      -vf "scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2,format=yuv420p" \
      -c:v libx264 -preset veryfast -tune stillimage -r 1 \
      -c:a aac -b:a 256k -ar 48000 -shortest -movflags +faststart "$tmp_mp4" || { lg "ERROR bungkus MP4"; return 1; }
  else
    ffmpeg -hide_banner -nostdin -y -v error -f lavfi \
      -i color=c=0x1a1033:s=1280x720:r=1 -i "$mp3" \
      -c:v libx264 -preset veryfast -tune stillimage -pix_fmt yuv420p -r 1 \
      -c:a aac -b:a 256k -ar 48000 -shortest -movflags +faststart "$tmp_mp4" || { lg "ERROR bungkus MP4"; return 1; }
  fi
  python3 - "$tmp_zip" "$OUTPUT_DIR" "$base" <<'PY' || return 1
import os, sys, zipfile
zip_path, out_dir, base = sys.argv[1], sys.argv[2], sys.argv[3]
with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
    for name in [f"{base}.mp3", f"qc-{base}.txt", f"SHA256SUMS-{base}.txt"]:
        path = os.path.join(out_dir, name)
        if os.path.isfile(path) and os.path.getsize(path) > 0:
            z.write(path, name)
PY
  cat "$tmp_mp4" "$tmp_zip" > "$mp4"
  [ -s "$mp4" ] || { lg "ERROR MP4 tidak terbentuk"; return 1; }
  lg "SELESAI $title -> $mp4 (MP3 asli di ekor ZIP: unzip $mp4)"
}

# --- 2. Jalankan: satu lagu (ONLY) atau 12 paralel ----------------------------
declare -a PIDS=() LABELS=()
found=0
for entry in "${SONGS[@]}"; do
  IFS='|' read -r slug title drive_id hosted_url <<<"$entry"
  if [ -n "$ONLY" ] && [ "$ONLY" != "$slug" ]; then continue; fi
  found=1
  process_one "$slug" "$title" "$drive_id" "$hosted_url" > "$WORK_DIR/$slug.log" 2>&1 &
  PIDS+=($!); LABELS+=("$slug ($title)")
done
[ "$found" = 1 ] || { echo "ONLY='$ONLY' tidak dikenal" >&2; exit 1; }

fail=0
for i in "${!PIDS[@]}"; do
  if wait "${PIDS[$i]}"; then
    log "OK   ${LABELS[$i]}"
  else
    log "GAGAL ${LABELS[$i]}"
    fail=1
  fi
  slug="${LABELS[$i]%% *}"
  tail -5 "$WORK_DIR/$slug.log" || true
done

ls "$OUTPUT_DIR"/*.mp4 >/dev/null 2>&1 || { echo "tidak ada MP4 di $OUTPUT_DIR untuk artifact" >&2; exit 1; }
ls -lh "$OUTPUT_DIR"
[ "$fail" = 0 ] || { log "Ada lagu yang gagal, lihat log di atas"; exit 1; }
log "Semua lagu selesai."
