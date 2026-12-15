#!/usr/bin/env bash
# cari-jeda-sholawat.sh — cari jeda/senyap terdekat 12:00:00 di
# SHOLAWAT 24 JAM.mp4 supaya potong pas lagu selesai, bukan tengah lagu.
# Output: CUT_OFFSET (detik), durasi Bagian 1 dan Bagian 2.
# Env: SRC (file lokal), WINDOW_START/WINDOW_SECONDS, NOISE_DB, MIN_SILENCE.
set -euo pipefail
SRC="${SRC:-work-live-sholawat/sholawat-24-jam.mp4}"
WINDOW_START="${WINDOW_START:-41400}"    # 11:30:00
WINDOW_SECONDS="${WINDOW_SECONDS:-3600}" # sampai 12:30:00
NOISE_DB="${NOISE_DB:--40}"
MIN_SILENCE="${MIN_SILENCE:-1.5}"
TARGET=43200
for cmd in ffmpeg ffprobe python3; do
  command -v "$cmd" >/dev/null || { echo "$cmd tidak ada" >&2; exit 1; }
done
[ -s "$SRC" ] || { echo "sumber tidak ada: $SRC" >&2; exit 1; }
DUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$SRC")"
echo "[jeda] durasi sumber ${DUR} dtk, jendela ${WINDOW_START}..$((WINDOW_START+WINDOW_SECONDS)), noise=${NOISE_DB}dB min=${MIN_SILENCE}dtk"
LOG="$(mktemp)"
ffmpeg -hide_banner -nostdin -ss "$WINDOW_START" -i "$SRC" -t "$WINDOW_SECONDS" \
  -vn -af "silencedetect=noise=${NOISE_DB}dB:d=${MIN_SILENCE}" -f null - 2>"$LOG" || true
python3 - "$LOG" "$WINDOW_START" "$TARGET" "$DUR" <<'PY'
import re, sys
log, wstart, target, dur = sys.argv[1], float(sys.argv[2]), float(sys.argv[3]), float(sys.argv[4])
starts, ends = [], []
for line in open(log, errors="ignore"):
    m = re.search(r"silence_start: ([\d.]+)", line)
    if m: starts.append(float(m.group(1)))
    m = re.search(r"silence_end: ([\d.]+) \| silence_duration: ([\d.]+)", line)
    if m: ends.append((float(m.group(1)), float(m.group(2))))
pairs = []
for end, sdur in ends:
    start = end - sdur
    pairs.append((wstart + start, wstart + end, sdur))
if not pairs:
    print("[jeda] TIDAK ADA senyap >= ambang di jendela ini; lebarkan jendela / naikkan NOISE_DB")
    sys.exit(2)
# jeda terdekat ke 12:00:00, dinilai dari titik tengah jeda
pairs.sort(key=lambda p: abs((p[0] + p[1]) / 2 - target))
for s, e, d in pairs[:10]:
    def hms(x):
        h, r = divmod(x, 3600); m, sec = divmod(r, 60)
        return f"{int(h):02d}:{int(m):02d}:{sec:05.2f}"
    print(f"[jeda] senyap {hms(s)}..{hms(e)} ({d:.2f} dtk) tengah {hms((s+e)/2)} selisih {(s+e)/2-target:+.2f} dtk dari 12:00:00")
s, e, d = pairs[0]
cut = (s + e) / 2
def hms(x):
    h, r = divmod(x, 3600); m, sec = divmod(r, 60)
    return f"{int(h):02d}:{int(m):02d}:{sec:05.2f}"
print(f"CUT_OFFSET={cut:.3f}")
print(f"[jeda] POTONG di {hms(cut)} (tengah jeda, pas lagu selesai)")
print(f"[jeda] Bagian 1: 0..{hms(cut)} durasi {cut:.3f} dtk ({cut/3600:.4f} jam)")
print(f"[jeda] Bagian 2: {hms(cut)}..{hms(dur)} durasi {dur-cut:.3f} dtk ({(dur-cut)/3600:.4f} jam)")
PY
