#!/usr/bin/env bash
# manual-cover-3-campur-mastering.sh
# Campur vokal hasil RVC + instrumental Demucs -> mastering bening, bersih,
# lembut -> MP3 final siap upload. Dirancang jalan di GitHub Actions Pro
# (ffmpeg sudah ada di runner ubuntu; kalau belum: sudo apt-get install -y ffmpeg).
#
# Pakai:
#   ./manual-cover-3-campur-mastering.sh <vokal_rvc.wav> <instrumental.wav> <output.mp3>
#
# Setelan lewat env (semua opsional):
#   VOCAL_GAIN_DB=2     gain vokal (default 2)     INST_GAIN_DB=-1.5  gain musik (default -1.5)
#   VOCAL_DELAY_MS=0    geser vokal kalau tidak sinkron (ms, boleh negatif tidak didukung)
#   VOCAL_ECHO=1        echo/ruang lembut di vokal kering RVC (1=nyala, 0=mati)
#   ECHO_DECAY=0.04     level echo (diturunkan dari 0.10 agar artikulasi jelas)
#   TARGET_LUFS=-14     target loudness            TRUE_PEAK=-1.5    plafon true-peak dBTP
#   BITRATE=320k        bitrate MP3                TITLE="..." ARTIST="..."  metadata ID3
#
# Contoh di workflow (step setelah RVC + Demucs):
#   - run: bash manual-cover-3-campur-mastering.sh vokal_rvc.wav instrumental.wav hasil-cover.mp3
#   - uses: actions/upload-artifact@v4
#     with: { name: cover-final, path: hasil-cover.mp3 }
set -euo pipefail

VOCAL="${1:?pakai: $0 <vokal_rvc.wav> <instrumental.wav> <output.mp3>}"
INST="${2:?pakai: $0 <vokal_rvc.wav> <instrumental.wav> <output.mp3>}"
OUT="${3:?pakai: $0 <vokal_rvc.wav> <instrumental.wav> <output.mp3>}"

VOCAL_GAIN_DB="${VOCAL_GAIN_DB:-2}"
INST_GAIN_DB="${INST_GAIN_DB:--1.5}"
VOCAL_DELAY_MS="${VOCAL_DELAY_MS:-0}"
VOCAL_ECHO="${VOCAL_ECHO:-1}"
ECHO_DECAY="${ECHO_DECAY:-0.04}"
TARGET_LUFS="${TARGET_LUFS:--14}"
TRUE_PEAK="${TRUE_PEAK:--1.5}"
BITRATE="${BITRATE:-320k}"

command -v ffmpeg  >/dev/null || { echo "ERROR: ffmpeg tidak ditemukan" >&2; exit 1; }
command -v ffprobe >/dev/null || { echo "ERROR: ffprobe tidak ditemukan" >&2; exit 1; }
[ -f "$VOCAL" ] || { echo "ERROR: file vokal tidak ada: $VOCAL" >&2; exit 1; }
[ -f "$INST" ]  || { echo "ERROR: file instrumental tidak ada: $INST" >&2; exit 1; }
mkdir -p "$(dirname "$OUT")"

# --- Rantai vokal: bersih & bening, tetap lembut ---------------------------
# highpass 80Hz buang gemuruh bawah; potong muddy 250Hz; angkat presence
# 3.5kHz + udara 12kHz sedikit; jinakkan desis 6.5kHz; kompresi halus.
VOCAL_CHAIN="aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo"
VOCAL_CHAIN+=",highpass=f=80:poles=2"
VOCAL_CHAIN+=",equalizer=f=250:t=q:w=1.0:g=-2"
VOCAL_CHAIN+=",equalizer=f=3500:t=q:w=1.0:g=3"
VOCAL_CHAIN+=",equalizer=f=6500:t=q:w=1.5:g=-1.5"
VOCAL_CHAIN+=",equalizer=f=12000:t=o:w=1:g=1"
VOCAL_CHAIN+=",acompressor=threshold=-18dB:ratio=3:attack=10:release=150"
[ "$VOCAL_ECHO" = "1" ] && VOCAL_CHAIN+=",aecho=0.8:0.6:40:${ECHO_DECAY}"   # ruang sangat tipis, artikulasi diutamakan
[ "$VOCAL_DELAY_MS" != "0" ] && VOCAL_CHAIN+=",adelay=delays=${VOCAL_DELAY_MS}|${VOCAL_DELAY_MS}"
VOCAL_CHAIN+=",volume=${VOCAL_GAIN_DB}dB"

# --- Rantai instrumental: jaga bass, beri ruang buat vokal -----------------
INST_CHAIN="aresample=48000,aformat=sample_fmts=fltp:channel_layouts=stereo"
INST_CHAIN+=",highpass=f=30:poles=2"
INST_CHAIN+=",equalizer=f=300:t=q:w=1.0:g=-1.5"
INST_CHAIN+=",volume=${INST_GAIN_DB}dB"

