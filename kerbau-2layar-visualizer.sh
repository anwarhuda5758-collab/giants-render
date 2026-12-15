#!/usr/bin/env bash
# kerbau-2layar-visualizer.sh — kerbau 2 layar PENUH + visualizer bagus.
# Visual: kiri normal 960x1080 penuh + kanan hflip mirror 960x1080 penuh,
# crop penuh (scale increase + crop), hstack = 1920x1080. TANPA blur/kotak.
# Visualizer: showcqt bar spektrum musikal kuning-emas nomor 1 pilihan bro,
# LEBAR MEMANJANG 1560x180 (atas permintaan bro "agak panjang / lebih
# lebar memanjang"), transparan penuh (colorkey, TANPA band/pita hitam),
# di tengah bawah (x=180, y=880, margin bawah 20px).
# Audio: kerbau1.mp4 asli TIDAK ada audionya, jadi visualizer digerakkan
# audio full album 12 lagu hasil mastering pitch +3 (durasi total sama
# persis dengan video kerbau: 58:37), urutan persis daftar bro, chapters
# per lagu. Audio keluar tidak diubah (sudah mastering -14 LUFS);
# EQ/volume +9dB hanya cabang visualizer.
# Hasil: output/kerbau-2layar-visualizer.mp4 (1920x1080, AAC 256k,
# faststart) + output/kerbau-2layar-visualizer-contoh.mp4 (6 detik,
# dirender dulu untuk cek frame sebelum render penuh).
# CONTOH_SAJA=1 berhenti setelah contoh 6 detik.
# Sumber lagu di-hosting sementara, kedaluwarsa 2026-12-17 15:34 UTC
# (23:34 WITA) — dispatch sebelum itu. Tanpa secret/token.
set -euo pipefail

OUTPUT_DIR="${OUTPUT_DIR:-output}"
WORK_DIR="${WORK_DIR:-work-kerbau-visualizer}"
SRC="$WORK_DIR/kerbau1.mp4"
OUT="$OUTPUT_DIR/kerbau-2layar-visualizer.mp4"
CONTOH="$OUTPUT_DIR/kerbau-2layar-visualizer-contoh.mp4"
FILE_ID="1jqOVMp0NY8xH3CXOxvvAjbUICRngyySB"
EXPECTED_SIZE=633414262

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

mkdir -p "$OUTPUT_DIR" "$WORK_DIR"
log() { echo "[kerbau-viz] $*"; }

# --- 1. Cek murah di awal ---
bash -n "$0" || { echo "sintaks rusak" >&2; exit 1; }
for cmd in ffmpeg ffprobe curl sha256sum python3; do
  command -v "$cmd" >/dev/null || { echo "$cmd tidak ada" >&2; exit 1; }
done
FILTERS="$(ffmpeg -hide_banner -filters 2>/dev/null)"
for f in split scale crop format setsar hflip hstack fps overlay colorkey colorchannelmixer asplit volume highpass bass treble showcqt; do
  grep -qw "$f" <<<"$FILTERS" || { echo "filter $f tidak tersedia" >&2; exit 1; }
done
ENCODERS="$(ffmpeg -hide_banner -encoders 2>/dev/null)"
for e in libx264 aac; do
  grep -qw "$e" <<<"$ENCODERS" || { echo "encoder $e tidak tersedia" >&2; exit 1; }
done
[ "${#FILES[@]}" -eq 12 ] || { echo "jumlah lagu bukan 12" >&2; exit 1; }
ffmpeg -version | head -1
log "Cek awal OK: 2 layar penuh + showcqt emas lebar 1560x180 transparan"

# --- 2. Unduh kerbau dari Drive + verifikasi ukuran & magic ---
if [ ! -s "$SRC" ] || [ "$(stat -c%s "$SRC")" != "$EXPECTED_SIZE" ]; then
  log "Unduh kerbau1.mp4 dari Drive (633 MB)..."
  curl -sL --fail --retry 3 --retry-delay 5 \
    -o "$SRC" \
    "https://drive.usercontent.google.com/download?id=${FILE_ID}&export=download&confirm=t" \
    || { echo "ERROR unduh Drive gagal" >&2; exit 1; }
fi
SIZE="$(stat -c%s "$SRC")"
[ "$SIZE" = "$EXPECTED_SIZE" ] || { echo "ERROR ukuran tidak cocok: $SIZE != $EXPECTED_SIZE (halaman login/kuota?)" >&2; exit 1; }
MAGIC="$(head -c 12 "$SRC" | tail -c 8)"
case "$MAGIC" in *ftyp*) ;; *) echo "ERROR bukan MP4: magic=$MAGIC" >&2; exit 1;; esac
log "Kerbau OK: $SIZE byte, MP4 valid"

