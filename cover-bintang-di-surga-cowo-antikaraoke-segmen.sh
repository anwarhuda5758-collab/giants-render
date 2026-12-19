#!/usr/bin/env bash
# =============================================================================
# cover-bintang-di-surga-cowo-antikaraoke-segmen.sh — SATU SEGMEN cover
# Bintang di Surga clone COWO REVISI ANTI-KARAOKE V3 NGEBAS SERAK TENGGOROKAN
# (verdict Anwar 19 Des 19:48 WITA masih seperti karaoke; revisi v1
# hasil bintang-penuh-cowo-antikaraoke 20:43 WITA: cewe deep disimpan,
# cowo masih perlu revisi lagi; tambahan Anwar 20:44 WITA: suaranya
# lebih ngebas lagi, lebih serak tenggorokan lagi). Script TERPISAH:
# standar terbit cover-bintang-di-surga-segmen.sh commit 580015f dan
# https://youtu.be/6wonqo_o340 TIDAK diubah sebelum Anwar menilai revisi.
# Dijalankan PARALEL 3 job lewat
# workflow Render Pro Paralel (matrix daftar, max-parallel 6).
# Segmen ditentukan env NAMA dari workflow (bintang-seg1..3):
#   seg1 0-73,04s | seg2 73,04-146,04s | seg3 146,04-219,04s
# Tiap job: Demucs+RVC pitch 0 index 0,80 protect 0,5+mix profil vokal Anwar: register medium-tinggi, resonansi dada dominan, bold gritty smoky, power agresif, artikulasi tegas, vibrato sedang ekspresif, belting lantang, dinamika kontras lembut-meledak, ekspresi berani emosional penuh tenaga, fiber tebal + NGEBAS SERAK TENGGOROKAN V3 (formant turun 21%, lowshelf 110Hz +8,0, dada 200/320Hz +6,2/+4,6, cabang fiber 120-2800Hz -5,5dB saturasi serak 0,58/1,02, double badan -4,5dB, grit utama 0,62/1,05) + ANTI-KARAOKE V2 diperdalam: clone lebih duduk menyatu di musik, napas vokal asli perekat lebih kuat, SATU bus pantulan bersama lebih mengalir clone/asli/musik, pocket halus, sidechain sangat lembut panjang, glue bersama lebih menyatukan, transisi verse-chorus diperhalus 55-75s, anti-sumbing+visual senja
# untuk segmennya, dengan pad konteks 2 detik di kedua sisi (kecuali ujung
# lagu) supaya sambungan mulus; hasil audio segmen dilebihkan ekor 0,2s
# untuk crossfade saat gabung. TANPA loudnorm per segmen: mix diturunkan
# -13,6 dB kompensasi anti-karaoke v2 + kompensasi vokal v3
# terukur proxy lokal (lihat blok mix); mastering loudnorm -14 LUFS tetap sekali di gabungan)
# dilakukan SEKALI di hasil gabungan oleh gabung-cover-bintang-paralel.sh.
# Visual memakai waktu global (hue/vinyl/zoom/animasi/progress offset
# segmen) supaya sambungan tidak melompat. 25fps + bitrate ~2,9 Mbps
# mengikuti gate QC Pro Render Pro Paralel (durasi segmen >=55s).
# Hasil per job: output/bintang-segN.mp4 + output/bintang-segN-mix.wav +
# frame jpg. JANGAN dispatch script ini lewat workflow Render biasa
# tanpa NAMA; pakai Render Pro Paralel dengan daftar 3 segmen.
# =============================================================================
set -euo pipefail

MODEL_URL="${MODEL_URL:-https://drive.usercontent.google.com/download?id=11WKtOZ3Ir8lrzCnApPeCzM5s9GdrvidP&export=download&confirm=t}"
MODEL_SHA256="${MODEL_SHA256:-84a90cd9e87fd6389960e9c60b2c7b0feb3e0d5bde0f98be1d5b6d04b3ee4057}"
MODEL_SIZE="${MODEL_SIZE:-55226660}"
INDEX_URL="${INDEX_URL:-https://drive.usercontent.google.com/download?id=1fC3fj4lfvgVCZxBnmI03L8XaujjwDTnd&export=download&confirm=t}"
INDEX_SHA256="${INDEX_SHA256:-2fc2b2cca53c83d57f8f3c988957184566ce18123b47e282c6d3541608b3f8fb}"
INDEX_SIZE="${INDEX_SIZE:-87952619}"
AUDIO_URL="${AUDIO_URL:-https://drive.usercontent.google.com/download?id=1RgRBy6x1aHQvwFoT_8PmVrekPlvEJQq3&export=download&confirm=t}"
AUDIO_SHA256="${AUDIO_SHA256:-c595dd8abf6e826f3ba94f4cb73200b2c86b907ecf4e0456143c03dfdc5bedd2}"
AUDIO_SIZE="${AUDIO_SIZE:-3563136}"
COVER_ID="${COVER_ID:-1ojlms4Tnk-2yocnTeTdcFZnrmUs4pD1J}"
COVER_SIZE="${COVER_SIZE:-548326}"
COVER_SHA256="${COVER_SHA256:-6822476c8b7925760ce36a89ecc7af5db5fa50ce13f7bd2fc24aff446a0de5f3}"
RVC_COMMIT="${RVC_COMMIT:-81eed5e8f68b6bed1789f682fe78cdd324495afc}"
HF_REVISION="${HF_REVISION:-e6d0c1a17da07c33557852f9dfa2bd44cc75737d}"

WORK="${WORK:-$PWD/cover-bintang-work}"
OUT="${OUT:-$PWD/output}"
mkdir -p "$WORK" "$OUT"
# ---- Pilihan segmen dari env NAMA workflow Render Pro Paralel -------------
case "${NAMA:-}" in
  bintang-seg1) SEG_IDX=1; SEG_START=0;      SEG_DUR=73.04 ;;
  bintang-seg2) SEG_IDX=2; SEG_START=73.04;  SEG_DUR=73 ;;
  bintang-seg3) SEG_IDX=3; SEG_START=146.04; SEG_DUR=73 ;;
  *) echo "ABORT: NAMA harus bintang-seg1..bintang-seg3, dapat: ${NAMA:-kosong}"; exit 1 ;;
