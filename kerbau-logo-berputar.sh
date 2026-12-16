#!/usr/bin/env bash
# kerbau-logo-berputar.sh — kerbau 2 layar PENUH (band hitam bawaan dibuang cropdetect) + visualizer penuh lebar + logo bulat subscribe BERPUTAR pelan di tengah nutupi sambungan, SUBSCRIBE + lonceng emas diam di bawahnya. Encode RINGAN 1280x720 crf26 veryfast maxrate2600k fps24 audio192k, perkiraan file <=~1,2GB biar upload lancar.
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
OUT="$OUTPUT_DIR/kerbau-logo-berputar.mp4"
CONTOH="$OUTPUT_DIR/kerbau-logo-berputar-contoh.mp4"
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
for f in split scale crop cropdetect rotate format setsar hflip hstack fps overlay colorkey colorchannelmixer asplit volume highpass bass treble showcqt; do
  grep -qw "$f" <<<"$FILTERS" || { echo "filter $f tidak tersedia" >&2; exit 1; }
done
ENCODERS="$(ffmpeg -hide_banner -encoders 2>/dev/null)"
for e in libx264 aac; do
  grep -qw "$e" <<<"$ENCODERS" || { echo "encoder $e tidak tersedia" >&2; exit 1; }
done
[ "${#FILES[@]}" -eq 12 ] || { echo "jumlah lagu bukan 12" >&2; exit 1; }
ffmpeg -version | head -1
log "Cek awal OK: cropdetect buang band hitam + 2 layar penuh + showcqt emas penuh lebar + logo berputar"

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
# --- 4b. Buang band hitam bawaan (penyebab QC #77 gagal) ---
CROP="$(for t in 10 60 300; do ffmpeg -hide_banner -ss $t -i "$SRC" -frames:v 30 -vf cropdetect=limit=24:round=2:reset=0 -f null - 2>&1 | grep -o 'crop=[0-9:]*' | tail -1; done | sort | uniq -c | sort -rn | head -1 | grep -o 'crop=[0-9:]*' | cut -d= -f2)"
[ -n "$CROP" ] || { echo "ERROR cropdetect kosong" >&2; exit 1; }
log "Crop konten asli (tanpa band hitam): crop=$CROP dari ${W}x${H}"
# Logo bulat + teks/lonceng (PNG transparan tertanam)
echo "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" | base64 -d > "$WORK_DIR/logo-bulat.png"
echo "iVBORw0KGgoAAAANSUhEUgAAAeAAAADcCAYAAACoG3L3AAAfdElEQVR4nO3de3gUVbrv8V+TCCSgXIwKaLjIZVAclKsBNlcdZUSF8TAwx40DKLpHGIYt4lFBURgOPM6BwSMXR0AH0XE4qHgBBEb2QfHMkQAiIGDkIgMkREAuiZBgQlL7j0r2AKnuXt2p7qpOvp/nqQeeVHXVW71W1dtVtWotCQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAASQp4HUAV1VBSL0mdJbWT1ExSY0mXS6otqVRSgaRCSWck5UrKLpu+lbRT0i5Jp+IdOMJKpLJtLqlLWawtL4i1jqRU2cd/nqT8sn8PStpRNm2XtC8OMQLVFgnYPSmS/rVs6iWphgvrPCJps6T/VzZ9Iak4yLYnSOojqZOkegbrLpadDDZLmilpb5DlGkh6UlIPSR1kn7zD+VH2CTxT0guScioZazDFZdv6QXZCOyLpkKQs2Unkc9nJpbK8LNtIdZM0WNJA2Um3MvZLWlE2bZB0/pL5bpZloexyPFM2HZT0taTdkr6StE32j5tIuHlc+L3euhlfJE7KrrvrJL0oqShO2wUkSbUkPSXpuCQrxtMPkl6SfSVTrpOkPZVc71lJYxz27XbZybMy6z4l6b+7GGsk03nZPwKekHStw/6F43XZmqop6WHZP3piFV+2pKdl3wGQ4l+W30t6Q3adNPkB5OZx4fd6G+/4gk3bZd8VAuKiu+xfyPGu6KdkX+nUV+UT5IXTzy/Yt2ayf4W7dULp53KskU5FkpbIPMF5XbYmApJ+JftKNV7xnZX0iuyrNq/KcrekoSG+l/pyt6597+G+hqu3bu9rZae9sh9vADE1VvatJK8q+g+S3nJ5ndn658GzxuV1n/Lwu7pwKpR9qy7U4xc/lG24K58mktb64Pv0cvoPOSemRT6Ize0pWL31477+L4cyAVzzjLyv5OUHpdvr7CU7CZ/3wf7Fclou+xbzpfxStgsdYivXX9IJH8Toh+moKt4xOOaDuGI1XVpv/bivewQjNMKK3CiFPjlKkho3bqx+/fqpc+fO6tSpkxo1aqR69eqpfv36CgQCKigoUGFhoU6ePKmcnBxlZ2fr4MGD2rVrl3bu3Km9e/eqpKQkDrtTweOSNkr6uxcbj7M1ku7VPxs/+alsT0q60uHvD0uaLyk53AoCgYA6duyobt26qVOnTmrZsqXS09PVoEEDpaSkKBAIKD8/X3l5eTp69Kh27typHTt2aNOmTdq8ebMsywq3Cb84K/sRxyZJTWU34KrKyuttY/lzXy3ZjTfzvA4EVUsH2a0Xg/7669evn7V8+XKruLjYqozCwkLrs88+s2bMmGENGDDAqlmzptGvz4yMDKP1z5w5M9g6ZspuRVth3uDBg43WPWHCBFdjDaaoqMjKz8+3srOzrW3btlkrVqywZs6caQ0bNsxq2rSp6a/12T4u20aX1L9xJvvUrl07a+7cudaRI0eijjE3N9dauHCh1bt377iUZUFBgXXs2DHrwIEDVmZmprV48WLrySeftPr27WslJSWZxHBc9m35jBgdF36st5XaVze0bds2WHxtBbgoSXZze8cK16BBA2vJkiVeVPRqm4DD+fLLL63Ro0dbtWvXDhdLP5+W7YUnsWGyX8MJuh833XSTtXLlStfj27p1qzVkyBDPyvL48ePWggULrObNm4crx7VKgAQcTgT1drQX8V2IBFw5brzPWF3cL6mj04wmTZpoy5YteuCBB+IcEkK55ZZbNG/ePH399dfq1KlTqEX/LH+XbWdJrynII6PLLrtM06ZN07Zt2zRgwADXN96hQwdNnTrV9fWaSktL08MPP6ysrCxNnTpVgUDQJ2d3SPqXOIYWExHU23+PU0iIERKwuaec/tigQQP97W9/0/XXXx/veGCoefPm2rBhg/r37x9skaZOf/RJ2V4haamky5xmpqWl6ZNPPtGkSZOUlJQU38jirFatWnr22We1ZMmSUPv6UDxjiiWDets6nvHAfSRgM7dKutFpxrRp09SuHe+e+11qaqreeOMNXXXVVcaf8UnZTleQHq2aNGmizz//XN27d49zSN4aNmyYnn766WCzq9Stz2jqLRIHCdjMf3P6409+8hM98sgj8Y4FUUpLSzO+leqTsm0t6TdOM+rXr6+1a9eqVatWcQ7JHyZOnKimTR1vXFQ5kdRbJBYSsJleTn8cMWKEkpPDvg2i7OxsTZ06VX379lV6errq1Kmj5ORkpaWlqU2bNrrtttv0xBNPaOnSpTpy5IjrweOfBg8ebHSr1idl+5jsxn8VLF68WDfddFNEK9u6daumTJminj17qkWLFkpNTdUVV1yhVq1aqXv37nrsscf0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" | base64 -d > "$WORK_DIR/subscribe-lonceng.png"
[ -s "$WORK_DIR/logo-bulat.png" ] && [ -s "$WORK_DIR/subscribe-lonceng.png" ] || { echo "ERROR logo gagal dibuat" >&2; exit 1; }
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
python3 -c "import sys; sys.exit(0 if 3500 < float('$TOTAL') < 3530 else 1)" || { echo "ERROR total audio di luar 58:37±13s: $TOTAL" >&2; exit 1; }

