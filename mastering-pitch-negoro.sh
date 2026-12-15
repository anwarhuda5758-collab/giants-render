#!/usr/bin/env bash
# mastering-pitch-negoro.sh — Negoro Angin: pitch naik +3 semitone + mastering
# bening bersih lembut (loudnorm -14 LUFS, TP -1.5 dBTP), tanpa ganti suara.
# Pipeline: unduh file dari Google Drive bro -> pitch +3 (rubberband, tempo
# tetap; fallback asetrate+atempo) -> mastering 2-pass loudnorm -> MP3 320k.
# Workflow Render hanya meng-upload artifact output/**/*.mp4, jadi MP3 hasil
# dibungkus ke output/*.mp4 (video statis + audio) dan MP3 asli + QC ditempel
# sebagai ZIP di ekor MP4. Ekstrak MP3 asli: unzip output/<nama>.mp4
# Tanpa secret/token: file Drive harus bisa diakses publik ("siapa saja yang
# punya link"); kalau tidak, script gagal terlihat dengan pesan jelas.
#
# Env opsional:
#   DRIVE_FILE_ID=1iDDeCYH7xMmujGOaDqpVbBDLxs4zzLyo  PITCH_SEMITONES=3
#   SRC_FILE=/path/lokal.mp3   (lewati unduh Drive, untuk tes lokal)
#   OUTPUT_DIR=output          WORK_DIR=work-mastering-pitch
set -euo pipefail

DRIVE_FILE_ID="${DRIVE_FILE_ID:-1iDDeCYH7xMmujGOaDqpVbBDLxs4zzLyo}"
PITCH_SEMITONES="${PITCH_SEMITONES:-3}"
OUTPUT_DIR="${OUTPUT_DIR:-output}"
WORK_DIR="${WORK_DIR:-work-mastering-pitch}"
BASENAME="negoro-angin-pitch${PITCH_SEMITONES}-mastering"

export PIP_DISABLE_PIP_VERSION_CHECK=1 PYTHONNOUSERSITE=1 DO_NOT_TRACK=1
mkdir -p "$OUTPUT_DIR" "$WORK_DIR"
log() { echo "[mastering-pitch] $*"; }
die() { echo "[mastering-pitch] ERROR: $*" >&2; exit 1; }
dur() { ffprobe -v error -show_entries format=duration -of csv=p=0 "$1"; }
is_audio() {
  [ -s "$1" ] || return 1
  local probe
  probe="$(ffprobe -v error -select_streams a \
    -show_entries stream=codec_type -of csv=p=0 "$1" 2>/dev/null || true)"
  grep -q audio <<<"$probe"
}

# --- 1. Cek murah di awal: sintaks, tool, modul, filter ----------------------
# Kegagalan harus muncul dalam hitungan detik, bukan setelah unduh/proses lama.
bash -n "$0" || die "sintaks script ini rusak"
for cmd in ffmpeg ffprobe python3 curl; do
  command -v "$cmd" >/dev/null || die "$cmd tidak ada di runner"
done
python3 -c "import json, math, os, sys, zipfile; print('[mastering-pitch] modul python OK')"
FILTERS="$(ffmpeg -hide_banner -filters 2>/dev/null)"
for f in loudnorm highpass equalizer treble aresample; do
  grep -qw "$f" <<<"$FILTERS" || die "filter ffmpeg '$f' tidak tersedia"
done
PITCH_FACTOR="$(python3 -c "print(f'{2 ** (${PITCH_SEMITONES} / 12):.12f}')")"
TEMPO_FACTOR="$(python3 -c "print(f'{2 ** (-${PITCH_SEMITONES} / 12):.12f}')")"
if grep -qw rubberband <<<"$FILTERS"; then
  PITCH_CHAIN="rubberband=pitch=${PITCH_FACTOR}"
  log "Pitch +${PITCH_SEMITONES} semitone via rubberband (faktor ${PITCH_FACTOR}, tempo tetap)"
else
  PITCH_CHAIN="asetrate=48000*${PITCH_FACTOR},aresample=48000,atempo=${TEMPO_FACTOR}"
  log "rubberband tidak ada, pitch +${PITCH_SEMITONES} via asetrate+atempo (faktor ${PITCH_FACTOR})"
fi
python3 --version; ffmpeg -version | head -1