esac
TOTAL_DUR=219.04
PAD=2
TAIL=0.2
[ "$SEG_IDX" = "3" ] && TAIL=0
PROC_START="$(python3 -c "print(max(0.0, $SEG_START-$PAD))")"
PAD_LEFT="$(python3 -c "print($SEG_START-$PROC_START)")"
PROC_DUR="$(python3 -c "print($PAD_LEFT+$SEG_DUR+($SEG_IDX<3 and $PAD or 0))")"
ANIM_OFF="$(python3 -c "print($SEG_START % 10)")"
SEG_FRAMES="$(python3 -c "import math; print(math.ceil($SEG_DUR*25))")"
TOTAL_FRAMES=5476
FRAME_OFF="$(python3 -c "print(round($SEG_START*25))")"
export SEG_IDX SEG_START SEG_DUR TOTAL_DUR PROC_START PAD_LEFT PROC_DUR ANIM_OFF
START_TS="$(date +%s)"
STAGE="setup"
stage() { STAGE="$1"; echo "== [$STAGE] elapsed=$(( $(date +%s) - START_TS ))s =="; }
log() { echo "[cover-bintang] $*"; }

package_output() {
  rc=$?
  trap - EXIT
  set +e
  mkdir -p "$OUT"
  echo "exit_code=$rc stage_terakhir=$STAGE segmen=$SEG_IDX start=$SEG_START dur=$SEG_DUR elapsed=$(( $(date +%s) - START_TS ))s" | tee "$OUT/STATUS-seg$SEG_IDX.txt"
  ls -lh "$OUT" || true
  exit "$rc"
}
trap package_output EXIT

# ---- 0. Validasi input sebelum unduhan apa pun ------------------------------
for v in MODEL_URL MODEL_SHA256 INDEX_URL INDEX_SHA256 AUDIO_URL AUDIO_SHA256 COVER_ID COVER_SHA256; do
  case "${!v}" in
    ''|ISI_*|*PLACEHOLDER*) echo "ABORT: $v belum diisi."; exit 1 ;;
  esac
done
for h in "$MODEL_SHA256" "$INDEX_SHA256" "$AUDIO_SHA256" "$COVER_SHA256"; do
  [ "${#h}" = "64" ] || { echo "ABORT: sha256 harus 64 hex"; exit 1; }
done
for cmd in ffmpeg ffprobe curl python3 git; do
  command -v "$cmd" >/dev/null || { echo "ABORT: $cmd tidak ada"; exit 1; }
done
FILTERS="$(ffmpeg -hide_banner -filters 2>/dev/null)"
for f in scale crop fps setsar format overlay colorkey colorchannelmixer asplit \
         volume highpass lowshelf equalizer vibrato asoftclip acompressor \
         deesser lowpass aecho adelay alimiter sidechaincompress amix apad showcqt \
         loudnorm aresample drawtext drawbox rotate hue zoompan loop trim setpts; do
  grep -qw "$f" <<<"$FILTERS" || { echo "ABORT: filter $f tidak tersedia"; exit 1; }
done
FONT=""
for cand in /usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf \
            /usr/share/fonts/truetype/noto/NotoSans-Bold.ttf \
            /usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf; do
  [ -f "$cand" ] && { FONT="$cand"; break; }
done
[ -n "$FONT" ] || { echo "ABORT: font bold tidak ditemukan"; exit 1; }
export FONT WORK
log "Cek awal OK, font $FONT"

download_checked() { # url dest size sha256 label
  echo "-- unduh $5"
  curl -fL --retry 3 -o "$2" "$1"
  actual_size="$(stat -c%s "$2")"
  [ "$actual_size" = "$3" ] || { echo "ABORT $5: ukuran $actual_size != $3"; exit 1; }
  echo "$4  $2" | sha256sum -c - || { echo "ABORT $5: sha256 tidak cocok"; exit 1; }
}

cd "$WORK"

# ---- 1. Preflight RVC SEBELUM unduh model besar (pelajaran Render #90) -----
stage "preflight-rvc"
if [ ! -d rvc/.git ]; then
  git init -q rvc && cd rvc
  git remote add origin https://github.com/RVC-Project/Retrieval-based-Voice-Conversion-WebUI.git
  git fetch -q --depth 1 origin "$RVC_COMMIT"
  git checkout -q FETCH_HEAD
  cd ..
fi
cd rvc
[ "$(git rev-parse HEAD)" = "$RVC_COMMIT" ] || { echo "ABORT: commit RVC tidak cocok pin"; exit 1; }
[ -f infer/cli.py ] || { echo "ABORT: infer/cli.py tidak ditemukan"; exit 1; }
for arg in --model --input --output --pitch --f0-method --index --index-rate --protect --rms-mix-rate --resample-sr --overwrite; do
  grep -q -- "\"$arg\"" infer/cli.py || { echo "ABORT: argumen $arg tidak ada di infer/cli.py"; exit 1; }
done
echo "Preflight OK: infer/cli.py + argumen terverifikasi."
cd "$WORK"

stage "unduh-input"
download_checked "$MODEL_URL" vocalset-f8-wanita_e16_s832.pth "$MODEL_SIZE" "$MODEL_SHA256" "model e16"
download_checked "$INDEX_URL" added_IVF713_Flat_nprobe_1_vocalset-f8-wanita_v2.index "$INDEX_SIZE" "$INDEX_SHA256" "index"
download_checked "$AUDIO_URL" bintang-di-surga-sumber.m4a "$AUDIO_SIZE" "$AUDIO_SHA256" "audio Bintang di Surga penuh"
download_checked "https://drive.usercontent.google.com/download?id=$COVER_ID&export=download&confirm=t" sampul-senja-nyata.jpg "$COVER_SIZE" "$COVER_SHA256" "sampul senja nyata"
ADUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 bintang-di-surga-sumber.m4a)"
log "Durasi sumber penuh: ${ADUR}s (target tercek 219.057s)"
python3 -c "import sys; sys.exit(0 if 210 < float('$ADUR') < 228 else 1)" \
  || { echo "ABORT: durasi sumber ${ADUR}s di luar rentang lagu penuh"; exit 1; }
DUR="$TOTAL_DUR"
export DUR
CDIM="$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 sampul-senja-nyata.jpg)"
[ "$CDIM" = "1200,1200" ] || { echo "ABORT: sampul bukan 1200x1200: $CDIM"; exit 1; }

stage "install-dependensi"
sudo apt-get update -qq
sudo apt-get install -y -qq ffmpeg unzip libsndfile1 libportaudio2 python3.12-venv >/dev/null
python3.12 -m venv .venv
# shellcheck disable=SC1091
source .venv/bin/activate
python -m pip install -q --upgrade pip setuptools wheel
cd rvc
export PYTHONPATH="$PWD${PYTHONPATH:+:$PYTHONPATH}"
grep -vE '^--(extra-)?index-url' requirments_cpu_py312.txt > /tmp/req-cpu.txt
python -m pip install -q -r /tmp/req-cpu.txt \
  --index-url https://pypi.org/simple \
  --extra-index-url https://download.pytorch.org/whl/cpu
