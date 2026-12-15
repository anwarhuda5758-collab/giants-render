#!/usr/bin/env bash
# =============================================================================
# tsukuyomi-3-inferensi.sh — Tugas 3 tim uji Tsukuyomi-chan RVC.
# Pipeline: install RVC resmi (CPU) -> unduh model Tsukuyomi-chan dari
#           MODEL_URL -> inferensi/convert vokal -> campur instrumental
#           -> mastering bening/bersih/lembut, loudnorm -14 LUFS TP -1.5
#           -> QC (durasi, loudness, true-peak, anti-bisu/clipping).
# Hasil:    output/cover-negoro-angin-tsukuyomi.mp3
#           + output/vokal-tsukuyomi.wav, output/qc-tsukuyomi.txt,
#             output/SHA256SUMS-tsukuyomi.txt
#
# Target: GitHub Actions (ubuntu-24.04, CPU, Python 3.12). Skrip ini TIDAK
# dispatch/push/upload apa pun; workflow yang memanggil + upload artifact.
# Contoh step workflow:
#   jobs:
#     tsukuyomi:
#       runs-on: ubuntu-24.04
#       timeout-minutes: 120
#       steps:
#         - uses: actions/checkout@v4
#         # (step tugas 1-2: siapkan output/vokal.wav + output/instrumental.wav)
#         - run: bash tsukuyomi-3-inferensi.sh
#           env:
#             MODEL_URL: ${{ vars.TSUKUYOMI_MODEL_URL }}  # .pth atau .zip
#         - uses: actions/upload-artifact@v4
#           if: always()
#           with: { name: cover-tsukuyomi, path: output/ }
#
# KEAMANAN (ikuti pola vocalset-2):
#   - RVC-Project/Retrieval-based-Voice-Conversion-WebUI lisensi MIT, commit
#     DIPIN di bawah (sama dengan vocalset-2-training-rvc.sh). Clone repo ini
#     ditandai execution-risk -> hanya di runner GitHub Actions terisolasi,
#     TANPA secret/token apa pun di job ini.
#   - File .pth model bisa membawa kode saat dimuat (pickle). MODEL_URL harus
#     dari sumber resmi/terverifikasi hasil tugas 1, bukan mirror tak dikenal.
#     Skrip ini hanya mengambil .pth/.index dari zip model; skrip sisipan
#     (.bat/.py/.sh) di dalam zip TIDAK pernah diekstrak/dijalankan.
#   - MODEL_URL tidak dicetak ke log (bisa berupa signed URL).
#   - Lisensi/ketentuan pakai suara Tsukuyomi-chan mengikuti hasil tugas 1;
#     jangan upload/monetisasi sebelum ketentuan itu jelas.
#
# ENV WAJIB:
#   MODEL_URL=https://.../tsukuyomi-chan.pth   (atau .zip berisi .pth+.index)
# ENV OPSIONAL:
#   MODEL_INDEX_URL=https://.../x.index   index terpisah (kalau tidak di zip)
#   MODEL_SHA256=<hex>                    verifikasi unduhan model (disarankan)
#   MODEL_PTH=path/lokal.pth              alternatif lokal, MODEL_URL boleh kosong
#   VOCAL_IN=output/vokal.wav             vokal hasil Demucs (default ini)
#   INST_IN=output/instrumental.wav       instrumental (default ini; fallback
#                                         autodetect output/*-instrumental.mp3)
#   OUTPUT_FILE=output/cover-negoro-angin-tsukuyomi.mp3
#   F0_UP_KEY=0        transpose semitone: wanita->wanita 0; pria->wanita +12
#   INDEX_RATE=0.66    0..1 (0 = tanpa index)   PROTECT=0.33
#   F0_METHOD=rmvpe    rmvpe (bagus, lambat CPU) | pm (cepat) | harvest
#   CHUNK_SEC=30       potong vokal per 30 dtk utk inferensi CPU (0=sekali jalan)
#   TARGET_LUFS=-14    TRUE_PEAK=-1.5    BITRATE=320k
#   VOCAL_GAIN_DB=2    INST_GAIN_DB=-1.5  VOCAL_ECHO=1   (diteruskan ke mastering)
#   EXPECTED_DURATION_SEC=   isi (mis. 252) utk QC durasi ketat; kosong =
#                            bandingkan dgn durasi stem terpanjang
#   WORK_DIR=work-tsukuyomi-3   SKIP_APT=0   MASTERING_SCRIPT=path/manual-cover-3...
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RVC_COMMIT="${RVC_COMMIT:-81eed5e8f68b6bed1789f682fe78cdd324495afc}"
HF_REVISION="${HF_REVISION:-e6d0c1a17da07c33557852f9dfa2bd44cc75737d}"
MODEL_URL="${MODEL_URL:-}"
MODEL_INDEX_URL="${MODEL_INDEX_URL:-}"
MODEL_SHA256="${MODEL_SHA256:-}"
MODEL_PTH="${MODEL_PTH:-}"
VOCAL_IN="${VOCAL_IN:-output/vokal.wav}"
INST_IN="${INST_IN:-output/instrumental.wav}"
OUTPUT_FILE="${OUTPUT_FILE:-output/cover-negoro-angin-tsukuyomi.mp3}"
WORK_DIR="${WORK_DIR:-work-tsukuyomi-3}"
F0_UP_KEY="${F0_UP_KEY:-0}"
INDEX_RATE="${INDEX_RATE:-0.66}"
PROTECT="${PROTECT:-0.33}"
F0_METHOD="${F0_METHOD:-rmvpe}"
FILTER_RADIUS="${FILTER_RADIUS:-3}"
RMS_MIX_RATE="${RMS_MIX_RATE:-0.25}"
CHUNK_SEC="${CHUNK_SEC:-30}"
TARGET_LUFS="${TARGET_LUFS:--14}"
TRUE_PEAK="${TRUE_PEAK:--1.5}"
BITRATE="${BITRATE:-320k}"
EXPECTED_DURATION_SEC="${EXPECTED_DURATION_SEC:-}"

