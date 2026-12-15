#!/usr/bin/env bash
# render-full-album-12.sh — Video full album 12 lagu Jawa viral.
# Gabung 12 MP3 hasil mastering pitch +3 (urutan persis daftar bro):
# Negoro Angin, Laut Kidul, Terbelah Jadi Dua, Dahlia, Pulung, Pamit Rabi,
# Tamu Undangan, Denok, Ego Wong Tuo, Tunggal Eka, Rasah Bali, Nemen.
# Visual: footage dashcam Jalan Raya Puncak kebun teh (10 dtk, 1280x720)
# di-loop sampai audio habis, diedit lagi + audio visualizer showcqt
# nomor 1 pilihan bro (bar spektrum musikal kuning-emas 760x120
# transparan, tanpa pita hitam, di tengah bawah) bergerak ikut lagu,
# tidak mengganggu footage. Hasil:
# output/full-album-12-lagu.mp4 (H.264 + AAC 256k, faststart, chapters).
# File sumber di-hosting sementara di muse.ai/files, kedaluwarsa
# 2026-12-17 15:34 UTC (23:34 WITA; footage 15:39 UTC) — dispatch sebelum itu.
# Tanpa secret/token. Gagal terlihat kalau unduhan/checksum/durasi tidak pas.
set -euo pipefail

OUTPUT_DIR="${OUTPUT_DIR:-output}"
WORK_DIR="${WORK_DIR:-work-full-album-12}"
OUT="$OUTPUT_DIR/full-album-12-lagu.mp4"

# nama_file|Judul Persis|url_hosting|sha256
FILES=(
  "01-negoro-angin.mp3|Negoro Angin|https://muse.ai/files/1528776000309971/1497356425870697/wl47z6yfii6aohd8cqtup2bg/01-negoro-angin.mp3|acd286582c8c3d1e002305440fdc836ec02fb2a71185d5dbaa863b4390b53dcb"
  "02-laut-kidul.mp3|Laut Kidul|https://muse.ai/files/1528776000309971/1714045443406772/1wuvdwjy2de18d0zmvhpoipf/02-laut-kidul.mp3|e2f7ef8a348e49e7dfdb75287b654b96db340f7d05d1058e2be764a7365549a2"
  "03-terbelah-jadi-dua.mp3|Terbelah Jadi Dua|https://muse.ai/files/1528776000309971/1502368325189210/6wi00d9sdfqugoyz66cmdxq6/03-terbelah-jadi-dua.mp3|1ab8a248f02294c0eaad85fd212f87d1f41c133b049ae5f0e4ab091eaedaea09"
  "04-dahlia.mp3|Dahlia|https://muse.ai/files/1528776000309971/1847162802994590/ffw3tkr468uv61n6h4r0p1rl/04-dahlia.mp3|283f8b09290571fa53740c7ddea6d1776641cdb717f21ffe4908594eda056ce1"
  "05-pulung.mp3|Pulung|https://muse.ai/files/1528776000309971/1004734492311701/drsjczbmyc7i1an6b4j241jq/05-pulung.mp3|b266e14bd9de08eedbacc5dfbecd40c58adf339c27442dd89cefe296af899216"
  "06-pamit-rabi.mp3|Pamit Rabi|https://muse.ai/files/1528776000309971/2269559660272678/h5o5ltn9pyxgta59x6dfk37m/06-pamit-rabi.mp3|90d53753b4a787c1a5234e81e8310703943f2de0f7b399692b7e7a6ee7578504"
  "07-tamu-undangan.mp3|Tamu Undangan|https://muse.ai/files/1528776000309971/1003978619072281/rtou1rylvnenjqb3zynxx755/07-tamu-undangan.mp3|aacacef150d1d20da3fce2d5866f68652a6e83bde0354b53852f774bcd9a1400"
  "08-denok.mp3|Denok|https://muse.ai/files/1528776000309971/1126203516847228/iqwzk37r298cwq2773qygor3/08-denok.mp3|5d6695880b39b0de9648be83fd73e1b4d1417d83884de449ee27672be13ecca5"
  "09-ego-wong-tuo.mp3|Ego Wong Tuo|https://muse.ai/files/1528776000309971/1124064510664217/26pwgpcx15s245vh91vfoi1r/09-ego-wong-tuo.mp3|bc6682d555c225075f3a5d5925b2263ac9dc6834dd222aad8ab8080d176e5f49"
  "10-tunggal-eka.mp3|Tunggal Eka|https://muse.ai/files/1528776000309971/1534673088511511/el5yvw4u3jisy02s2zqd5y01/10-tunggal-eka.mp3|ad9b4408948ac2720374515bc51a440a8ca643c35a374ff4bb2ae62dfacd8fb7"
  "11-rasah-bali.mp3|Rasah Bali|https://muse.ai/files/1528776000309971/1506756531413416/q58hui7zz7vmqnb0pcpj2tl7/11-rasah-bali.mp3|5a28e5e246bf9e42f8c79606d40dd314edb138c81c68edd1857abc87085f4541"
  "12-nemen.mp3|Nemen|https://muse.ai/files/1528776000309971/1598001485693006/upbmiu6cig3u2f8o37dlwjqo/12-nemen.mp3|88cfc44b16701582c08600226f56d2e93bc6d627e2d02c3ba58e7efa012622fe"
)
FOOTAGE="footage-puncak.mp4|Footage Puncak kebun teh|https://muse.ai/files/1528776000309971/1897509981286527/olma0quhpzcc59344h804m7m/f2dfab0b9da937643d3856679acd6dd0d41315b98c23c5d17c90b4c58dcd53f7.mp4|f2dfab0b9da937643d3856679acd6dd0d41315b98c23c5d17c90b4c58dcd53f7"