python -m pip install -q "huggingface_hub>=0.24" "demucs>=4.0" pillow
python -c "import torch; print('torch', torch.__version__, 'cuda?', torch.cuda.is_available())"

stage "unduh-pretrained"
mkdir -p assets/weights assets/indices logs
hf download lj1995/VoiceConversionWebUI --revision "$HF_REVISION" \
  --include "hubert_base/*" --local-dir assets >/dev/null
hf download lj1995/VoiceConversionWebUI rmvpe.pt --revision "$HF_REVISION" \
  --local-dir assets/rmvpe >/dev/null
for f in assets/hubert_base/pytorch_model.bin assets/hubert_base/config.json \
         assets/hubert_base/preprocessor_config.json assets/rmvpe/rmvpe.pt; do
  [ -s "$f" ] || { echo "ABORT: file pretrained hilang: $f"; exit 1; }
done
cp "$WORK/vocalset-f8-wanita_e16_s832.pth" assets/weights/
cp "$WORK/added_IVF713_Flat_nprobe_1_vocalset-f8-wanita_v2.index" assets/indices/
export weight_root="$PWD/assets/weights"
export index_root="$PWD/logs"
export outside_index_root="$PWD/assets/indices"
export rmvpe_root="$PWD/assets/rmvpe"

stage "audio-segmen"
ffmpeg -v error -y -ss "$PROC_START" -t "$PROC_DUR" -i "$WORK/bintang-di-surga-sumber.m4a" -ar 44100 -ac 2 "$WORK/full.wav"
ffprobe -v error -show_entries format=duration -of csv=p=0 "$WORK/full.wav"
log "Segmen $SEG_IDX global $SEG_START +$SEG_DUR, proses $PROC_START +$PROC_DUR (pad kiri $PAD_LEFT)"

stage "demucs-segmen"
python -m demucs --two-stems vocals -n htdemucs -o "$WORK/separated" "$WORK/full.wav"
VOCALS="$WORK/separated/htdemucs/full/vocals.wav"
INST="$WORK/separated/htdemucs/full/no_vocals.wav"
[ -s "$VOCALS" ] && [ -s "$INST" ] || { echo "ABORT: hasil Demucs tidak lengkap"; find "$WORK/separated" -type f; exit 1; }