export PIP_DISABLE_PIP_VERSION_CHECK=1 PYTHONNOUSERSITE=1
export HF_HUB_DISABLE_TELEMETRY=1 DO_NOT_TRACK=1 TOKENIZERS_PARALLELISM=false
log() { echo "[tsukuyomi-3] $*"; }
die() { echo "[tsukuyomi-3] ERROR: $*" >&2; exit 1; }
dur() { ffprobe -v error -show_entries format=duration -of csv=p=0 "$1"; }
abspath() { python3 -c 'import os,sys; print(os.path.abspath(sys.argv[1]))' "$1"; }

# --- 0. Validasi dulu (gagal cepat, sebelum install berat) -------------------
command -v python3 >/dev/null || die "python3 tidak ada (workflow: actions/setup-python 3.12)"
# ffmpeg/curl/git dicek setelah langkah apt (apt yang menginstall ffmpeg).
[ -n "$MODEL_URL" ] || [ -n "$MODEL_PTH" ] \
  || die "MODEL_URL kosong: isi URL model Tsukuyomi-chan (.pth/.zip) dari tugas 1, atau MODEL_PTH lokal"
[ -z "$MODEL_PTH" ] || [ -f "$MODEL_PTH" ] || die "MODEL_PTH tidak ditemukan: $MODEL_PTH"

# Vokal: default output/vokal.wav; fallback stem Demucs tugas sebelumnya.
if [ ! -f "$VOCAL_IN" ]; then
  for cand in output/vokal.mp3 output/01-negoro-angin-vocals.mp3 output/vocals.wav output/vocals.mp3; do
    if [ -f "$cand" ]; then VOCAL_IN="$cand"; break; fi
  done
fi
[ -f "$VOCAL_IN" ] || die "vokal tidak ditemukan: $VOCAL_IN (set VOCAL_IN; hasil Demucs tugas 2 harus sudah ada)"
# Instrumental: default output/instrumental.wav; fallback stem Demucs.
if [ ! -f "$INST_IN" ]; then
  for cand in output/instrumental.mp3 output/01-negoro-angin-instrumental.mp3 \
              output/no_vocals.wav output/no_vocals.mp3; do
    if [ -f "$cand" ]; then INST_IN="$cand"; break; fi
  done
fi
[ -f "$INST_IN" ] || die "instrumental tidak ditemukan: $INST_IN (set INST_IN; hasil Demucs tugas 2 harus sudah ada)"

OUTPUT_DIR="$(dirname "$OUTPUT_FILE")"
mkdir -p "$OUTPUT_DIR" "$WORK_DIR/model"
VOCAL_IN="$(abspath "$VOCAL_IN")"; INST_IN="$(abspath "$INST_IN")"
OUTPUT_FILE="$(abspath "$OUTPUT_FILE")"; OUTPUT_DIR="$(dirname "$OUTPUT_FILE")"
WORK_DIR="$(abspath "$WORK_DIR")"
log "Vokal: $VOCAL_IN | instrumental: $INST_IN"
log "Target: $OUTPUT_FILE | loudnorm ${TARGET_LUFS} LUFS TP ${TRUE_PEAK} | f0_up_key=$F0_UP_KEY index_rate=$INDEX_RATE protect=$PROTECT $F0_METHOD"