# --- 2. Ambil sumber: file lokal (tes) atau unduh Drive -----------------------
SRC="$WORK_DIR/source.bin"
if [ -n "${SRC_FILE:-}" ]; then
  [ -s "$SRC_FILE" ] || die "SRC_FILE tidak ditemukan/kosong: $SRC_FILE"
  cp "$SRC_FILE" "$SRC"
  log "Sumber lokal: $SRC_FILE"
else
  log "Unduh Drive id=$DRIVE_FILE_ID (uc?export=download)..."
  curl -L --fail --retry 3 --retry-delay 5 -o "$SRC" \
    "https://drive.google.com/uc?export=download&id=${DRIVE_FILE_ID}&confirm=t" \
    || log "curl uc gagal, coba host usercontent..."
  if ! is_audio "$SRC"; then
    curl -L --fail --retry 3 --retry-delay 5 -o "$SRC" \
      "https://drive.usercontent.google.com/download?id=${DRIVE_FILE_ID}&export=download&confirm=t" \
      || log "curl usercontent gagal, coba gdown..."
  fi
  if ! is_audio "$SRC"; then
    # Fallback terbukti dari script cover sebelumnya: gdown resmi, versi dipin,
    # hanya diinstall kalau dua cara curl di atas gagal.
    VENV_DIR="$WORK_DIR/.venv-gdown"
    [ -x "$VENV_DIR/bin/python" ] || python3 -m venv "$VENV_DIR"
    "$VENV_DIR/bin/python" -m pip install -q "gdown==5.2.0"
    "$VENV_DIR/bin/python" -m gdown "$DRIVE_FILE_ID" -O "$SRC" --fuzzy || true
  fi
fi
is_audio "$SRC" \
  || die "file Drive bukan audio / tidak bisa diakses publik. Cek sharing link Drive (siapa saja yang punya link)."
SRC_DUR="$(dur "$SRC")"
log "Sumber OK: $(du -h "$SRC" | cut -f1), durasi ${SRC_DUR} dtk"

# --- 3. Pitch naik + mastering bening bersih lembut (loudnorm 2-pass) --------
# Bening bersih lembut: buang rumble <35 Hz, presence vokal +1.5 dB di 3.5 kHz
# biar artikulasi menonjol, treble lembut +1 dB, lalu loudnorm -14 LUFS/TP -1.5.
PRE_CHAIN="aresample=48000,${PITCH_CHAIN},highpass=f=35,equalizer=f=3500:width_type=o:width=1:g=1.5,treble=g=1:f=9000"
PITCHED="$WORK_DIR/pitched.wav"
log "Pitch +${PITCH_SEMITONES} + EQ lembut -> $PITCHED"
ffmpeg -hide_banner -nostdin -y -v error -i "$SRC" -vn -map_metadata -1 \
  -af "$PRE_CHAIN" -ac 2 -ar 48000 -c:a pcm_s16le "$PITCHED"
[ -s "$PITCHED" ] || die "$PITCHED tidak terbentuk"

log "Loudnorm pass 1: ukur..."
MEASURE_JSON="$WORK_DIR/loudnorm-measure.json"
ffmpeg -hide_banner -nostdin -i "$PITCHED" \
  -af "loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json" -f null - 2>"$WORK_DIR/measure.log"
python3 - "$WORK_DIR/measure.log" "$MEASURE_JSON" <<'PY'
import json, re, sys
text = open(sys.argv[1], encoding="utf-8", errors="replace").read()
blocks = re.findall(r"\{[^{}]*\"input_i\"[^{}]*\}", text, re.S)
if not blocks:
    sys.exit("hasil ukur loudnorm tidak ditemukan di log")
data = json.loads(blocks[-1])
json.dump(data, open(sys.argv[2], "w"))
print("[mastering-pitch] terukur:", data)
PY
read -r M_I M_TP M_LRA M_THRESH M_OFFSET <<<"$(python3 -c "
import json
d = json.load(open('$MEASURE_JSON'))
print(d['input_i'], d['input_tp'], d['input_lra'], d['input_thresh'], d['target_offset'])
")"

MASTER_WAV="$WORK_DIR/master.wav"
log "Loudnorm pass 2: terapkan -14 LUFS / TP -1.5 (linear bila bisa)..."
ffmpeg -hide_banner -nostdin -y -v error -i "$PITCHED" \
  -af "loudnorm=I=-14:TP=-1.5:LRA=11:measured_I=${M_I}:measured_TP=${M_TP}:measured_LRA=${M_LRA}:measured_thresh=${M_THRESH}:offset=${M_OFFSET}:linear=true,aresample=48000" \
  -ac 2 -ar 48000 -c:a pcm_s16le "$MASTER_WAV"