# --- 5. Filter: 2 layar penuh + showcqt emas lebar memanjang transparan ---
# Bar 1560x180: sumber showcqt 480x180 di-scale neighbor biar bar
# tebal, cscheme emas kedua kanal, colorkey buang latar hitam (tanpa
# band hitam), alpha 0.9, overlay tengah bawah x=180 y=880.
FILTER="[0:v]crop=${CROP},split=2[kiri0][kanan0];[kiri0]scale=640:720:force_original_aspect_ratio=increase,crop=640:720,setsar=1[kiri];[kanan0]hflip,scale=640:720:force_original_aspect_ratio=increase,crop=640:720,setsar=1[kanan];[kiri][kanan]hstack,setsar=1[bg];[1:a]asplit=2[aout][avis];[avis]highpass=f=80,bass=g=-6,treble=g=6,volume=9dB,showcqt=s=480x120:fps=24:bar_h=120:axis_h=0:sono_h=0:axis=0:bar_v=25:bar_g=1.5:tc=0.3:count=6:basefreq=50:endfreq=12000:cscheme=1|0.85|0.2|1|0.85|0.2,scale=1280:120:flags=neighbor,format=rgba,colorkey=0x000000:0.15:0.1,colorchannelmixer=aa=0.9[viz];[bg][viz]overlay=x=0:y=600:shortest=1[bgv];[3:v]scale=150:150,format=rgba,rotate=angle='t*0.6':ow=150:oh=150:c=none[logo];[bgv][logo]overlay=x=565:y=235:shortest=1[bgvl];[4:v]scale=240:110,format=rgba[txt];[bgvl][txt]overlay=x=520:y=390:shortest=1,format=yuv420p,setsar=1[vout]"