mkdir -p "$OUTPUT_DIR" "$WORK_DIR"
log() { echo "[full-album-12] $*"; }

# --- 1. Cek murah di awal -----------------------------------------------------
bash -n "$0" || { echo "sintaks script rusak" >&2; exit 1; }
for cmd in ffmpeg ffprobe curl sha256sum python3; do
  command -v "$cmd" >/dev/null || { echo "$cmd tidak ada di runner" >&2; exit 1; }
done
python3 -c "import sys; print('[full-album-12] python OK')" || exit 1
FILTERS="$(ffmpeg -hide_banner -filters 2>/dev/null)"
for f in scale crop format fps overlay colorkey colorchannelmixer asplit volume highpass bass treble showcqt; do
  grep -qw "$f" <<<"$FILTERS" || { echo "filter ffmpeg '$f' tidak tersedia" >&2; exit 1; }
done
ENCODERS="$(ffmpeg -hide_banner -encoders 2>/dev/null)"
for e in libx264 aac; do
  grep -qw "$e" <<<"$ENCODERS" || { echo "encoder ffmpeg '$e' tidak tersedia" >&2; exit 1; }
done
[ "${#FILES[@]}" -eq 12 ] || { echo "jumlah lagu bukan 12" >&2; exit 1; }
ffmpeg -version | head -1
log "Cek awal OK: 12 lagu + footage Puncak + visualizer showcqt kuning-emas"

# --- 2. Unduh + verifikasi checksum -------------------------------------------
download_one() {
  local entry="$1" name title url sha dest actual
  IFS='|' read -r name title url sha <<<"$entry"
  dest="$WORK_DIR/$name"
  if [ -s "$dest" ] && [ "$(sha256sum "$dest" | cut -d' ' -f1)" = "$sha" ]; then
    log "Sudah ada & checksum OK: $name ($title)"; return 0
  fi
  log "Unduh $name ($title)..."
  curl -sL --fail --retry 3 --retry-delay 5 -o "$dest" "$url" \
    || { echo "ERROR unduh $name gagal (hosting kedaluwarsa 2026-12-17 15:34 UTC?)" >&2; return 1; }
  actual="$(sha256sum "$dest" | cut -d' ' -f1)"
  [ "$actual" = "$sha" ] || { echo "ERROR checksum $name tidak cocok: $actual" >&2; return 1; }
  log "OK $name: $(du -h "$dest" | cut -f1), checksum cocok"
}
for entry in "${FILES[@]}"; do download_one "$entry"; done
download_one "$FOOTAGE"