[ -s "$MASTER_WAV" ] || die "$MASTER_WAV tidak terbentuk"

MP3="$OUTPUT_DIR/${BASENAME}.mp3"
ffmpeg -hide_banner -nostdin -y -v error -i "$MASTER_WAV" \
  -map_metadata -1 -c:a libmp3lame -b:a 320k -ar 48000 "$MP3"
[ -s "$MP3" ] || die "$MP3 tidak terbentuk"

# --- 4. QC: durasi sama, loudness/peak terukur, checksum ----------------------
MP3_DUR="$(dur "$MP3")"
awk -v a="$SRC_DUR" -v b="$MP3_DUR" 'BEGIN{d=a-b; if(d<0)d=-d; exit !(d<2)}' \
  || die "durasi hasil ${MP3_DUR} dtk beda jauh dari sumber ${SRC_DUR} dtk (tempo berubah?)"
QC="$OUTPUT_DIR/qc-${BASENAME}.txt"
{
  echo "Negoro Angin pitch +${PITCH_SEMITONES} semitone + mastering bening bersih lembut"
  echo "sumber_drive_id=${DRIVE_FILE_ID} durasi_sumber=${SRC_DUR} durasi_hasil=${MP3_DUR}"
  echo "target_loudnorm=-14 LUFS TP=-1.5 dBTP"
  ffmpeg -hide_banner -nostdin -i "$MP3" \
    -af "loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json" -f null - 2>&1 \
    | sed -n '/{/,/}/p'
  ffmpeg -hide_banner -nostdin -i "$MP3" -af volumedetect -f null - 2>&1 \
    | grep -E "mean_volume|max_volume" || true
} > "$QC"
cat "$QC"
( cd "$OUTPUT_DIR" && sha256sum "${BASENAME}.mp3" "qc-${BASENAME}.txt" \
    > "SHA256SUMS-${BASENAME}.txt" )

# --- 5. Bungkus MP3 -> MP4 agar artifact workflow (output/**/*.mp4) menyimpan --
MP4="$OUTPUT_DIR/${BASENAME}.mp4"
TMP_MP4="$(mktemp --suffix=.mp4)"; TMP_ZIP="$(mktemp --suffix=.zip)"
trap 'rm -f "$TMP_MP4" "$TMP_ZIP"' EXIT
log "Bungkus MP3 -> $MP4 (artifact workflow hanya *.mp4)"
if [ -s thumbnail.jpg ]; then
  ffmpeg -hide_banner -nostdin -y -v error -loop 1 -framerate 1 \
    -i thumbnail.jpg -i "$MP3" \
    -vf "scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2,format=yuv420p" \
    -c:v libx264 -preset veryfast -tune stillimage -r 1 \
    -c:a aac -b:a 256k -ar 48000 -shortest -movflags +faststart "$TMP_MP4"
else
  ffmpeg -hide_banner -nostdin -y -v error -f lavfi \
    -i color=c=0x1a1033:s=1280x720:r=1 -i "$MP3" \
    -c:v libx264 -preset veryfast -tune stillimage -pix_fmt yuv420p -r 1 \
    -c:a aac -b:a 256k -ar 48000 -shortest -movflags +faststart "$TMP_MP4"
fi
python3 - "$TMP_ZIP" "$OUTPUT_DIR" "$BASENAME" <<'PY'
import os, sys, zipfile
zip_path, out_dir, base = sys.argv[1], sys.argv[2], sys.argv[3]
names = [f"{base}.mp3", f"qc-{base}.txt", f"SHA256SUMS-{base}.txt"]
with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
    for name in names:
        path = os.path.join(out_dir, name)
        if os.path.isfile(path) and os.path.getsize(path) > 0:
            z.write(path, name)
            print(f"[mastering-pitch] ZIP ekor MP4 += {name}")
PY
cat "$TMP_MP4" "$TMP_ZIP" > "$MP4"
[ -s "$MP4" ] || die "$MP4 tidak terbentuk"
# Artifact harus benar-benar memuat MP4 hasil; gagal terlihat bila tidak ada.
ls "$OUTPUT_DIR"/*.mp4 >/dev/null 2>&1 || die "tidak ada MP4 di $OUTPUT_DIR untuk artifact"
log "$MP4 siap; ekstrak MP3 asli: unzip $MP4"
ls -lh "$OUTPUT_DIR"