stage "potong-vokal-chunk"
CHUNK_DIR="$WORK/chunks"; mkdir -p "$CHUNK_DIR"; rm -f "$CHUNK_DIR"/*.wav
ffmpeg -v error -y -i "$VOCALS" -ac 1 -ar 48000 -c:a pcm_s16le "$WORK/vokal-norm.wav"
ffmpeg -v error -y -i "$WORK/vokal-norm.wav" -f segment -segment_time 30 \
  -c:a pcm_s16le "$CHUNK_DIR/in-%03d.wav"
mapfile -t CHUNKS < <(ls "$CHUNK_DIR"/in-*.wav)
if [ "${#CHUNKS[@]}" -gt 1 ]; then
  LAST="${CHUNKS[-1]}"; PREV="${CHUNKS[-2]}"
  LAST_DUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$LAST")"
  if awk -v d="$LAST_DUR" 'BEGIN{exit !(d<1.5)}'; then
    printf "file '%s'\nfile '%s'\n" "$PREV" "$LAST" > "$WORK/merge-last.txt"
    ffmpeg -v error -y -f concat -safe 0 -i "$WORK/merge-last.txt" -c:a pcm_s16le "$WORK/merged.wav"
    mv "$WORK/merged.wav" "$PREV"; rm -f "$LAST"
  fi
fi
echo "Potongan vokal: $(ls "$CHUNK_DIR"/in-*.wav | wc -l)"

stage "instrumental-nada-asli-pitch0"
# Revisi kemiripan Anwar: pitch RVC 0 (bukan -2) supaya nada pria
# sumber terbawa apa adanya; instrumental TIDAK ditranspose agar
# kunci vokal dan musik tetap selaras di nada asli lagu.
INST_ASLI="$WORK/instrumental-nada-asli.wav"
echo "tanpa transpose (pitch 0, nada asli)" > "$WORK/transpose-method.txt"
ffmpeg -v error -y -i "$INST" -ar 44100 -ac 2 -c:a pcm_s16le "$INST_ASLI"
[ -s "$INST_ASLI" ] || { echo "ABORT: instrumental nada asli kosong"; exit 1; }
IDUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$INST_ASLI")"
echo "Instrumental pitch 0: $(cat "$WORK/transpose-method.txt") durasi=${IDUR}s target ${PROC_DUR}s"
awk -v d="$IDUR" -v t="$PROC_DUR" 'BEGIN{diff=d-t; if(diff<0)diff=-diff; exit !(diff<0.5)}' \
  || { echo "ABORT: durasi instrumental menyimpang"; exit 1; }

stage "rvc-inferensi-pitch0-artikulasi-terbuka"
rm -f "$CHUNK_DIR"/out-*.wav
i=0; total=$(ls "$CHUNK_DIR"/in-*.wav | wc -l)
for src in "$CHUNK_DIR"/in-*.wav; do
  i=$((i+1)); dst="${src/in-/out-}"
  echo "RVC pitch 0 index 0.80 protect 0.5 rms-mix 0.15 $i/$total: $(basename "$src") -> $(basename "$dst")"
  python -m infer.cli \
    --model vocalset-f8-wanita_e16_s832.pth \
    --pitch 0 \
    --f0-method rmvpe \
    --index "$PWD/assets/indices/added_IVF713_Flat_nprobe_1_vocalset-f8-wanita_v2.index" \
    --index-rate 0.80 \
    --protect 0.5 \
    --rms-mix-rate 0.15 \
    --resample-sr 0 \
    --overwrite \
    --input "$src" \
    --output "$dst"
  [ -s "$dst" ] || { echo "ABORT: hasil RVC kosong: $dst"; exit 1; }
done
: > "$WORK/concat-clone.txt"
for f in "$CHUNK_DIR"/out-*.wav; do echo "file '$f'" >> "$WORK/concat-clone.txt"; done
ffmpeg -v error -y -f concat -safe 0 -i "$WORK/concat-clone.txt" -c:a pcm_s16le "$WORK/vokal-clone-melayu-b.wav"
[ -s "$WORK/vokal-clone-melayu-b.wav" ] || { echo "ABORT: vokal clone kosong"; exit 1; }
ffprobe -v error -show_entries format=duration -of csv=p=0 "$WORK/vokal-clone-melayu-b.wav"

stage "mix-cowo-antikaraoke-v3-ngebas-serak-tenggorokan-fiber-tebal-belting"
# Profil vokal Anwar 19 Des 09:36 WITA dipakai persis:
#   Register medium hingga tinggi; resonansi kuat dominan dada;
#   warna bold, gritty, sedikit smoky; power kuat agresif;
#   artikulasi tegas jelas; vibrato sedang ekspresif; belting
#   kuat lantang; falsetto bukan ciri utama; dinamika kontras
#   lembut-meledak; ekspresi berani emosional penuh tenaga.
# Keluhan 19 Des 09:51 WITA: kurang tebal suara vokalnya.
# Versi tebal lagi (formant -12%, double -8,5dB) terbit
# 19 Des 13:20 WITA https://youtu.be/bap6CfB6YTI, lalu
# Anwar 13:24 WITA: tambah lebih tebal lagi fibernya;
# versi fiber itu lalu Anwar 13:41 WITA: tambahkan
# lebih tebal. Penebalan serat/fiber revisi ini:
# 1) Formant diturunkan 18% (sebelumnya 15%): rubberband
#    pitch 0,82 shifted + 1,2195122 preserved bila tersedia,
#    nada akhir tetap pitch 0 selaras musik.
# 2) Resonansi dada/tenggorokan bawah diperkuat: highpass
#    65Hz, lowshelf 130Hz +6,4, 200Hz +4,8, 320Hz +3,6,
#    470Hz +2,0dB. Anti-mendem/sumbing dipertegas lagi:
#    620Hz -2,2, nasal 900Hz -2,4, 1200Hz -2,8, 1400Hz
#    -1,4dB, presence artikulasi 2,5kHz +2,4, 3kHz +3,4,
#    4,5kHz +1,4dB, de-esser 0,35, lowpass 8,5kHz smoky.
# 3) Cabang FIBER dinaikkan: vokal yang sama di-bandpass
#    140-2400Hz (highpass+lowpass), saturasi harmonik
#    asoftclip tanh threshold 0,66 param 0,88, level -7,5dB
#    (sebelumnya -10dB),
#    TANPA delay supaya serat padat di tengah tanpa chorus
#    aneh. Ini yang menebalkan tekstur serat suara.
# 4) Double badan dinaikkan lagi: highpass 100Hz, lowpass
#    1150Hz, delay stereo 9|13ms, saturasi harmonik bawah
#    threshold 0,68 param 0,78, level -6dB (sebelumnya
#    -7,5dB), dicampur sebelum reverb bersama cabang fiber.
# 5) Grit halus terkendali cabang utama: saturasi tanh
#    threshold 0,70 param 0,90, kompresor vokal -20dB
#    ratio 2,8 attack 20ms release 280ms makeup 1,7.
#    Kompensasi -8,8dB terukur tes lokal proxy sumber
#    metode sama lama vs baru (lihat laporan revisi):
#    mix chorus baru sedikit di atas lama supaya fiber
#    terasa tanpa level melonjak, band dada/fiber naik
#    relatif terhadap nasal, artikulasi terjaga.
# 6) ANTI-KARAOKE V2 LEBIH MENYATU (verdict Anwar 19 Des 20:43
#    WITA: cewe deep disimpan, cowo v1 masih perlu revisi lagi).
#    V1 sudah: clone 0,0/+3,2, musik -1,4/-0,3, orig perekat
#    -7,0/-3,8 (7dB di bawah clone), satu bus send 0,38/0,38/0,34
#    return 0,55/0,60, pocket dangkal, sidechain 0,030/2,2,
#    glue 0,85/0,60+komp 2,0, presence 3kHz +2,6 LP 8,0kHz.
#    Diperdalam supaya tidak nempel/karaoke:
#    - Clone lebih duduk menyatu DI DALAM musik: verse -1,2 ->
#      chorus +1,6dB; musik dinaikkan verse -0,9 -> chorus
#      +0,1dB. Belting tetap lantang dari grit/dada/fiber,
#      bukan dari level clone di depan backing.
#    - Napas vokal asli perekat LEBIH KUAT: verse -5,8 ->
#      chorus -2,4dB, hanya sekitar 4-4,6dB di bawah clone,
#      dada 200/320Hz diperkuat, lowpass 6,0kHz supaya
#      perekat menyatu tanpa mendominasi artikulasi clone.
#    - SATU bus pantulan bersama LEBIH MENGALIR: send clone
#      0,46, vokal asli 0,46, musik 0,40 masuk early+tail yang
#      sama persis, return early 0,62 tail 0,68, tap pantulan
#      ditambah dan lowpass ruang diturunkan (4,2/3,4kHz)
#      supaya ekor halus menyelimuti vokal+musik satu ruang.
#    - Pocket musik halus sedikit lebih dalam di pita vokal
#      (180 -1,1, 280 -1,7, 450 -1,0, 900 -0,8, 2500 -1,1,
#      3500 -1,0, 5000 -0,5) supaya clone duduk di ceruknya;
#      sidechain sangat lembut panjang key 350-4000Hz
#      threshold 0,034 ratio 1,8 attack 25ms release 480ms
#      knee 8, transisi vokal-musik tidak memompa.
#    - Glue bersama lebih menyatukan: saturasi tanh threshold
#      0,82 param 0,72 + kompresor -21dB ratio 2,4 attack
#      60ms release 420ms knee 6 makeup 1,35.
#    - Kompresor vokal diperhalus legato: ratio 2,4 attack
#      30ms release 380ms makeup 1,6 (dari 2,8/20/280/1,7).
#    - Fiber/double sedikit dinaikkan mengimbangi clone yang
#      diturunkan: fiber -7,0dB, double badan -5,5dB, fiber
#      tebal tetap terasa walau level clone menyatu.
#    - Presence diturunkan lagi supaya tidak terpisah tapi
#      artikulasi tetap tegas: 2,5kHz +1,5, 3kHz +2,2,
#      4,5kHz +0,8dB, lowpass 7,6kHz smoky, de-esser 0,38,
#      anti-sumbing/mendem tetap.
#    - Transisi level verse->chorus diperhalus: ramp clone,
#      orig, dan musik diperpanjang 55-75s (dari 60-70s)
#      supaya peralihan vokal-musik mengalir tanpa lompat.
# 7) NGEBAS + SERAK TENGGOROKAN V3 (tambahan Anwar 19 Des
#    20:44 WITA: suaranya lebih ngebas lagi, lebih serak
#    tenggorokan lagi), di atas penyatuan anti-karaoke v2:
#    - Formant turun 21% (rubberband 0,79 shifted +
#      1,2658228 preserved), nada akhir tetap pitch 0.
#    - Bass dada dalam: highpass 55Hz, lowshelf 110Hz
#      +8,0, 200Hz +6,2, 320Hz +4,6, 470Hz +2,4dB;
#      anti-mendem/sumbing diperdalam 620 -2,6, 900 -2,6,
#      1200 -3,0dB supaya bass tidak menutup artikulasi.
#    - Serak tenggorokan terkendali lebih terasa: grit
#      utama tanh 0,62/1,05 + kompresor ratio 2,6; cabang
#      fiber diperlebar 120-2800Hz, saturasi 0,58/1,02,
#      level -5,5dB; double badan 85-1300Hz saturasi
#      0,62/0,92 level -4,5dB; harmonik tenggorokan
#      2,5kHz +2,0, 3kHz +2,2dB, lowpass 7,6kHz smoky.
#    - Napas asli perekat ikut ngebas: highpass 60Hz,
#      200Hz +3,2, 320Hz +2,4dB, tetap satu bus pantulan
#      bersama clone/musik, clone duduk menyatu di musik.
#    - Proxy lokal rantai mix persis v2 vs v3: verse
#      20-40s LUFS -31,49 -> -31,24 TP -17,28; chorus
#      60-80s -30,09 -> -29,85 TP -17,38; tepat 20,000s,
#      tidak clipping, tanpa kompensasi tambahan.
# RVC tetap index_rate 0,80, protect 0,5, rms-mix 0,15,
# pitch 0, vibrato sedang ekspresif 5,4Hz depth 0,07.
# apad sebelum atrim akhir menjaga durasi segmen persis bila
# latency limiter memakan ekor. Mix -13,6dB pra-mastering
# (kompensasi level proxy lokal v2 setara v1, lihat header),
# loudnorm -14 LUFS sekali di gabungan.
if ffmpeg -hide_banner -filters 2>/dev/null | grep -q ' rubberband '; then
  echo "formant ngebas serak tenggorokan: rubberband pitch 0.79 shifted + 1.2658228 preserved"
  ffmpeg -v error -y -i "$WORK/vokal-clone-melayu-b.wav" \
    -af "rubberband=pitch=0.79:formant=shifted,rubberband=pitch=1.2658228:formant=preserved,aresample=48000" \
    -ar 48000 -ac 2 -c:a pcm_s16le "$WORK/vokal-clone-tenggorokan.wav"
else
  echo "formant tenggorokan: rubberband tidak ada, geser warna via EQ saja"
  cp "$WORK/vokal-clone-melayu-b.wav" "$WORK/vokal-clone-tenggorokan.wav"
fi
[ -s "$WORK/vokal-clone-tenggorokan.wav" ] || { echo "ABORT: vokal tenggorokan kosong"; exit 1; }
ffmpeg -v error -y -i "$INST_ASLI" -i "$WORK/vokal-clone-tenggorokan.wav" -i "$VOCALS" \
  -filter_complex "[1:a]aresample=48000,highpass=f=55,lowshelf=f=110:t=q:w=0.7:g=8.0,equalizer=f=200:t=q:w=0.9:g=6.2,equalizer=f=320:t=q:w=1:g=4.6,equalizer=f=470:t=q:w=1:g=2.4,equalizer=f=620:t=q:w=1.1:g=-2.6,equalizer=f=900:t=q:w=1.1:g=-2.6,equalizer=f=1200:t=q:w=1.1:g=-3.0,equalizer=f=1400:t=q:w=1.2:g=-1.4,vibrato=f=5.4:d=0.07,asplit=4[vpre][vbody0][vfiber0][vkey0];[vpre]asoftclip=type=tanh:threshold=0.62:output=1:param=1.05:oversample=2,acompressor=threshold=-20dB:ratio=2.6:attack=30:release=380:makeup=1.6[vmain];[vbody0]highpass=f=85,lowpass=f=1300:poles=1,adelay=9|13,asoftclip=type=tanh:threshold=0.62:output=1:param=0.92:oversample=2,volume=-4.5dB[vbody];[vfiber0]highpass=f=120,lowpass=f=2800:poles=1,asoftclip=type=tanh:threshold=0.58:output=1:param=1.02:oversample=2,volume=-5.5dB[vfiber];[vmain][vbody][vfiber]amix=inputs=3:duration=first:normalize=0,volume=-8.8dB,deesser=i=0.38:m=0.5:f=0.5,equalizer=f=2500:t=q:w=1:g=2.0,equalizer=f=3000:t=q:w=1:g=2.2,equalizer=f=4500:t=q:w=1:g=0.8,lowpass=f=7600:poles=1,alimiter=limit=0.89:level=false:latency=true,volume='pow(10\,if(lt(t+$PROC_START\,55)\,-1.2\,if(gt(t+$PROC_START\,75)\,1.6\,-1.2+(2.8)*(t+$PROC_START-55)/20))/20)':eval=frame,asplit=2[vdry][vroom0];[vroom0]volume=0.46[vroomsend];[vkey0]highpass=f=350,lowpass=f=4000:poles=1,volume=1.0[vkey];[2:a]aresample=48000,highpass=f=60,equalizer=f=200:t=q:w=0.9:g=3.2,equalizer=f=320:t=q:w=1:g=2.4,lowpass=f=6000:poles=1,volume='pow(10\,if(lt(t+$PROC_START\,55)\,-5.8\,if(gt(t+$PROC_START\,75)\,-2.4\,-5.8+(3.4)*(t+$PROC_START-55)/20))/20)':eval=frame,asplit=2[origdry][origroom0];[origroom0]volume=0.46[origroomsend];[0:a]aresample=48000,highpass=f=30,equalizer=f=180:t=q:w=0.9:g=-1.1,equalizer=f=280:t=q:w=0.9:g=-1.7,equalizer=f=450:t=q:w=1:g=-1.0,equalizer=f=900:t=q:w=1.1:g=-0.8,equalizer=f=2500:t=q:w=1.2:g=-1.1,equalizer=f=3500:t=q:w=1.2:g=-1.0,equalizer=f=5000:t=q:w=1:g=-0.5,volume='pow(10\,if(lt(t+$PROC_START\,55)\,-0.9\,if(gt(t+$PROC_START\,75)\,0.1\,-0.9+(1.0)*(t+$PROC_START-55)/20))/20)':eval=frame,asplit=2[imain][iroom0];[iroom0]volume=0.40[iroomsend];[vroomsend][origroomsend][iroomsend]amix=inputs=3:duration=first:normalize=0,asplit=2[roomearly0][roomtail0];[roomearly0]highpass=f=250,lowpass=f=4200:poles=1,adelay=23|31,aecho=0:0.9:29|47|67|89|127:0.20|0.15|0.11|0.08|0.055,volume=0.62[roomearly];[roomtail0]highpass=f=200,lowpass=f=3400:poles=1,adelay=95|107,aecho=0:0.9:113|167|229|307|397|503:0.13|0.10|0.075|0.05|0.035|0.024,volume=0.68[roomtail];[imain][vkey]sidechaincompress=threshold=0.034:ratio=1.8:attack=25:release=480:knee=8:detection=rms:link=average:makeup=1[iduck];[iduck][vdry][origdry][roomearly][roomtail]amix=inputs=5:duration=first:normalize=0,asoftclip=type=tanh:threshold=0.82:output=4:param=0.72:oversample=2,acompressor=threshold=-21dB:ratio=2.4:attack=60:release=420:knee=6:makeup=1.35,volume=-13.6dB,apad,asetpts=N/SR/TB,atrim=$PAD_LEFT:$(python3 -c "print($PAD_LEFT+$SEG_DUR+$TAIL)"),asetpts=N/SR/TB[a]" \
  -map "[a]" -ar 48000 "$OUT/bintang-seg$SEG_IDX-mix.wav"
cp "$OUT/bintang-seg$SEG_IDX-mix.wav" "$WORK/cover-audio-master.wav"

stage "aset-visual"
python3 - <<'PYEOF'
import os, math, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
W = os.environ["WORK"]; FONT = os.environ["FONT"]
def F(size): return ImageFont.truetype(FONT, size)
def lerp(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

# --- Visual senja NYATA: latar blur gelap + sampul foto ---
from PIL import ImageEnhance
src = Image.open(f"{W}/sampul-senja-nyata.jpg").convert("RGB")
assert src.size == (1200, 1200), src.size
# Latar: gambar yang sama, crop 16:9 fokus langit senja kanan + ibu kiri,
# blur kuat + gelap supaya kartu/teks menyatu dan tetap terbaca.
bg_src = src.crop((0, 120, 1200, 795)).resize((1280, 720), Image.LANCZOS)
bg = bg_src.filter(ImageFilter.GaussianBlur(26))
bg = ImageEnhance.Brightness(bg).enhance(0.52)
bg = ImageEnhance.Color(bg).enhance(1.12)
bok = Image.new("RGBA", (1280, 720), (0, 0, 0, 0))
bd = ImageDraw.Draw(bok); random.seed(20261218)
for _ in range(22):
    r = random.randint(24, 110); x, y = random.randint(0, 1280), random.randint(0, 720)
    bd.ellipse([x - r, y - r, x + r, y + r], fill=(255, 190, 90, random.randint(8, 24)))
bg = Image.alpha_composite(bg.convert("RGBA"), bok.filter(ImageFilter.GaussianBlur(18)))
# Sapuan gradien senja tipis supaya hue-shift ffmpeg tetap terasa.
tint = Image.new("RGBA", (1280, 720), (0, 0, 0, 0)); tp = tint.load()
c1, c2, c3 = (245, 124, 0), (198, 40, 40), (74, 20, 140)
for y in range(720):
    for x in range(0, 1280, 4):
        t = (x / 1280 * 0.55 + y / 720 * 0.45)
        col = lerp(c1, c2, t * 2) if t < 0.5 else lerp(c2, c3, (t - 0.5) * 2)
        for dx in range(4): tp[x + dx, y] = col + (46,)
bg = Image.alpha_composite(bg, tint)
bg.convert("RGB").save(f"{W}/bg.png")

# Sampul: crop persegi fokus ibu. Wajah ibu di sekitar x=435,y=382 pada
# 1200x1200; crop (0,0)-(1050,1050) menaruh wajah di 41%/36%, wajah utuh
# termasuk kerudung, tangan+kopi dan radio tetap masuk. Resize 880 untuk
# sumber zoompan Ken Burns sangat pelan di ffmpeg.
S = 440
cov = src.crop((0, 0, 1050, 1050)).resize((880, 880), Image.LANCZOS).convert("RGBA")
cov = ImageEnhance.Color(cov).enhance(1.05)
cov = ImageEnhance.Sharpness(cov).enhance(1.08)
mask = Image.new("L", (880, 880), 0)
ImageDraw.Draw(mask).rounded_rectangle([0, 0, 879, 879], 72, fill=255)
cov.putalpha(mask); cov.save(f"{W}/cover.png")

# --- Vinyl 380x380: hitam, alur, label emas ---
V = 380; vin = Image.new("RGBA", (V, V), (0, 0, 0, 0)); vd = ImageDraw.Draw(vin)
vd.ellipse([2, 2, V - 3, V - 3], fill=(18, 18, 22, 255), outline=(70, 70, 80, 255), width=2)
for r in range(178, 78, -9):
    vd.ellipse([V//2 - r, V//2 - r, V//2 + r, V//2 + r],
               outline=(52, 52, 62, 255), width=2)
vd.ellipse([V//2 - 72, V//2 - 72, V//2 + 72, V//2 + 72], fill=(212, 160, 32, 255))
vd.ellipse([V//2 - 72, V//2 - 72, V//2 + 72, V//2 + 72], outline=(255, 220, 130, 255), width=3)
vd.text((V//2, V//2 - 26), "SENJA", font=F(24), fill=(60, 35, 0, 255), anchor="mm")
vd.text((V//2, V//2 + 30), "DANGDUT LAWAS", font=F(15), fill=(60, 35, 0, 255), anchor="mm")
vd.ellipse([V//2 - 11, V//2 - 11, V//2 + 11, V//2 + 11], fill=(245, 245, 245, 255))
vd.ellipse([V//2 - 4, V//2 - 4, V//2 + 4, V//2 + 4], fill=(30, 30, 30, 255))
# titik penanda supaya putaran terlihat
vd.ellipse([V//2 - 7, 16, V//2 + 7, 30], fill=(255, 200, 60, 255))
vin.save(f"{W}/vinyl.png")

# --- Kartu + teks statis (alpha) ---
card = Image.new("RGBA", (1280, 720), (0, 0, 0, 0)); cd = ImageDraw.Draw(card)
cd.rounded_rectangle([60, 118, 1220, 612], 34, fill=(20, 8, 30, 105),
                     outline=(255, 205, 110, 200), width=3)
# pill brand kiri atas
cd.rounded_rectangle([60, 34, 500, 88], 27, fill=(20, 8, 30, 150),
                     outline=(255, 205, 110, 220), width=2)
cd.text((84, 61), "SENJA DANGDUT LAWAS", font=F(25), fill=(255, 220, 140, 255), anchor="lm")
cd.text((880, 61), "COVER POP INDO", font=F(40), fill=(255, 255, 255, 255), anchor="mm")
# badge + judul kanan
cd.rounded_rectangle([700, 150, 1010, 196], 23, fill=(212, 160, 32, 255))
cd.text((855, 173), "COVER POP INDO", font=F(27), fill=(50, 28, 0, 255), anchor="mm")
title = "BINTANG DI SURGA"; ts = 63
while ts > 30 and cd.textlength(title, font=F(ts)) > 495: ts -= 2
cd.text((700, 242), title, font=F(ts), fill=(255, 255, 255, 255), anchor="lm")
cd.text((700, 306), "Cover Pop Indonesia", font=F(32), fill=(255, 225, 170, 255), anchor="lm")
cd.text((700, 352), "Vokal Pria Ngebas Serak", font=F(28), fill=(240, 210, 255, 255), anchor="lm")
cd.text((640, 662), "Bintang di Surga - Cover Senja Dangdut Lawas",
        font=F(36), fill=(255, 255, 255, 255), anchor="mm")
card.save(f"{W}/card.png")

# --- Animasi hidup 10 detik loop 24fps (240 frame alpha) ---
# Posisi mengikuti sampul di kartu (sampul x90-490, y165-565):
# cangkir di tangan ibu sekitar (262,505), radio sekitar x360-480 y450-540,
# dial radio sekitar (430,482). Asap berhenti di bawah dagu (y>=372),
# nada melayang di x370-500, wajah ibu (x205-275,y255-365) tidak tertutup.
import os as _os
_os.makedirs(f"{W}/anim", exist_ok=True)
note_chars = ["\u266a", "\u266b", "\u2669", "\u266c"]
for fi in range(240):
    t = fi / 24.0
    fr = Image.new("RGBA", (1280, 720), (0, 0, 0, 0))
    # cahaya dial radio berdenyut lembut (9 siklus/loop + kedip halus)
    pulse = 0.5 + 0.5 * math.sin(2 * math.pi * 0.9 * t)
    flick = 0.5 + 0.5 * math.sin(2 * math.pi * 3.0 * t + 1.3)
    glow_a = int(26 + 44 * pulse + 10 * flick)
    glow = Image.new("RGBA", (220, 110), (0, 0, 0, 0)); gd = ImageDraw.Draw(glow)
    for rr in range(10, 0, -1):
        gd.ellipse([110 - rr * 10, 55 - rr * 4.6, 110 + rr * 10, 55 + rr * 4.6],
                   fill=(255, 176, 64, int(glow_a * (11 - rr) / 10)))
    fr.alpha_composite(glow.filter(ImageFilter.GaussianBlur(9)), (320, 427))
    # jarum penanda dial bergerak halus bolak-balik
    nx = 402 + 52 * (0.5 + 0.5 * math.sin(2 * math.pi * 0.2 * t - math.pi / 2))
    nd = ImageDraw.Draw(fr)
    nd.line([nx, 468, nx, 494], fill=(255, 205, 90, 205), width=2)
    nd.ellipse([nx - 3, 478, nx + 3, 484], fill=(255, 225, 150, 230))
    # asap kopi: partikel lembut naik, membesar, memudar (3 siklus/loop)
    steam = Image.new("RGBA", (170, 170), (0, 0, 0, 0)); sd = ImageDraw.Draw(steam)
    for i in range(30):
        ph = (t / (10.0 / 3.0) + i / 30.0) % 1.0
        sx = 85 + 13 * math.sin(ph * 5.2 + i * 1.7) + 7 * math.sin(ph * 11.0 + i)
        sy = 158 - 118 * ph
        r = 5 + 20 * ph
        a = int(98 * (1 - ph) * (math.sin(math.pi * min(ph * 1.15, 1.0)) ** 0.6))
        if a > 2:
            sd.ellipse([sx - r, sy - r * 0.72, sx + r, sy + r * 0.72],
                       fill=(255, 248, 238, a))
    steam = steam.filter(ImageFilter.GaussianBlur(5))
    fr.alpha_composite(steam, (177, 334))
    # nada emas melayang dari radio: naik, bergoyang, memudar (2 siklus/loop)
    for i in range(9):
        ph = (t / 5.0 + i / 9.0) % 1.0
        nx2 = 424 + 34 * math.sin(ph * 6.4 + i * 2.1) + (i % 3 - 1) * 17
        ny2 = 448 - 196 * ph
        size = 25 + (i % 4) * 6 + int(7 * ph)
        a = int(188 * math.sin(math.pi * ph) ** 0.75)
        if a < 8:
            continue
        spr = Image.new("RGBA", (90, 90), (0, 0, 0, 0)); spd = ImageDraw.Draw(spr)
        spd.text((45, 45), note_chars[i % 4], font=F(size),
                 fill=(255, 203, 82, a), anchor="mm",
                 stroke_width=1, stroke_fill=(120, 62, 0, int(a * 0.55)))
        spr = spr.rotate(11 * math.sin(ph * 5.0 + i * 1.9), resample=Image.BICUBIC,
                         center=(45, 45))
        fr.alpha_composite(spr, (int(nx2 - 45), int(ny2 - 45)))
    fr.save(f"{W}/anim/frame{fi:04d}.png")
print("animasi OK: 240 frame asap kopi + nada radio + dial berdenyut")
print("aset visual OK: bg blur nyata, cover foto senja nyata, vinyl, card, animasi hidup")

PYEOF
for a in bg cover vinyl card anim/frame0000 anim/frame0239; do
  [ -s "$WORK/$a.png" ] || { echo "ABORT: aset $a.png gagal dibuat"; exit 1; }
done

stage "render-video-segmen"
FRAMES="$SEG_FRAMES"
FILTER="[0:v]fps=25,setsar=1,hue=h='7*sin((t+$SEG_START)/8)':s=1[bg];"
FILTER+="[1:v]scale=380:380,format=rgba,rotate=angle='(t+$SEG_START)*0.9':ow=380:oh=380:c=none[vin];"
FILTER+="[bg][vin]overlay=x=300:y=175:shortest=1[b1];"
FILTER+="[2:v]scale=880:880,zoompan=z='1+0.05*(on+$FRAME_OFF)/$TOTAL_FRAMES':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=1:s=400x400:fps=25,format=rgba[cov];"
FILTER+="[b1][cov]overlay=x=90:y=165:shortest=1[b2];"
FILTER+="[3:v]format=rgba[card];[b2][card]overlay=x=0:y=0:shortest=1[b3];"
FILTER+="[4:v]fps=25,format=rgba[anim];[b3][anim]overlay=x=0:y=0:shortest=1[b4];"
FILTER+="[5:a]asplit=2[aout0][avis];"
FILTER+="[avis]highpass=f=80,bass=g=-6,treble=g=6,volume=4dB,showcqt=s=480x110:fps=25:bar_h=110:axis_h=0:sono_h=0:axis=0:bar_v=22:bar_g=1.5:tc=0.3:count=6:basefreq=50:endfreq=12000:cscheme=1|0.85|0.2|1|0.85|0.2,scale=500:110:flags=neighbor,format=rgba,colorkey=0x000000:0.15:0.1,colorchannelmixer=aa=0.95[viz];"
FILTER+="[b4][viz]overlay=x=700:y=398:shortest=1,"
FILTER+="drawbox=x=700:y=528:w=500:h=8:color=white@0.35:t=fill,"
FILTER+="drawbox=x=700:y=528:w='500*min((t+$SEG_START)/$TOTAL_DUR,1)':h=8:color=0xFFC93C:t=fill,"
FILTER+="drawbox=x='694+500*min((t+$SEG_START)/$TOTAL_DUR,1)':y=521:w=12:h=22:color=white:t=fill,"
FILTER+="drawtext=fontfile=${FONT}:text='0\\:00':fontsize=24:fontcolor=white:x=700:y=545,"
FILTER+="drawtext=fontfile=${FONT}:text='3\\:39':fontsize=24:fontcolor=white:x=1152:y=545,"
FILTER+="format=yuv420p,setsar=1[vout];"
FILTER+="[aout0]aresample=48000,atrim=0:$SEG_DUR,asetpts=N/SR/TB[aout]"
log "Render video segmen $SEG_IDX ${SEG_DUR}s frames ${FRAMES} 25fps bitrate 2800k..."
ffmpeg -y -v error -stats \
  -loop 1 -framerate 25 -t "$SEG_DUR" -i "$WORK/bg.png" \
  -loop 1 -framerate 25 -t "$SEG_DUR" -i "$WORK/vinyl.png" \
  -loop 1 -framerate 25 -t "$SEG_DUR" -i "$WORK/cover.png" \
  -loop 1 -framerate 25 -t "$SEG_DUR" -i "$WORK/card.png" \
  -framerate 24 -ss "$ANIM_OFF" -stream_loop -1 -t "$SEG_DUR" -i "$WORK/anim/frame%04d.png" \
  -i "$WORK/cover-audio-master.wav" \
  -filter_complex "$FILTER" -map "[vout]" -map "[aout]" \
  -c:v libx264 -preset veryfast -b:v 2800k -minrate 2600k -maxrate 3000k -bufsize 6000k \
  -r 25 -g 50 -c:a aac -b:a 192k -ar 48000 -ac 2 \
  -t "$SEG_DUR" -frames:v "$FRAMES" -movflags +faststart \
  "$OUT/bintang-seg$SEG_IDX.mp4"
[ -s "$OUT/bintang-seg$SEG_IDX.mp4" ] || { echo "ABORT: video segmen tidak ada"; exit 1; }

stage "qc"
{
  echo "Segmen $SEG_IDX cover Bintang di Surga clone COWO REVISI ANTI-KARAOKE V3 NGEBAS SERAK TENGGOROKAN (Anwar 20:44 WITA lebih ngebas lagi lebih serak tenggorokan lagi, cewe deep disimpan, standar terbit 580015f tidak diubah): bold gritty smoky chest belting artikulasi tegas pitch 0 index 0.80 protect 0.5 rms-mix 0.15 formant turun21% lowshelf110Hz+8.0 dada200/320+6.2/+4.6 fiber120-2800Hz -5.5dB saturasi0.58/1.02 double-4.5dB grit0.62/1.05 presence3k+2.2 lowpass7.6k vibrato5.4Hz/0.07 ANTI-KARAOKE-V2 clone-1.2/+1.6 menyatu dalam musik-0.9/+0.1 orig perekat kuat-5.8/-2.4 satu bus pantulan mengalir send0.46/0.46/0.40 return0.62/0.68 pocket halus sidechain0.034/1.8 glue menyatukan0.82/0.72+komp2.4 ramp55-75s, global $SEG_START +$SEG_DUR dari $TOTAL_DUR, mix -13.6dB pra-mastering"
  echo "transpose: $(cat "$WORK/transpose-method.txt")"
  ffprobe -v error -show_entries format=duration,size -show_entries stream=codec_type,codec_name,width,height,r_frame_rate,sample_rate -of default=noprint_wrappers=1 "$OUT/bintang-seg$SEG_IDX.mp4"
  echo "-- loudnorm terukur audio cover"
  ffmpeg -i "$OUT/bintang-seg$SEG_IDX-mix.wav" -af loudnorm=print_format=json -f null - 2>&1 | tail -n 15
  ffmpeg -i "$OUT/bintang-seg$SEG_IDX.mp4" -af volumedetect -f null - 2>&1 | grep -E 'mean_volume|max_volume'
} > "$OUT/qc-seg$SEG_IDX.txt" 2>&1
cat "$OUT/qc-seg$SEG_IDX.txt"
OW="$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$OUT/bintang-seg$SEG_IDX.mp4")"
OH="$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$OUT/bintang-seg$SEG_IDX.mp4")"
ODUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT/bintang-seg$SEG_IDX.mp4")"
[ "$OW" = "1280" ] && [ "$OH" = "720" ] || { echo "ABORT: hasil bukan 1280x720: ${OW}x${OH}"; exit 1; }
python3 -c "import sys; sys.exit(0 if abs(float('$ODUR')-float('$SEG_DUR'))<2 else 1)" \
  || { echo "ABORT: durasi hasil ${ODUR}s menyimpang dari ${SEG_DUR}s"; exit 1; }
for t in 5 30 55; do
  ffmpeg -y -v error -ss "$t" -i "$OUT/bintang-seg$SEG_IDX.mp4" \
    -frames:v 1 "$OUT/frame-bintang-seg$SEG_IDX-${t}s.jpg"
done
log "SELESAI segmen $SEG_IDX: output/bintang-seg$SEG_IDX.mp4 (${ODUR}s) + mix wav ekor ${TAIL}s untuk gabung"