# --- 3. Durasi, daftar concat, chapters ---------------------------------------
dur() { ffprobe -v error -show_entries format=duration -of csv=p=0 "$1"; }
CONCAT="$WORK_DIR/concat.txt"; META="$WORK_DIR/chapters.txt"
: > "$CONCAT"
{
  echo ";FFMETADATA1"
  echo "title=Lagu Jawa Terbaru 2026 - Full Album 12 Lagu Viral"
} > "$META"
TOTAL=0
for entry in "${FILES[@]}"; do
  IFS='|' read -r name title url sha <<<"$entry"
  d="$(dur "$WORK_DIR/$name")"
  [ -n "$d" ] || { echo "ERROR durasi $name kosong" >&2; exit 1; }
  start_ms="$(python3 -c "print(int(round($TOTAL*1000)))")"
  end_ms="$(python3 -c "print(int(round(($TOTAL+$d)*1000)))")"
  {
    echo "[CHAPTER]"
    echo "TIMEBASE=1/1000"
    echo "START=$start_ms"
    echo "END=$end_ms"
    echo "title=$title"
  } >> "$META"
  echo "file '$name'" >> "$CONCAT"
  log "$title: ${d} dtk (mulai ${TOTAL} dtk)"
  TOTAL="$(python3 -c "print($TOTAL+$d)")"
done
log "Total durasi audio: ${TOTAL} dtk"

# --- 4. Render footage loop + visualizer + audio gabungan ---------------------
# Footage 10 dtk di-loop (-stream_loop -1) sampai audio 12 lagu habis
# (-shortest + overlay shortest=1). Visualizer nomor 1 pilihan bro:
# showcqt bar spektrum musikal kuning-emas dari audio yang sama
# (asplit; khusus visualizer: highpass 80Hz, bass -6, treble +6,
# volume +9dB biar bar hidup), s=480x120 bar bersih tanpa sonogram/
# axis, di-scale neighbor ke 760x120 biar bar lebih tebal,
# cscheme emas kedua kanal, colorkey buang latar hitamnya jadi
# transparan penuh (tanpa pita hitam), alpha 0.9, overlay tengah
# bawah (x=260,y=580), footage Puncak tidak terganggu.
# Sudah dites frame lokal 6 dtk: cocok contoh yang dipilih bro.
ffmpeg -y -hide_banner -loglevel warning -stats \
  -stream_loop -1 -i "$WORK_DIR/footage-puncak.mp4" \
  -f concat -safe 0 -i "$CONCAT" \
  -i "$META" \
  -filter_complex "[0:v]scale=1280:720:force_original_aspect_ratio=increase,crop=1280:720,fps=24[bg];[1:a]asplit=2[aout][avis];[avis]highpass=f=80,bass=g=-6,treble=g=6,volume=9dB,showcqt=s=480x120:fps=24:bar_h=120:axis_h=0:sono_h=0:axis=0:bar_v=20:bar_g=1.5:tc=0.3:count=6:basefreq=50:endfreq=12000:cscheme=1|0.85|0.2|1|0.85|0.2,scale=760:120:flags=neighbor,format=rgba,colorkey=0x000000:0.15:0.1,colorchannelmixer=aa=0.9[viz];[bg][viz]overlay=x=260:y=580:shortest=1,format=yuv420p[vout]" \
  -map "[vout]" -map "[aout]" -map_metadata 2 \
  -c:v libx264 -preset veryfast -crf 22 -r 24 -g 48 \
  -c:a aac -b:a 256k -ar 48000 -ac 2 \
  -shortest -movflags +faststart \
  "$OUT"

# --- 5. QC hasil: gagal terlihat kalau tidak pas ------------------------------
[ -s "$OUT" ] || { echo "ERROR hasil $OUT tidak terbentuk" >&2; exit 1; }
OUT_DUR="$(dur "$OUT")"
RES="$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "$OUT")"
log "Hasil: $OUT $(du -h "$OUT" | cut -f1), durasi ${OUT_DUR} dtk, resolusi $RES"
[ "$RES" = "1280,720" ] || { echo "ERROR resolusi bukan 1280x720: $RES" >&2; exit 1; }
python3 -c "
import sys
total, out = float('$TOTAL'), float('$OUT_DUR')
if abs(total - out) > 3:
    print(f'ERROR durasi hasil {out} dtk beda jauh dari total audio {total} dtk', file=sys.stderr); sys.exit(1)
print(f'[full-album-12] QC durasi OK: hasil {out:.1f} dtk vs audio {total:.1f} dtk')
"
sha256sum "$OUT"
log "SELESAI: $OUT siap di artifact output/"