render() {
  local out="$1"; shift
  ffmpeg -y -v error -stats \
    -i "$SRC" -f concat -safe 0 -i "$CONCAT" -i "$META" -loop 1 -i "$WORK_DIR/logo-bulat.png" -loop 1 -i "$WORK_DIR/subscribe-lonceng.png" \
    -filter_complex "$FILTER" \
    -map "[vout]" -map "[aout]" -map_metadata 2 \
    -c:v libx264 -preset veryfast -crf 26 -maxrate 2600k -bufsize 5200k -r 24 -g 48 \
    -c:a aac -b:a 192k -ar 48000 -ac 2 \
    "$@" -movflags +faststart "$out"
}

# --- 6. Contoh 6 detik dulu, verifikasi 1920x1080 + ada audio ---
log "Render contoh 6 detik (cek frame visualizer)..."
render "$CONTOH" -t 6
CW="$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$CONTOH")"
CH="$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$CONTOH")"
CA="$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$CONTOH" | head -1 || true)"
[ "$CW" = "1280" ] && [ "$CH" = "720" ] || { echo "ERROR contoh bukan 1280x720: ${CW}x${CH}" >&2; exit 1; }
# QC anti-hitam: cropdetect contoh harus hampir selebar frame
CCROP="$(ffmpeg -hide_banner -ss 3 -i "$CONTOH" -frames:v 10 -vf cropdetect=limit=24:round=2:reset=0 -f null - 2>&1 | grep -o 'crop=[0-9:]*' | tail -1 | cut -d= -f2)"
CW2="${CCROP%%:*}"; log "QC contoh cropdetect: crop=$CCROP"
[ -n "$CW2" ] && [ "$CW2" -ge 1200 ] || { echo "ERROR contoh masih ada band hitam besar: crop=$CCROP" >&2; exit 1; }
[ -n "$CA" ] || { echo "ERROR contoh tidak ada audio" >&2; exit 1; }
log "Contoh OK: 1280x720, 2 layar penuh tanpa hitam + showcqt emas penuh lebar + logo berputar, audio ada"
if [ "${CONTOH_SAJA:-0}" = "1" ]; then
  ls -lh "$CONTOH"
  log "SELESAI CONTOH SAJA: $CONTOH — cek frame dulu, render penuh belum jalan"
  exit 0
fi

# --- 7. Render penuh 58:37 ---
log "Render penuh kerbau 2 layar + visualizer emas lebar memanjang, BATAS KERAS 3517s (58:37)..."
render "$OUT" -t 3517 -frames:v 84408

# --- 8. QC hasil ---
[ -s "$OUT" ] || { echo "ERROR hasil tidak ada" >&2; exit 1; }
OW="$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$OUT")"
OH="$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$OUT")"
ODUR="$(dur "$OUT")"
OA="$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$OUT" | head -1 || true)"
[ "$OW" = "1280" ] && [ "$OH" = "720" ] || { echo "ERROR hasil bukan 1280x720: ${OW}x${OH}" >&2; exit 1; }
[ -n "$OA" ] || { echo "ERROR hasil tidak ada audio" >&2; exit 1; }
python3 -c "
import sys
total, out = 3517.0, float('$ODUR')
print(f'[kerbau-viz] QC durasi target {total:.2f}s hasil {out:.2f}s selisih {abs(total-out):.2f}s')
sys.exit(0 if abs(total-out) < 3 else 1)
" || { echo "ERROR durasi hasil meleset" >&2; exit 1; }
ffmpeg -hide_banner -i "$OUT" -af loudnorm=print_format=json -f null - 2>&1 | tail -15 || true
ls -lh "$OUT" "$CONTOH"
log "SELESAI: $OUT (1280x720 ringan + logo berputar) + $CONTOH"
