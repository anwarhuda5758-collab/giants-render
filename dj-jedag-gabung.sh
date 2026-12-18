#!/usr/bin/env bash
# dj-jedag-gabung.sh — tahap gabung render paralel DJ jedag jedug.
# Mengunduh 6 segmen (dj-jedag-seg0..5.mp4) dari Drive, concat stream-copy
# video, mastering loudnorm -14 LUFS / TP -1,5 sekali di akhir (audio
# segmen mentah), QC durasi 1918s 1280x720.
# ID Drive segmen diisi setelah artifact paralel diunduh & di-upload;
# guard menolak jalan bila masih placeholder.
set -euo pipefail
SEG0_ID="${SEG0_ID:-ISI_ID_SEGMEN0}"
SEG1_ID="${SEG1_ID:-ISI_ID_SEGMEN1}"
SEG2_ID="${SEG2_ID:-ISI_ID_SEGMEN2}"
SEG3_ID="${SEG3_ID:-ISI_ID_SEGMEN3}"
SEG4_ID="${SEG4_ID:-ISI_ID_SEGMEN4}"
SEG5_ID="${SEG5_ID:-ISI_ID_SEGMEN5}"
WORK="${WORK:-$PWD/work-dj-gabung}"; OUT="${OUT:-$PWD/output}"
mkdir -p "$WORK" "$OUT"
START_TS="$(date +%s)"; STAGE="setup"
package_output() {
  rc=$?; trap - EXIT; set +e; mkdir -p "$OUT"
  { echo "exit_code=$rc"; echo "stage_terakhir=$STAGE"
    echo "dj_jedag_gabung_paralel 6_segmen concat_stream_copy loudnorm=-14LUFS/TP-1.5 dur=1918s"
    echo "elapsed_detik=$(( $(date +%s) - START_TS ))"; } > "$OUT/STATUS.txt"
  rm -f "$OUT/dj-jedag-paket.mp4"
  (cd "$OUT" && sha256sum -- * > SHA256SUMS.txt) 2>/dev/null
  tmp_mp4="$(mktemp --suffix=.mp4)"; tmp_zip="$(mktemp --suffix=.zip)"
  ffmpeg -v error -y -f lavfi -i color=c=black:s=320x240:r=1:d=1 \
    -f lavfi -i anullsrc=channel_layout=stereo:sample_rate=48000 \
    -c:v libx264 -pix_fmt yuv420p -c:a aac -shortest \
    -movflags +faststart "$tmp_mp4" 2>/dev/null || true
  python3 - "$tmp_zip" "$OUT" <<'PYEOF'
import os, sys, zipfile
with zipfile.ZipFile(sys.argv[1], "w", zipfile.ZIP_DEFLATED) as z:
    for n in sorted(os.listdir(sys.argv[2])):
        p = os.path.join(sys.argv[2], n)
        if os.path.isfile(p) and not n.endswith(".mp4"): z.write(p, n)
PYEOF
  cat "$tmp_mp4" "$tmp_zip" > "$OUT/dj-jedag-paket.mp4"
  rm -f "$tmp_mp4" "$tmp_zip"; ls -lh "$OUT" || true
}
trap package_output EXIT
bash -n "$0" || { echo "ERROR sintaks rusak" >&2; exit 1; }
for v in "$SEG0_ID" "$SEG1_ID" "$SEG2_ID" "$SEG3_ID" "$SEG4_ID" "$SEG5_ID"; do
  case "$v" in ''|ISI_*) echo "ERROR ID segmen belum diisi: $v" >&2; exit 1;; esac
  [ "${#v}" -ge 20 ] || { echo "ERROR ID segmen terlalu pendek: $v" >&2; exit 1; }
done
for cmd in ffmpeg ffprobe curl python3; do
  command -v "$cmd" >/dev/null || { echo "ERROR $cmd tidak ada" >&2; exit 1; }
done
STAGE="unduh-segmen"
i=0
for id in "$SEG0_ID" "$SEG1_ID" "$SEG2_ID" "$SEG3_ID" "$SEG4_ID" "$SEG5_ID"; do
  dest="$WORK/dj-jedag-seg${i}.mp4"
  if [ -n "${SEG_LOCAL_DIR:-}" ] && [ -s "$SEG_LOCAL_DIR/dj-jedag-seg${i}.mp4" ]; then
    cp "$SEG_LOCAL_DIR/dj-jedag-seg${i}.mp4" "$dest"
  else
    curl -sL --fail -o "$dest" \
      "https://drive.usercontent.google.com/download?id=$id&export=download&confirm=t" \
      || { echo "ERROR unduh segmen $i gagal" >&2; exit 1; }
  fi
  d="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$dest")"
  echo "[dj-gabung] segmen $i: ${d}s $(stat -c%s "$dest") byte"
  echo "file '$dest'" >> "$WORK/concat.txt"
  i=$((i + 1))
done
STAGE="concat-mastering"
ffmpeg -y -v error -stats -f concat -safe 0 -i "$WORK/concat.txt" \
  -map 0:v -map 0:a -c:v copy \
  -af "loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000" \
  -c:a aac -b:a 192k -ar 48000 -ac 2 \
  -movflags +faststart "$OUT/dj-tiktok-terbaru-2026.mp4"
STAGE="qc"
ODUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT/dj-tiktok-terbaru-2026.mp4")"
OW="$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$OUT/dj-tiktok-terbaru-2026.mp4")"
OH="$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$OUT/dj-tiktok-terbaru-2026.mp4")"
OSIZE="$(stat -c%s "$OUT/dj-tiktok-terbaru-2026.mp4")"
[ "$OW" = "1280" ] && [ "$OH" = "720" ] || { echo "ERROR bukan 1280x720" >&2; exit 1; }
python3 -c "
import sys; d=float('$ODUR')
print(f'[dj-gabung] QC durasi {d:.2f}s ukuran $OSIZE byte')
sys.exit(0 if abs(d-1918)<3 else 1)" || { echo "ERROR durasi gabungan bukan 1918s" >&2; exit 1; }
for t in 319 639 959 1279 1599 1900; do
  ffmpeg -y -v error -ss "$t" -i "$OUT/dj-tiktok-terbaru-2026.mp4" -frames:v 1 "$OUT/frame-sambungan-${t}s.jpg"
done
ffmpeg -i "$OUT/dj-tiktok-terbaru-2026.mp4" -af volumedetect -f null - 2>&1 | \
  grep -E 'mean_volume|max_volume' > "$OUT/qc-dj-gabung.txt" || true
cat "$OUT/qc-dj-gabung.txt"
echo "[dj-gabung] SELESAI: output/dj-tiktok-terbaru-2026.mp4 (${ODUR}s, ${OSIZE} byte)"