# --- 1. Dependensi sistem + Python 3.12 venv ---------------------------------
# requirments_cpu_py312.txt upstream (ejaan memang begitu) butuh Python 3.12.
if [ "${SKIP_APT:-0}" != "1" ] && command -v apt-get >/dev/null; then
  SUDO=""; [ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null && SUDO="sudo"
  log "Langkah 1/5 apt: ffmpeg unzip libsndfile1 libportaudio2 python3.12-venv..."
  $SUDO apt-get update -qq
  $SUDO apt-get install -y -qq ffmpeg unzip libsndfile1 libportaudio2 python3.12-venv >/dev/null
fi
PYTHON_BIN="${PYTHON_BIN:-}"
if [ -z "$PYTHON_BIN" ]; then
  if command -v python3.12 >/dev/null; then PYTHON_BIN="python3.12"; else PYTHON_BIN="python3"; fi
fi
PY_VER="$("$PYTHON_BIN" -c 'import sys; print("%d.%d" % sys.version_info[:2])')"
[ "$PY_VER" = "3.12" ] || die "butuh Python 3.12 untuk requirements CPU RVC, ketemu $PY_VER ($PYTHON_BIN); workflow: actions/setup-python 3.12"
for tool in ffmpeg ffprobe curl git; do
  command -v "$tool" >/dev/null || die "$tool tidak ada (apt gagal / SKIP_APT=1 tapi tool belum terinstall)"
done
VOCAL_DUR="$(dur "$VOCAL_IN")"; INST_DUR="$(dur "$INST_IN")"
log "Durasi stem: vokal ${VOCAL_DUR} dtk, instrumental ${INST_DUR} dtk"
NPROC="$(nproc 2>/dev/null || echo 4)"
export OMP_NUM_THREADS="$NPROC" MKL_NUM_THREADS="$NPROC" MALLOC_ARENA_MAX=2
log "Python $PY_VER, CPU=$NPROC"
df -h . | tail -1; free -h 2>/dev/null | head -2 || true

VENV_DIR="$WORK_DIR/.venv-rvc"
[ -x "$VENV_DIR/bin/python" ] || "$PYTHON_BIN" -m venv "$VENV_DIR"
PY="$VENV_DIR/bin/python"
"$PY" -m pip install -q --upgrade pip setuptools wheel

# --- 2. Clone RVC resmi (commit dipin, tanpa submodule) + dependensi CPU -----
RVC_DIR="$WORK_DIR/rvc"
log "Langkah 2/5 clone RVC-Project @ $RVC_COMMIT..."
if [ ! -d "$RVC_DIR/.git" ]; then
  git init -q "$RVC_DIR"
  git -C "$RVC_DIR" remote add origin https://github.com/RVC-Project/Retrieval-based-Voice-Conversion-WebUI.git
  git -C "$RVC_DIR" fetch -q --depth 1 origin "$RVC_COMMIT"
  git -C "$RVC_DIR" checkout -q FETCH_HEAD
fi
[ "$(git -C "$RVC_DIR" rev-parse HEAD)" = "$RVC_COMMIT" ] \
  || die "commit RVC tidak cocok dengan pin $RVC_COMMIT, berhenti"
# Requirements CPU, tapi index mirror upstream diganti sumber resmi
# (pola sama seperti vocalset-2-training-rvc.sh).
grep -vE '^--(extra-)?index-url' "$RVC_DIR/requirments_cpu_py312.txt" > "$WORK_DIR/req-cpu.txt"
"$PY" -m pip install -q -r "$WORK_DIR/req-cpu.txt" \
  --index-url https://pypi.org/simple \
  --extra-index-url https://download.pytorch.org/whl/cpu
"$PY" -m pip install -q "huggingface_hub>=0.24" "soundfile"
"$PY" -c "import torch; print('[tsukuyomi-3] torch', torch.__version__, 'cuda?', torch.cuda.is_available())"

# Bobot pendukung inferensi: HuBERT + RMVPE dari repo resmi lj1995 (revisi dipin).
mkdir -p "$RVC_DIR/assets/weights" "$RVC_DIR/assets/indices" "$RVC_DIR/assets/rmvpe" "$RVC_DIR/logs"
HF_BIN="$VENV_DIR/bin/hf"; [ -x "$HF_BIN" ] || HF_BIN="$VENV_DIR/bin/huggingface-cli"
if [ ! -s "$RVC_DIR/assets/hubert_base/pytorch_model.bin" ]; then
  "$HF_BIN" download lj1995/VoiceConversionWebUI --revision "$HF_REVISION" \
    --include "hubert_base/*" --local-dir "$RVC_DIR/assets" >/dev/null
fi
if [ ! -s "$RVC_DIR/assets/rmvpe/rmvpe.pt" ]; then
  "$HF_BIN" download lj1995/VoiceConversionWebUI rmvpe.pt --revision "$HF_REVISION" \
    --local-dir "$RVC_DIR/assets/rmvpe" >/dev/null
fi
[ -s "$RVC_DIR/assets/hubert_base/pytorch_model.bin" ] || die "hubert_base/pytorch_model.bin hilang"
[ -s "$RVC_DIR/assets/rmvpe/rmvpe.pt" ] || die "assets/rmvpe/rmvpe.pt hilang"
log "RVC + HuBERT + RMVPE siap."

# --- 3. Unduh model Tsukuyomi-chan dari MODEL_URL (.pth langsung / .zip) -----
log "Langkah 3/5 model Tsukuyomi-chan..."
MODEL_DIR="$WORK_DIR/model"
rm -f "$MODEL_DIR"/*.pth "$MODEL_DIR"/*.index  # jangan sampai model lama kepilih
if [ -n "$MODEL_PTH" ]; then
  cp "$(abspath "$MODEL_PTH")" "$MODEL_DIR/model-download.bin"
else
  # URL tidak dicetak: bisa signed/bertoken.
  curl -L --fail --retry 3 --retry-delay 5 -o "$MODEL_DIR/model-download.bin" "$MODEL_URL" \
    || die "unduh MODEL_URL gagal (cek URL dari tugas 1 masih hidup / tidak butuh login)"
fi
if [ -n "$MODEL_SHA256" ]; then
  echo "$MODEL_SHA256  $MODEL_DIR/model-download.bin" | sha256sum -c - \
    || die "MODEL_SHA256 tidak cocok, unduhan model ditolak"
fi
# Deteksi zip vs .pth, ekstrak HANYA .pth/.index (anti path-traversal,
# skrip sisipan dalam zip tidak pernah diekstrak). Pilih .pth terbesar
# (model utama) dan .index terbesar (added_*.index biasanya yang dipakai).
"$PY" - "$MODEL_DIR" <<'PY'
import os, sys, zipfile
model_dir = sys.argv[1]
src = os.path.join(model_dir, "model-download.bin")
size = os.path.getsize(src)
if size < 1_000_000:
    sys.exit(f"file model cuma {size} byte, kemungkinan halaman error/login, bukan .pth")
if zipfile.is_zipfile(src):
    picked = []
    with zipfile.ZipFile(src) as z:
        for info in z.infolist():
            name = os.path.basename(info.filename)
            if info.is_dir() or not name.lower().endswith((".pth", ".index")):
                continue
            dst = os.path.join(model_dir, name)
            with z.open(info) as f, open(dst, "wb") as out:
                out.write(f.read())
            picked.append(dst)
    if not any(p.lower().endswith(".pth") for p in picked):
        sys.exit("zip model tidak berisi .pth")
    print("[tsukuyomi-3] zip model: diambil", [os.path.basename(p) for p in picked])
else:
    head = open(src, "rb").read(64).lstrip().lower()
    if head.startswith((b"<!doctype", b"<html")):
        sys.exit("unduhan model berupa HTML (login/error), bukan .pth")
    os.replace(src, os.path.join(model_dir, "tsukuyomi-chan.pth"))
PY
# .pth terbesar = model utama; samakan nama ASCII sederhana utk assets/weights.
PTH_SRC="$(find "$MODEL_DIR" -maxdepth 1 -iname '*.pth' -printf '%s %p\n' | sort -nr | head -1 | cut -d' ' -f2-)"
[ -n "$PTH_SRC" ] && [ -s "$PTH_SRC" ] || die "tidak ada .pth valid di $MODEL_DIR"
cp "$PTH_SRC" "$RVC_DIR/assets/weights/tsukuyomi-chan.pth"
INDEX_FILE=""
if [ -n "$MODEL_INDEX_URL" ]; then
  curl -L --fail --retry 3 --retry-delay 5 -o "$MODEL_DIR/tsukuyomi-chan.index" "$MODEL_INDEX_URL" \
    || die "unduh MODEL_INDEX_URL gagal"
  INDEX_FILE="$MODEL_DIR/tsukuyomi-chan.index"
else
  INDEX_FILE="$(find "$MODEL_DIR" -maxdepth 1 -iname '*.index' -printf '%s %p\n' | sort -nr | head -1 | cut -d' ' -f2- || true)"
fi
if [ -z "$INDEX_FILE" ] || [ ! -s "$INDEX_FILE" ]; then
  log "PERINGATAN: tidak ada .index, lanjut tanpa index (INDEX_RATE=0)"
  INDEX_FILE=""; INDEX_RATE=0
fi
log "Model: $(basename "$PTH_SRC") $(du -h "$PTH_SRC" | cut -f1) | index: ${INDEX_FILE:-tidak ada}"

# --- 4. Inferensi RVC CPU: potong -> convert -> sambung ----------------------
log "Langkah 4/5 inferensi RVC CPU (chunk ${CHUNK_SEC} dtk)..."
CHUNK_DIR="$WORK_DIR/chunks"; mkdir -p "$CHUNK_DIR"; rm -f "$CHUNK_DIR"/*.wav
VOCAL_NORM="$WORK_DIR/vokal-norm.wav"
ffmpeg -y -v error -i "$VOCAL_IN" -ac 1 -ar 48000 -c:a pcm_s16le "$VOCAL_NORM"
if [ "$CHUNK_SEC" -gt 0 ]; then
  ffmpeg -y -v error -i "$VOCAL_NORM" -f segment -segment_time "$CHUNK_SEC" \
    -c:a pcm_s16le "$CHUNK_DIR/in-%03d.wav"
  # Potongan terakhir <1,5 dtk bisa bikin RMVPE/HuBERT gagal: gabung ke sebelumnya.
  mapfile -t CHUNKS < <(ls "$CHUNK_DIR"/in-*.wav)
  if [ "${#CHUNKS[@]}" -gt 1 ]; then
    LAST="${CHUNKS[-1]}"; PREV="${CHUNKS[-2]}"
    if awk -v d="$(dur "$LAST")" 'BEGIN{exit !(d<1.5)}'; then
      printf "file '%s'\nfile '%s'\n" "$PREV" "$LAST" > "$WORK_DIR/merge-last.txt"
      ffmpeg -y -v error -f concat -safe 0 -i "$WORK_DIR/merge-last.txt" -c:a pcm_s16le "$WORK_DIR/merged.wav"
      mv "$WORK_DIR/merged.wav" "$PREV"; rm -f "$LAST"
      log "Potongan terakhir terlalu pendek, digabung ke potongan sebelumnya."
    fi
  fi
else
  cp "$VOCAL_NORM" "$CHUNK_DIR/in-000.wav"
fi
log "Potongan vokal: $(ls "$CHUNK_DIR"/in-*.wav | wc -l)"

# Inferensi lewat API resmi repo (infer.modules.vc.modules.VC), bukan WebUI.
# Env *_root/hubert_path meniru yang diset infer-web.py upstream.
RVC_DIR="$RVC_DIR" CHUNK_DIR="$CHUNK_DIR" INDEX_FILE="$INDEX_FILE" \
F0_UP_KEY="$F0_UP_KEY" INDEX_RATE="$INDEX_RATE" PROTECT="$PROTECT" \
F0_METHOD="$F0_METHOD" FILTER_RADIUS="$FILTER_RADIUS" RMS_MIX_RATE="$RMS_MIX_RATE" \
"$PY" - <<'PY'
import glob, inspect, os, sys, wave

rvc_dir = os.environ["RVC_DIR"]
os.chdir(rvc_dir)
sys.path.insert(0, rvc_dir)
sys.argv = [sys.argv[0]]  # Config() upstream mem-parse argv; jaga tetap bersih
os.environ["weight_root"] = os.path.join(rvc_dir, "assets/weights")
os.environ["weight_uvr5_root"] = os.path.join(rvc_dir, "assets/uvr5_weights")
os.environ["index_root"] = os.path.join(rvc_dir, "logs")
os.environ["outside_index_root"] = os.path.join(rvc_dir, "assets/indices")
os.environ["rmvpe_root"] = os.path.join(rvc_dir, "assets/rmvpe")
os.environ["hubert_path"] = os.path.join(rvc_dir, "assets/hubert_base")

import numpy as np
from configs.config import Config
from infer.modules.vc.modules import VC

config = Config()
config.device = "cpu"
config.is_half = False  # CPU wajib fp32
vc = VC(config)
vc.get_vc("tsukuyomi-chan.pth")  # dari assets/weights/

index_file = os.environ.get("INDEX_FILE") or ""
params = {
    "sid": 0,
    "f0_up_key": int(os.environ["F0_UP_KEY"]),
    "f0_file": None,
    "f0_method": os.environ["F0_METHOD"],
    "file_index": index_file,
    "file_index2": "",
    "index_rate": float(os.environ["INDEX_RATE"]),
    "filter_radius": int(os.environ["FILTER_RADIUS"]),
    "resample_sr": 0,
    "rms_mix_rate": float(os.environ["RMS_MIX_RATE"]),
    "protect": float(os.environ["PROTECT"]),
}
accepted = set(inspect.signature(vc.vc_single).parameters)

def write_wav(path, sr, audio):
    audio = np.asarray(audio)
    if audio.ndim > 1:
        audio = audio[:, 0]
    if np.issubdtype(audio.dtype, np.floating):
        peak = float(np.max(np.abs(audio))) if audio.size else 0.0
        scale = 32767.0 if peak <= 1.5 else 1.0
        audio = np.clip(audio * scale, -32768, 32767).astype(np.int16)
    elif audio.dtype != np.int16:
        audio = np.clip(audio, -32768, 32767).astype(np.int16)
    if audio.size == 0 or int(np.max(np.abs(audio.astype(np.int32)))) == 0:
        sys.exit(f"hasil RVC bisu/kosong: {path}")
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(int(sr))
        w.writeframes(audio.tobytes())

chunks = sorted(glob.glob(os.path.join(os.environ["CHUNK_DIR"], "in-*.wav")))
if not chunks:
    sys.exit("tidak ada potongan vokal untuk di-convert")
for i, src in enumerate(chunks, 1):
    dst = src.replace("in-", "out-", 1)
    print(f"[tsukuyomi-3] RVC {i}/{len(chunks)}: {os.path.basename(src)} -> {os.path.basename(dst)}", flush=True)
    kwargs = {k: v for k, v in params.items() if k in accepted}
    kwargs["input_audio_path"] = src
    if "input_audio_path" not in accepted:  # varian nama param antar versi
        kwargs = {k: v for k, v in kwargs.items() if k != "input_audio_path"}
        result = vc.vc_single(0, src, *[params[k] for k in
            ("f0_up_key", "f0_file", "f0_method", "file_index", "file_index2",
             "index_rate", "filter_radius", "resample_sr", "rms_mix_rate", "protect")])
    else:
        result = vc.vc_single(**kwargs)
    # Bentuk hasil upstream: (info, (tgt_sr, audio)); terima juga (tgt_sr, audio).
    info, payload = (result if isinstance(result, tuple) and len(result) == 2
                     else ("", result))
    if not (isinstance(payload, tuple) and len(payload) == 2 and payload[1] is not None):
        sys.exit(f"inferensi RVC gagal utk {src}: {info!r}")
    tgt_sr, audio = payload
    write_wav(dst, tgt_sr, audio)
print("[tsukuyomi-3] Inferensi RVC selesai.")
PY

VOCAL_RVC="$OUTPUT_DIR/vokal-tsukuyomi.wav"
: > "$WORK_DIR/concat.txt"
for f in "$CHUNK_DIR"/out-*.wav; do echo "file '$f'" >> "$WORK_DIR/concat.txt"; done
ffmpeg -y -v error -f concat -safe 0 -i "$WORK_DIR/concat.txt" -c:a pcm_s16le "$VOCAL_RVC"
RVC_DUR="$(dur "$VOCAL_RVC")"
log "Vokal Tsukuyomi-chan: $VOCAL_RVC (${RVC_DUR} dtk, sumber ${VOCAL_DUR} dtk)"
awk -v d="$RVC_DUR" -v s="$VOCAL_DUR" 'BEGIN{diff=d-s; if(diff<0)diff=-diff; exit !(diff<=3)}' \
  || die "durasi vokal RVC ${RVC_DUR} dtk meleset >3 dtk dari sumber ${VOCAL_DUR} dtk"
RVC_MEAN="$(ffmpeg -hide_banner -nostdin -i "$VOCAL_RVC" -af volumedetect -f null - 2>&1 \
  | grep -o 'mean_volume: [^ ]* dB' | awk '{print $2}')"
awk -v m="$RVC_MEAN" 'BEGIN{exit !(m>-50)}' \
  || die "vokal RVC nyaris bisu (mean ${RVC_MEAN} dB), cek model/F0_UP_KEY"

# --- 5. Campur instrumental + mastering + QC ---------------------------------
# Utamakan manual-cover-3-campur-mastering.sh (rantai bening/bersih/lembut,
# loudnorm 2-pass, limiter) bila file saudara ikut ter-copy; kalau tidak,
# pakai fallback tertanam dengan rantai yang sama persis.
MASTERING=""
for cand in "${MASTERING_SCRIPT:-}" "$SCRIPT_DIR/manual-cover-3-campur-mastering.sh" \
            "./manual-cover-3-campur-mastering.sh"; do
  if [ -n "$cand" ] && [ -f "$cand" ]; then MASTERING="$(abspath "$cand")"; break; fi
done

mastering_fallback() {
  # Rantai identik manual-cover-3: EQ vokal/instrumental, loudnorm 2-pass,
  # limiter anti-clipping dari TRUE_PEAK.
  local vocal="$1" inst="$2" out="$3"
  local vocal_chain="aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo"
  vocal_chain+=",highpass=f=80:poles=2,equalizer=f=250:t=q:w=1.0:g=-2"
  vocal_chain+=",equalizer=f=3500:t=q:w=1.0:g=2,equalizer=f=6500:t=q:w=1.5:g=-1.5"
  vocal_chain+=",equalizer=f=12000:t=o:w=1:g=1"
  vocal_chain+=",acompressor=threshold=-18dB:ratio=3:attack=10:release=150"
  [ "${VOCAL_ECHO:-1}" = "1" ] && vocal_chain+=",aecho=0.8:0.75:55:0.10"
  vocal_chain+=",volume=${VOCAL_GAIN_DB:-2}dB"
  local inst_chain="aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo"
  inst_chain+=",highpass=f=30:poles=2,equalizer=f=300:t=q:w=1.0:g=-1.5"
  inst_chain+=",volume=${INST_GAIN_DB:--1.5}dB"
  local master_chain="highpass=f=30:poles=2,equalizer=f=60:t=o:w=1:g=1"
  master_chain+=",equalizer=f=8000:t=o:w=1:g=1"
  master_chain+=",acompressor=threshold=-16dB:ratio=2:attack=20:release=250"
  local limiter graph measure_log loudnorm m_i m_tp m_lra m_thresh m_offset
  limiter="$(python3 -c "print(f'{10**(${TRUE_PEAK}/20):.3f}')")"
  graph="[0:a]${vocal_chain}[v];[1:a]${inst_chain}[i];"
  graph+="[v][i]amix=inputs=2:duration=longest:dropout_transition=0:normalize=0,${master_chain}[pre]"
  measure_log="$(mktemp)"
  ffmpeg -hide_banner -nostdin -i "$vocal" -i "$inst" \
    -filter_complex "${graph};[pre]loudnorm=I=${TARGET_LUFS}:TP=${TRUE_PEAK}:LRA=11:print_format=json[out]" \
    -map "[out]" -f null - 2>"$measure_log" || { tail -20 "$measure_log" >&2; rm -f "$measure_log"; return 1; }
  read -r m_i m_tp m_lra m_thresh m_offset <<<"$(python3 - "$measure_log" <<'PY'
import json, re, sys
blocks = re.findall(r"\{[^{}]*\"input_i\"[^{}]*\}", open(sys.argv[1]).read(), re.S)
if not blocks:
    print("NA NA NA NA NA"); raise SystemExit
d = json.loads(blocks[-1])
print(d["input_i"], d["input_tp"], d["input_lra"], d["input_thresh"], d["target_offset"])
PY
)"
  rm -f "$measure_log"
  if [ "$m_i" != "NA" ]; then
    loudnorm="loudnorm=I=${TARGET_LUFS}:TP=${TRUE_PEAK}:LRA=11:measured_I=${m_i}:measured_TP=${m_tp}:measured_LRA=${m_lra}:measured_thresh=${m_thresh}:offset=${m_offset}:linear=true"
  else
    loudnorm="loudnorm=I=${TARGET_LUFS}:TP=${TRUE_PEAK}:LRA=11"
  fi
  local meta=()
  [ -n "${TITLE:-}" ] && meta+=(-metadata "title=$TITLE")
  [ -n "${ARTIST:-}" ] && meta+=(-metadata "artist=$ARTIST")
  ffmpeg -hide_banner -nostdin -y -i "$vocal" -i "$inst" \
    -filter_complex "${graph};[pre]${loudnorm},alimiter=limit=${limiter}:attack=5:release=50:level=false,aresample=48000[out]" \
    -map "[out]" -c:a libmp3lame -b:a "$BITRATE" -ar 48000 -id3v2_version 3 \
    "${meta[@]}" "$out"
}

log "Langkah 5/5 campur + mastering -> $OUTPUT_FILE (loudnorm ${TARGET_LUFS} LUFS, TP ${TRUE_PEAK})"
export TARGET_LUFS TRUE_PEAK BITRATE
export TITLE="${TITLE:-Negoro Angin (Cover Tsukuyomi-chan)}" ARTIST="${ARTIST:-}"
if [ -n "$MASTERING" ]; then
  log "Mastering via $MASTERING"
  bash "$MASTERING" "$VOCAL_RVC" "$INST_IN" "$OUTPUT_FILE"
else
  log "manual-cover-3 tidak ditemukan, pakai fallback mastering tertanam (rantai sama)."
  mastering_fallback "$VOCAL_RVC" "$INST_IN" "$OUTPUT_FILE"
fi
[ -s "$OUTPUT_FILE" ] || die "file final tidak terbentuk: $OUTPUT_FILE"

# QC akhir: jangan upload mentah / clipping / bisu (pola vocalset-3).
log "QC akhir $OUTPUT_FILE"
FINAL_DUR="$(dur "$OUTPUT_FILE")"
WANT_DUR="$EXPECTED_DURATION_SEC"
if [ -z "$WANT_DUR" ]; then
  WANT_DUR="$(awk -v a="$VOCAL_DUR" -v b="$INST_DUR" 'BEGIN{print (a>b?a:b)}')"
fi
awk -v d="$FINAL_DUR" -v want="$WANT_DUR" 'BEGIN{diff=d-want; if(diff<0)diff=-diff; exit !(diff<=3)}' \
  || die "QC GAGAL: durasi final ${FINAL_DUR} dtk, target ${WANT_DUR} dtk"
QC_LOG="$WORK_DIR/qc-loudnorm.log"
ffmpeg -hide_banner -nostdin -i "$OUTPUT_FILE" \
  -af "loudnorm=I=${TARGET_LUFS}:TP=${TRUE_PEAK}:LRA=11:print_format=json" -f null - 2>"$QC_LOG" || true
read -r QC_I QC_TP QC_LRA <<<"$(python3 - "$QC_LOG" <<'PY'
import json, re, sys
blocks = re.findall(r"\{[^{}]*\"input_i\"[^{}]*\}", open(sys.argv[1]).read(), re.S)
d = json.loads(blocks[-1]) if blocks else {}
print(d.get("input_i", "NA"), d.get("input_tp", "NA"), d.get("input_lra", "NA"))
PY
)"
VOL="$(ffmpeg -hide_banner -nostdin -i "$OUTPUT_FILE" -af volumedetect -f null - 2>&1)"
MEAN_VOL="$(echo "$VOL" | grep -o 'mean_volume: [^ ]* dB' | awk '{print $2}')"
MAX_VOL="$(echo "$VOL"  | grep -o 'max_volume: [^ ]* dB'  | awk '{print $2}')"
{
  echo "Cover Negoro Angin — Tsukuyomi-chan RVC (uji)"
  echo "file          : $OUTPUT_FILE"
  echo "durasi        : ${FINAL_DUR} dtk (target ${WANT_DUR})"
  echo "loudness      : ${QC_I} LUFS (target ${TARGET_LUFS})"
  echo "true-peak     : ${QC_TP} dBTP (plafon ${TRUE_PEAK})"
  echo "LRA           : ${QC_LRA} LU"
  echo "mean/max vol  : ${MEAN_VOL} dB / ${MAX_VOL} dB (max aman <= -1.0)"
  echo "vokal RVC     : $VOCAL_RVC (${RVC_DUR} dtk, mean ${RVC_MEAN} dB)"
  echo "setelan RVC   : f0_up_key=$F0_UP_KEY index_rate=$INDEX_RATE protect=$PROTECT f0=$F0_METHOD"
  echo "model         : $(basename "$PTH_SRC") | index: ${INDEX_FILE:-tidak ada}"
  echo "RVC commit    : $RVC_COMMIT"
} | tee "$OUTPUT_DIR/qc-tsukuyomi.txt"
[ "$QC_I" != "NA" ] || die "QC GAGAL: loudness tidak terukur"
awk -v i="$QC_I" -v t="$TARGET_LUFS" 'BEGIN{d=i-t; if(d<0)d=-d; exit !(d<=1.5)}' \
  || die "QC GAGAL: loudness ${QC_I} LUFS meleset >1.5 dari target ${TARGET_LUFS}"
awk -v tp="$QC_TP" 'BEGIN{exit !(tp<=-1.0)}' || die "QC GAGAL: true-peak ${QC_TP} dBTP, risiko clipping"
awk -v m="$MEAN_VOL" 'BEGIN{exit !(m>-40)}'  || die "QC GAGAL: audio nyaris bisu (mean ${MEAN_VOL} dB)"

(cd "$OUTPUT_DIR" && sha256sum "$(basename "$OUTPUT_FILE")" vokal-tsukuyomi.wav qc-tsukuyomi.txt \
  > SHA256SUMS-tsukuyomi.txt)
log "Selesai. Isi $OUTPUT_DIR:"; ls -lh "$OUTPUT_DIR"
log "File siap dengar-cek manual (belum tentu boleh upload: cek lisensi model): $OUTPUT_FILE"
