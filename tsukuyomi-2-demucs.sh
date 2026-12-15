#!/usr/bin/env bash
# tsukuyomi-2-demucs.sh — Uji Tsukuyomi-chan RVC, tahap 2: pisah vokal/instrumental.
# Pipeline: unduh audio full album dari Google Drive -> potong 0-252 detik
#           (Negoro Angin) -> Demucs (CPU) -> output/vokal.wav + output/instrumental.wav
#           -> cek durasi.
# Target: GitHub Actions, repo anwarhuda5758-collab/giants-render; workflow Render
# menjalankan skrip .sh ini dan meng-upload isi output/ sebagai artifact.
# Skrip ini TIDAK dispatch/push apa pun.
# Tanpa secret/token: file Drive harus bisa diakses publik ("siapa saja yang punya link").
#
# Env opsional:
#   DRIVE_FILE_ID=1CXUXjue5jGEhoftcG8s6UJxGJdxf92Ls  START_SEC=0  DURATION_SEC=252
#   MODEL=htdemucs  OUTPUT_DIR=output
set -euo pipefail

DRIVE_FILE_ID="${DRIVE_FILE_ID:-1CXUXjue5jGEhoftcG8s6UJxGJdxf92Ls}"
START_SEC="${START_SEC:-0}"
DURATION_SEC="${DURATION_SEC:-252}"
MODEL="${MODEL:-htdemucs}"          # htdemucs_ft lebih bagus tapi ~4x lebih lama di CPU
OUTPUT_DIR="${OUTPUT_DIR:-output}"
WORK_DIR="${WORK_DIR:-work-tsukuyomi-2}"
VENV_DIR="${VENV_DIR:-.venv-demucs}"

# Matikan telemetri pihak ketiga, cache model di folder kerja (runner ephemeral).
export PIP_DISABLE_PIP_VERSION_CHECK=1 PYTHONNOUSERSITE=1
export HF_HUB_DISABLE_TELEMETRY=1 DO_NOT_TRACK=1
export TORCH_HOME="${PWD}/${WORK_DIR}/torch-cache"
export OMP_NUM_THREADS="${OMP_NUM_THREADS:-$(nproc 2>/dev/null || echo 4)}"

mkdir -p "$OUTPUT_DIR" "$WORK_DIR"
log() { echo "[tsukuyomi-2] $*"; }
die() { echo "[tsukuyomi-2] ERROR: $*" >&2; exit 1; }
dur() { ffprobe -v error -show_entries format=duration -of csv=p=0 "$1"; }
is_audio() {
  ffprobe -v error -select_streams a -show_entries stream=codec_type -of csv=p=0 "$1" 2>/dev/null | grep -q audio
}

# --- 1. Prasyarat: python3 + ffmpeg -------------------------------------------
command -v python3 >/dev/null || die "python3 tidak ada (workflow: actions/setup-python 3.11/3.12)"
if ! command -v ffmpeg >/dev/null || ! command -v ffprobe >/dev/null; then
  log "ffmpeg belum ada, install via apt..."
  SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"
  $SUDO apt-get update -qq && $SUDO apt-get install -y -qq ffmpeg
fi
python3 --version; ffmpeg -version | head -1

# --- 2. Venv + gdown (fallback download Drive) --------------------------------
if [ ! -x "$VENV_DIR/bin/python" ]; then python3 -m venv "$VENV_DIR"; fi
PY="$VENV_DIR/bin/python"
"$PY" -m pip install -q --upgrade pip
"$PY" -m pip install -q "gdown==5.2.0"   # resmi wkentaro/gdown, MIT; hanya fallback

# --- 3. Unduh audio full album dari Google Drive -------------------------------
SRC="$WORK_DIR/source.bin"
log "Unduh Drive id=$DRIVE_FILE_ID (uc?export=download)..."
curl -L --fail --retry 3 --retry-delay 5 -o "$SRC" \
  "https://drive.google.com/uc?export=download&id=${DRIVE_FILE_ID}&confirm=t" \
  || log "curl gagal, coba gdown..."