# --- Mastering: EQ lembut + kompresi ringan (loudnorm & limiter menyusul) --
MASTER_CHAIN="highpass=f=30:poles=2"
MASTER_CHAIN+=",equalizer=f=60:t=o:w=1:g=1"
MASTER_CHAIN+=",equalizer=f=8000:t=o:w=1:g=1"
MASTER_CHAIN+=",acompressor=threshold=-16dB:ratio=2:attack=20:release=250"

# Plafon limiter dari TRUE_PEAK: -1.5 dB -> 0.841 (anti-clipping)
LIMITER=$(python3 -c "print(f'{10**(${TRUE_PEAK}/20):.3f}')")

GRAPH="[0:a]${VOCAL_CHAIN}[v];[1:a]${INST_CHAIN}[i];"
GRAPH+="[v][i]amix=inputs=2:duration=longest:dropout_transition=0:normalize=0,"
GRAPH+="${MASTER_CHAIN}[pre]"

# --- Pass 1: ukur loudness (loudnorm dua-pass = hasil paling akurat) ------
echo ">> Pass 1/2: ukur loudness..."
MEASURE_LOG=$(mktemp)
trap 'rm -f "$MEASURE_LOG"' EXIT
ffmpeg -hide_banner -nostdin -i "$VOCAL" -i "$INST" \
  -filter_complex "${GRAPH};[pre]loudnorm=I=${TARGET_LUFS}:TP=${TRUE_PEAK}:LRA=11:print_format=json[out]" \
  -map "[out]" -f null - 2>"$MEASURE_LOG" || { tail -20 "$MEASURE_LOG" >&2; exit 1; }

# Ambil nilai ukur dari JSON loudnorm; kalau gagal, fallback satu-pass.
read -r M_I M_TP M_LRA M_THRESH M_OFFSET <<<"$(python3 - "$MEASURE_LOG" <<'PY'
import json, re, sys
txt = open(sys.argv[1]).read()
blocks = re.findall(r"\{[^{}]*\"input_i\"[^{}]*\}", txt, re.S)
if not blocks:
    print("NA NA NA NA NA"); raise SystemExit
d = json.loads(blocks[-1])
print(d["input_i"], d["input_tp"], d["input_lra"], d["input_thresh"], d["target_offset"])
PY
)"

if [ "$M_I" != "NA" ]; then
  echo ">> Terukur: ${M_I} LUFS, TP ${M_TP} dBTP -> normalisasi linear ke ${TARGET_LUFS} LUFS / TP ${TRUE_PEAK}"
  LOUDNORM="loudnorm=I=${TARGET_LUFS}:TP=${TRUE_PEAK}:LRA=11:measured_I=${M_I}:measured_TP=${M_TP}:measured_LRA=${M_LRA}:measured_thresh=${M_THRESH}:offset=${M_OFFSET}:linear=true"
else
  echo ">> Pengukuran gagal, fallback loudnorm satu-pass."
  LOUDNORM="loudnorm=I=${TARGET_LUFS}:TP=${TRUE_PEAK}:LRA=11"
fi

# --- Pass 2: campur + mastering + limiter anti-clipping -> MP3 -------------
echo ">> Pass 2/2: campur + mastering -> $OUT"
META=()
[ -n "${TITLE:-}" ]  && META+=(-metadata "title=$TITLE")
[ -n "${ARTIST:-}" ] && META+=(-metadata "artist=$ARTIST")
ffmpeg -hide_banner -nostdin -y -i "$VOCAL" -i "$INST" \
  -filter_complex "${GRAPH};[pre]${LOUDNORM},alimiter=limit=${LIMITER}:attack=5:release=50:level=false,aresample=48000[out]" \
  -map "[out]" -c:a libmp3lame -b:a "$BITRATE" -ar 48000 -id3v2_version 3 \
  "${META[@]}" "$OUT"

# --- QC: cek hasil akhir, jangan upload mentah / clipping ------------------
echo ">> QC hasil akhir:"
ffprobe -hide_banner -v error -show_entries format=duration,size \
  -of default=noprint_wrappers=1 "$OUT"
ffmpeg -hide_banner -nostdin -i "$OUT" -af loudnorm=I=${TARGET_LUFS}:TP=${TRUE_PEAK}:LRA=11:print_format=json \
  -f null - 2>&1 | grep -E '"input_i"|"input_tp"|"input_lra"' || true
MAXVOL=$(ffmpeg -hide_banner -nostdin -i "$OUT" -af volumedetect -f null - 2>&1 \
  | grep -o 'max_volume: [^ ]* dB' || true)
echo "   $MAXVOL  (aman kalau <= -1.0 dB)"
echo ">> Selesai: $OUT"
