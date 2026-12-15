#!/usr/bin/env bash
# cari-cut-offset-sholawat.sh — unduh SHOLAWAT 24 JAM.mp4 dari Drive
# (anyone-with-link), cari jeda/senyap terdekat 12:00:00 supaya potong
# pas lagu selesai, hasil CUT_OFFSET + durasi Bagian 1/2.
# Artifact workflow Render hanya output/**/*.mp4, jadi hasil txt
# dibungkus ZIP di ekor MP4 kecil: unzip output/cut-offset-sholawat.mp4
set -euo pipefail
OUTPUT_DIR="${OUTPUT_DIR:-output}"
WORK_DIR="${WORK_DIR:-work-cut-offset}"
SRC="$WORK_DIR/sholawat-24-jam.mp4"
OUT="$OUTPUT_DIR/cut-offset-sholawat.mp4"
FILE_ID="1lXVU6e19nO-3r0jAAvjLgs308qs4kt-T"
EXPECTED_SIZE=2943518048
TARGET=43200
mkdir -p "$OUTPUT_DIR" "$WORK_DIR"
log() { echo "[cut-offset] $*"; }

# --- 1. Cek murah di awal ---
bash -n "$0" || { echo "sintaks rusak" >&2; exit 1; }
for cmd in ffmpeg ffprobe curl python3; do
  command -v "$cmd" >/dev/null || { echo "$cmd tidak ada" >&2; exit 1; }
done
ffmpeg -hide_banner -filters 2>/dev/null | grep -qw silencedetect \
  || { echo "filter silencedetect tidak tersedia" >&2; exit 1; }
log "Cek awal OK"

# --- 2. Unduh dari Drive + verifikasi ukuran & magic ---
if [ ! -s "$SRC" ] || [ "$(stat -c%s "$SRC")" != "$EXPECTED_SIZE" ]; then
  log "Unduh SHOLAWAT 24 JAM.mp4 dari Drive (2,9 GB)..."
  curl -sL --fail --retry 3 --retry-delay 10 -o "$SRC" \
    "https://drive.usercontent.google.com/download?id=${FILE_ID}&export=download&confirm=t" \
    || { echo "ERROR unduh Drive gagal" >&2; exit 1; }
fi
SIZE="$(stat -c%s "$SRC")"
[ "$SIZE" = "$EXPECTED_SIZE" ] || { echo "ERROR ukuran tidak cocok: $SIZE != $EXPECTED_SIZE (halaman login/kuota?)" >&2; exit 1; }
MAGIC="$(head -c 12 "$SRC" | tail -c 8)"
case "$MAGIC" in *ftyp*) ;; *) echo "ERROR bukan MP4: magic=$MAGIC" >&2; exit 1;; esac
DUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$SRC")"
log "Unduhan OK: $SIZE byte, durasi sumber ${DUR} dtk"
python3 -c "import sys; sys.exit(0 if float('$DUR')>80000 else 1)" \
  || { echo "ERROR durasi sumber mencurigakan: $DUR" >&2; exit 1; }

# --- 3. Deteksi senyap, longgarkan bertahap bila kosong ---
detect() { # $1 window_start $2 window_seconds $3 noise_db $4 min_silence $5 logfile
  ffmpeg -hide_banner -nostdin -ss "$1" -i "$SRC" -t "$2" \
    -vn -af "silencedetect=noise=${3}dB:d=${4}" -f null - 2>"$5" || true
  grep -q "silence_end" "$5"
}
LOG="$WORK_DIR/silence.log"; USED=""
for spec in "41400 3600 -40 1.5" "41400 3600 -35 1.0" "39600 7200 -35 1.0" "39600 7200 -30 0.8" "36000 14400 -30 0.8"; do
  set -- $spec
  log "Deteksi senyap jendela $1 +$2 dtk noise=${3}dB min=${4}dtk..."
  if detect "$1" "$2" "$3" "$4" "$LOG"; then USED="$spec"; WSTART="$1"; break; fi
  log "Kosong, longgarkan..."
done
[ -n "$USED" ] || { echo "ERROR tidak ada senyap di semua jendela" >&2; exit 2; }
log "Senyap ketemu dengan spec: $USED"

# --- 4. Hitung CUT_OFFSET tengah jeda terdekat 12:00:00 ---
python3 - "$LOG" "$WSTART" "$TARGET" "$DUR" "$USED" "$WORK_DIR/hasil-cut-offset.txt" <<'PY'
import re, sys
log, wstart, target, dur, spec, out = sys.argv[1], float(sys.argv[2]), float(sys.argv[3]), float(sys.argv[4]), sys.argv[5], sys.argv[6]
ends = []
for line in open(log, errors="ignore"):
    m = re.search(r"silence_end: ([\d.]+) \| silence_duration: ([\d.]+)", line)
    if m: ends.append((float(m.group(1)), float(m.group(2))))
pairs = [(wstart + e - d, wstart + e, d) for e, d in ends]
assert pairs, "tidak ada pasangan senyap"
pairs.sort(key=lambda p: abs((p[0] + p[1]) / 2 - target))
def hms(x):
    h, r = divmod(x, 3600); m, s = divmod(r, 60)
    return f"{int(h):02d}:{int(m):02d}:{s:05.2f}"
lines = [f"spec deteksi (window_start window_seconds noise_db min_silence): {spec}",
         f"durasi sumber: {dur:.3f} dtk ({hms(dur)})"]
for s, e, d in pairs[:10]:
    lines.append(f"senyap {hms(s)}..{hms(e)} ({d:.2f} dtk) tengah {hms((s+e)/2)} selisih {(s+e)/2-target:+.2f} dtk dari 12:00:00")
s, e, d = pairs[0]; cut = (s + e) / 2
lines += [f"CUT_OFFSET={cut:.3f}",
          f"POTONG di {hms(cut)} (tengah jeda {hms(s)}..{hms(e)}, pas lagu selesai)",
          f"Bagian 1: 0..{hms(cut)} durasi {cut:.3f} dtk ({hms(cut)})",
          f"Bagian 2: {hms(cut)}..{hms(dur)} durasi {dur-cut:.3f} dtk ({hms(dur-cut)})"]
txt = "\n".join(lines) + "\n"
print(txt, end="")
open(out, "w").write(txt)
PY
[ -s "$WORK_DIR/hasil-cut-offset.txt" ] || { echo "ERROR hasil txt kosong" >&2; exit 1; }
grep -q "^CUT_OFFSET=" "$WORK_DIR/hasil-cut-offset.txt" || { echo "ERROR CUT_OFFSET tidak ada" >&2; exit 1; }

# --- 5. Bungkus hasil ke MP4 artifact (ZIP di ekor) ---
ffmpeg -y -v error -f lavfi -i color=c=black:s=1280x720:r=5 -t 2 \
  -c:v libx264 -pix_fmt yuv420p -movflags +faststart "$OUT"
python3 - "$OUT" "$WORK_DIR/hasil-cut-offset.txt" <<'PY'
import sys, zipfile
out, txt = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(out, "a") as z:
    z.write(txt, "hasil-cut-offset.txt")
print("zip tail OK")
PY
[ -s "$OUT" ] || { echo "ERROR artifact MP4 tidak ada" >&2; exit 1; }
ls -lh "$OUT"
log "SELESAI: $OUT (unzip untuk hasil-cut-offset.txt)"