# Kalau hasil curl halaman HTML (konfirmasi virus-scan file besar) / bukan audio,
# unduh ulang via gdown.
if ! is_audio "$SRC"; then
  log "Hasil curl bukan audio, unduh ulang via gdown..."
  "$PY" -m gdown "$DRIVE_FILE_ID" -O "$SRC" --fuzzy
fi
is_audio "$SRC" \
  || die "file Drive bukan audio / tidak bisa diakses publik. Cek sharing link Drive."
log "Sumber OK: $(du -h "$SRC" | cut -f1), durasi $(dur "$SRC") dtk"

# --- 4. Potong 0-252 detik (Negoro Angin) --------------------------------------
CUT="$WORK_DIR/negoro-angin.wav"
log "Potong ${START_SEC}-$((START_SEC + DURATION_SEC)) dtk -> $CUT"
ffmpeg -y -v error -i "$SRC" -ss "$START_SEC" -t "$DURATION_SEC" \
  -vn -map_metadata -1 -ac 2 -ar 44100 -c:a pcm_s16le "$CUT"
CUT_DUR="$(dur "$CUT")"
log "Hasil potong: ${CUT_DUR} dtk"
awk -v d="$CUT_DUR" -v want="$DURATION_SEC" 'BEGIN{exit !(d > want-2 && d < want+2)}' \
  || die "durasi potongan ${CUT_DUR} dtk tidak sesuai target ${DURATION_SEC} dtk (sumber mungkin lebih pendek)"

# --- 5. Install Demucs (pip, CPU, versi dipin) ---------------------------------
# torch 2.5.1: torch>=2.6 mengubah default torch.load weights_only=True dan
# mematahkan checkpoint Demucs 4.0.1. Index CPU menghindari wheel CUDA raksasa.
log "Install torch CPU + demucs==4.0.1 (bisa beberapa menit)..."
"$PY" -m pip install -q "torch==2.5.1" "torchaudio==2.5.1" \
  --index-url https://download.pytorch.org/whl/cpu
"$PY" -m pip install -q "demucs==4.0.1"
"$PY" -c "import torch, demucs; print('torch', torch.__version__, '| demucs OK')"

# --- 6. Pisah vokal / instrumental ---------------------------------------------
# --two-stems=vocals => vocals.wav + no_vocals.wav (instrumental), WAV PCM
# (tanpa --mp3) agar tahap RVC berikutnya dapat audio lossless.
# Model htdemucs terunduh sekali dari dl.fbaipublicfiles.com (Meta) ke TORCH_HOME.
log "Demucs model=$MODEL (CPU, lagu ${DURATION_SEC} dtk: perkirakan belasan menit)..."
"$PY" -m demucs --two-stems=vocals -n "$MODEL" -d cpu \
  -o "$WORK_DIR/separated" "$CUT"

STEM_DIR="$WORK_DIR/separated/$MODEL/negoro-angin"
[ -s "$STEM_DIR/vocals.wav" ]    || die "vocals.wav tidak ditemukan/kosong di $STEM_DIR"
[ -s "$STEM_DIR/no_vocals.wav" ] || die "no_vocals.wav tidak ditemukan/kosong di $STEM_DIR"
cp "$STEM_DIR/vocals.wav"    "$OUTPUT_DIR/vokal.wav"
cp "$STEM_DIR/no_vocals.wav" "$OUTPUT_DIR/instrumental.wav"

# --- 7. Cek durasi + checksum ---------------------------------------------------
for f in "$OUTPUT_DIR/vokal.wav" "$OUTPUT_DIR/instrumental.wav"; do
  d="$(dur "$f")"
  log "OK $f — ${d} dtk, $(du -h "$f" | cut -f1)"
  awk -v d="$d" -v want="$DURATION_SEC" 'BEGIN{exit !(d > want-2 && d < want+2)}' \
    || die "durasi $f ${d} dtk tidak sesuai target ${DURATION_SEC} dtk"
done
(cd "$OUTPUT_DIR" && sha256sum vokal.wav instrumental.wav > SHA256SUMS.txt)
log "Selesai. Isi $OUTPUT_DIR:"; ls -lh "$OUTPUT_DIR"