# --- 3. Unduh 12 lagu + verifikasi checksum ---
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

# --- 4. Probe + concat + chapters ---
dur() { ffprobe -v error -show_entries format=duration -of csv=p=0 "$1"; }
W="$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$SRC")"
H="$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$SRC")"
VDUR="$(dur "$SRC")"
log "Kerbau asli: ${W}x${H}, durasi ${VDUR}s (tanpa audio, visualizer dari lagu)"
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
  TOTAL="$(python3 -c "print($TOTAL+$d)")"
done
log "Total durasi audio 12 lagu: ${TOTAL}s"

# --- 5. Filter: 2 layar penuh + showcqt emas lebar memanjang transparan ---
# Bar 1560x180: sumber showcqt 480x180 di-scale neighbor biar bar
# tebal, cscheme emas kedua kanal, colorkey buang latar hitam (tanpa
# band hitam), alpha 0.9, overlay tengah bawah x=180 y=880.
FILTER="[0:v]split=2[kiri0][kanan0];[kiri0]scale=960:1080:force_original_aspect_ratio=increase,crop=960:1080,setsar=1[kiri];[kanan0]hflip,scale=960:1080:force_original_aspect_ratio=increase,crop=960:1080,setsar=1[kanan];[kiri][kanan]hstack,setsar=1[bg];[1:a]asplit=2[aout][avis];[avis]highpass=f=80,bass=g=-6,treble=g=6,volume=9dB,showcqt=s=480x180:fps=30:bar_h=180:axis_h=0:sono_h=0:axis=0:bar_v=25:bar_g=1.5:tc=0.3:count=6:basefreq=50:endfreq=12000:cscheme=1|0.85|0.2|1|0.85|0.2,scale=1560:180:flags=neighbor,format=rgba,colorkey=0x000000:0.15:0.1,colorchannelmixer=aa=0.9[viz];[bg][viz]overlay=x=180:y=880:shortest=1,format=yuv420p,setsar=1[vout]"

render() {
  local out="$1"; shift
  ffmpeg -y -v error -stats \
    -i "$SRC" -f concat -safe 0 -i "$CONCAT" -i "$META" \
    -filter_complex "$FILTER" \
    -map "[vout]" -map "[aout]" -map_metadata 2 \
    -c:v libx264 -preset medium -crf 20 -r 30 -g 60 \
    -c:a aac -b:a 256k -ar 48000 -ac 2 \
    "$@" -movflags +faststart "$out"
}

# --- 6. Contoh 6 detik dulu, verifikasi 1920x1080 + ada audio ---
log "Render contoh 6 detik (cek frame visualizer)..."
render "$CONTOH" -t 6
CW="$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$CONTOH")"
CH="$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$CONTOH")"
CA="$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$CONTOH" | head -1 || true)"
[ "$CW" = "1920" ] && [ "$CH" = "1080" ] || { echo "ERROR contoh bukan 1920x1080: ${CW}x${CH}" >&2; exit 1; }
[ -n "$CA" ] || { echo "ERROR contoh tidak ada audio" >&2; exit 1; }
log "Contoh OK: 1920x1080, 2 layar penuh + showcqt emas 1560x180, audio ada"
if [ "${CONTOH_SAJA:-0}" = "1" ]; then
  ls -lh "$CONTOH"
  log "SELESAI CONTOH SAJA: $CONTOH — cek frame dulu, render penuh belum jalan"
  exit 0
fi

# --- 7. Render penuh 58:37 ---
log "Render penuh kerbau 2 layar + visualizer emas lebar memanjang..."
render "$OUT" -shortest

# --- 8. QC hasil ---
[ -s "$OUT" ] || { echo "ERROR hasil tidak ada" >&2; exit 1; }
OW="$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$OUT")"
OH="$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$OUT")"
ODUR="$(dur "$OUT")"
OA="$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$OUT" | head -1 || true)"
[ "$OW" = "1920" ] && [ "$OH" = "1080" ] || { echo "ERROR hasil bukan 1920x1080: ${OW}x${OH}" >&2; exit 1; }
[ -n "$OA" ] || { echo "ERROR hasil tidak ada audio" >&2; exit 1; }
python3 -c "
import sys
total, out = float('$TOTAL'), float('$ODUR')
print(f'[kerbau-viz] QC durasi audio {total:.2f}s hasil {out:.2f}s selisih {abs(total-out):.2f}s')
sys.exit(0 if abs(total-out) < 3 else 1)
" || { echo "ERROR durasi hasil meleset" >&2; exit 1; }
ffmpeg -hide_banner -i "$OUT" -af loudnorm=print_format=json -f null - 2>&1 | tail -15 || true
ls -lh "$OUT" "$CONTOH"
log "SELESAI: $OUT (1920x1080 + visualizer) + $CONTOH"
