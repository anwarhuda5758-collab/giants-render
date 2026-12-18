#!/usr/bin/env bash
# =============================================================================
# uji-cover-vocalset-negoro.sh
# Uji cover clone: model VocalSet f8 (e16) x Negoro Angin, contoh 105 detik
# verse menuju chorus (28-133 detik lagu; chorus masuk di detik 30 contoh),
# di GitHub Actions (CPU). JANGAN jalankan lokal/VPS.
#
# Input WAJIB diisi sebelum dispatch (edit nilai default di bawah, atau env):
#   MODEL_URL / MODEL_SHA256 / MODEL_SIZE  : vocalset-f8-wanita_e16_s832.pth
#   INDEX_URL / INDEX_SHA256 / INDEX_SIZE  : added_IVF713...v2.index
#   AUDIO_URL / AUDIO_SHA256 / AUDIO_SIZE  : negoro-angin-asli.mp3
# URL = link unduh langsung (Drive anyone-with-link pola uc?export=download).
# Model+index TIDAK di-commit ke repo; diunduh saat job jalan dan diverifikasi
# ukuran + sha256 sebelum dipakai. Gagal verifikasi = berhenti terlihat.
#
# Hasil: output/uji-cover-vocalset-negoro.mp4 (ZIP di ekor MP4, pola artifact
# workflow Render yang hanya menangkap output/**/*.mp4) berisi:
#   contoh-pitch7-musik-naik7.mp3/.wav, contoh-pitch0-nada-asli.mp3/.wav,
#   vokal-clone+7.wav, vokal-clone+0.wav, qc-uji-cover.txt,
#   SHA256SUMS.txt, STATUS.txt
# Perbaikan pitch control (pelajaran Render #92): dulu vokal clone dinaikkan
# +7 semitone tetapi instrumental tetap nada asli, jadi vokal dan musik beda
# kunci dan terdengar kurang pas. Dua varian pembanding sekarang kuncinya
# selalu sama antara vokal dan musik:
#   A pitch7-musik-naik7 : vokal clone +7 DAN instrumental ditranspose +7
#                          semitone (tempo tetap), kunci sama di nada baru.
#   B pitch0-nada-asli   : vokal clone +0 (timbre wanita f8 di nada asli),
#                          instrumental asli, kunci sama persis lagu asal.
# Setelan artikulasi dari pelajaran run #44: protect=0.5, index_rate=0.75
# (index sekarang ADA, dulu tidak).
# Arahan vokal Anwar (2026-12-18 malam): phrasing mengalir, santai, seperti
# bercerita; vibrato relatif minim, lebih sering nada lurus; dinamika verse
# lembut lalu meningkat emosional memasuki chorus; ekspresi sedih dan rindu
# tanpa harus berteriak. Penerapannya: vibrato diturunkan drastis dari
# kedalaman 0,06 menjadi 0,02 (nyaris nada lurus; cengkok tipis yang tersisa
# berasal dari ornamen vokal sumber, bukan goyangan konstan), contoh
# diperpanjang mencakup verse menuju chorus, gain vokal diotomasi verse
# -1,5 dB naik halus ke chorus +0,5 dB (ramp detik 22-32 contoh, chorus
# masuk detik 30), musik mengikuti halus verse -1,0 dB ke chorus -0,3 dB,
# kompresor diperingan (ratio 2) agar dinamika tidak rata, puncak vokal
# dibatasi alimiter 0,89 agar tidak berteriak. Catatan jujur: phrasing dasar
# mengikuti vokal sumber; yang bisa diatur di sini adalah vibrato, dinamika,
# dan kelembutan mix, bukan cara penyanyi sumber membawakan lagunya.
# Karakter umum tambahan (bukan meniru identitas penyanyi tertentu):
# resonansi cenderung nasal tipis ala rekaman era awal lewat peaking
# 1000 Hz +0,6 dB Q1,2 dan 1200 Hz +0,4 dB Q1,4, sangat sedikit agar
# tidak honky/sengau berlebihan; artikulasi jelas tetapi santai dijaga
# protect 0,5 tetap, presence lembut +1,2 dB, de-esser ringan.
# Warna vokal lebih bulat sedikit atas permintaan Anwar: kehangatan dada
# low-shelf 200 Hz +1,2 dB, low-mid 300 Hz +0,8 dB dan 600 Hz +0,5 dB,
# saturasi tanh sangat ringan, presence 3,5 kHz diturunkan +2 -> +1,2 dB
# agar tidak tipis/tajam. Angka sengaja kecil supaya tidak boomy/mendem
# dan artikulasi tetap jelas; highpass 80 Hz tetap membuang rumble bawah.
# Serak rock sedikit-sedang atas permintaan Anwar: jalur grit paralel
# khusus midrange 350-4200 Hz (EQ 1800 Hz +1,8 dB, pre-drive +6 dB,
# asoftclip tanh threshold 0,45 param 1,4 oversample 4 output 0,7,
# presence rock 2800 Hz +1,2 dB) dicampur di bawah vokal bersih agar
# artikulasi tetap jelas dan bukan distorsi hancur. Blend grit diotomasi
# verse -18 dB naik halus ke chorus -11 dB (ramp detik 22-32 contoh),
# jadi seraknya lebih terasa saat chorus mengikuti dinamika, sementara
# verse tetap lembut dan ekspresi sedih-rindu tanpa berteriak dijaga
# kompresor ringan + alimiter vokal 0,89 yang sudah ada.
# Nada empuk tidak kaku (Anwar setelah Render #99: masih kaku, kurang
# lembut nadanya, nadanya yang empuk): serak rock diturunkan jauh agar
# tidak kasar/kaku -- blend grit verse -18 -> -26 dB dan chorus -11 ->
# -19 dB (8 dB lebih rendah), pre-drive +6 -> +2 dB, asoftclip grit
# threshold 0,45 -> 0,65 param 1,4 -> 0,8 output 0,7 -> 0,6, EQ grit
# 1800 Hz +1,8 -> +0,7 dB, presence rock 2800 Hz +1,2 -> +0,4 dB,
# lowpass grit 4200 -> 3200 Hz. Presence bersih 3,5 kHz +1,2 -> +0,6 dB
# dan nasal 1000 Hz +0,6 -> +0,3 dB, 1200 Hz +0,4 -> +0,2 dB diperhalus;
# lowpass satu kutub 10 kHz di ujung atas jalur bersih melembutkan sisi
# tajam tanpa menggerus artikulasi. Attack kompresor 10 -> 35 ms dan
# release 150 -> 250 ms, ratio 2 -> 1,6, threshold -16 -> -18 dB,
# makeup 1,5 -> 1,2 agar transien vokal tidak kaku. Reverb sedikit
# lebih panjang dan hangat: aecho dua tap 55|110 ms decay 0,14|0,07
# (dari satu tap 45 ms decay 0,12). Warna bulat ditambah sangat tipis:
# lowshelf 200 Hz +1,2 -> +1,6 dB, 300 Hz +0,8 -> +1,0 dB, 600 Hz
# +0,5 -> +0,7 dB; saturasi bersih diperingan threshold 0,92 -> 0,95
# param 0,5 -> 0,35; de-esser i 0,4 -> 0,5. Artikulasi jelas santai,
# dinamika verse lembut chorus naik tanpa berteriak, dan vibrato minim
# nada lurus tetap. Berlaku sama varian A/B.
# Lebih kedengaran dan lebih lembut (Anwar setelah Render #100: suaranya
# kurang kedengaran, dan kurang lembut): otomasi vokal dinaikkan sekitar
# +1,5 dB dari #100 (verse -1,5 -> 0,0 dB, chorus +0,5 -> +1,9 dB) dan
# musik diturunkan halus (verse -1,0 -> -1,6 dB, chorus -0,3 -> -0,6 dB),
# sehingga selisih vokal-musik verse 1,6 dB dan chorus 2,5 dB sebelum
# sidechain; sidechain ducking diperkuat halus threshold 0,05 -> 0,03,
# ratio 2 -> 2,5, release 250 -> 300 ms agar vokal jelas tanpa menonjol
# kasar seperti selisih 4,5 dB di #94. Lebih lembut empuk: lowpass
# jalur bersih 10 -> 8,5 kHz satu kutub, presence 3,5 kHz +0,6 -> +0,3 dB,
# nasal 1000 Hz +0,3 -> +0,15 dB dan 1200 Hz +0,2 -> +0,1 dB, kompresor
# attack 35 -> 50 ms, release 250 -> 300 ms, ratio 1,6 -> 1,4, de-esser
# i 0,5 -> 0,6, reverb hangat aecho 65|130 ms decay 0,17|0,09, bulat
# lowshelf 200 Hz +1,6 -> +1,8 dB, serak tetap sangat tipis dan
# diturunkan lagi blend grit verse -26 -> -28 dB, chorus -19 -> -21 dB.
# Artikulasi tetap jelas lewat protect 0,5 dan jalur bersih di depan.
# =============================================================================
# Profil male Melayu (Anwar 2026-12-19): Male Indonesian pop Melayu vocal,
# deep full-bodied chest resonance, thick warm bass-rich tone, expressive
# melodic phrasing, flowing legato, Malay ornaments, emotional bends,
# expressive vibrato, dramatic high notes, heartfelt romantic sadness,
# strong dynamics, soulful melancholic. Menggantikan arah profil sebelumnya.
# Batas jujur: timbre dasar model VocalSet f8 wanita; pitch rendah + EQ dada
# diarahkan ke male deep, hasil akhir dinilai Anwar dari contoh.
# Dua varian sekunci (vokal dan musik transpose sama):
#   A contoh-male-melayu-A-pitchminus5-musik-turun5: vokal RVC pitch -5,
#     instrumental transpose -5 semitone, lebih dalam/gelap.
#   B contoh-male-melayu-B-pitchminus2-musik-turun2: vokal RVC pitch -2,
#     instrumental transpose -2 semitone, lebih dekat nada asli/artikulasi.
# Resonansi dada: lowshelf 160Hz +2.5dB, 250Hz +1.8dB, 400Hz +1.2dB,
# 600Hz +0.7dB, saturasi hangat tanh threshold 0.90 param 0.45.
# Vibrato ekspresif 5.2Hz depth 0.05 (naik dari minim 0.02, tidak berlebihan).
# Dinamika kuat: vokal verse -0.5dB ke chorus +2.4dB, musik verse -1.8dB
# ke chorus -0.4dB, ramp 22-32s; alimiter 0.89 nada tinggi dramatis tanpa
# berteriak kasar. Grit rock dihapus agar legato Melayu mengalir lembut.
# Vokal jelas kedengaran + lembut empuk #101 dipertahankan: sidechain
# threshold 0.03 ratio 2.5, lowpass bersih 8kHz, presence +0.5dB@3kHz,
# de-esser i0.6, reverb hangat aecho 75|150ms decay 0.19|0.10.
# =============================================================================
set -euo pipefail

MODEL_URL="${MODEL_URL:-https://drive.usercontent.google.com/download?id=11WKtOZ3Ir8lrzCnApPeCzM5s9GdrvidP&export=download&confirm=t}"
MODEL_SHA256="${MODEL_SHA256:-84a90cd9e87fd6389960e9c60b2c7b0feb3e0d5bde0f98be1d5b6d04b3ee4057}"
MODEL_SIZE="${MODEL_SIZE:-55226660}"
INDEX_URL="${INDEX_URL:-https://drive.usercontent.google.com/download?id=1fC3fj4lfvgVCZxBnmI03L8XaujjwDTnd&export=download&confirm=t}"
INDEX_SHA256="${INDEX_SHA256:-2fc2b2cca53c83d57f8f3c988957184566ce18123b47e282c6d3541608b3f8fb}"
INDEX_SIZE="${INDEX_SIZE:-87952619}"
AUDIO_URL="${AUDIO_URL:-https://drive.usercontent.google.com/download?id=1GOQfcjZ2LXBCvGd614hpMBYjNxsXNp0p&export=download&confirm=t}"
AUDIO_SHA256="${AUDIO_SHA256:-ebb0949cfb4bb103e20230ddfbf60af5e9f73af972a067517e4fd4f97ee59f48}"
AUDIO_SIZE="${AUDIO_SIZE:-6186882}"
SEG_START="${SEG_START:-28}"      # detik; 28-133 = verse menuju chorus (reff 58-133, chorus masuk di detik 30 contoh)
SEG_DUR="${SEG_DUR:-105}"
RVC_COMMIT="${RVC_COMMIT:-81eed5e8f68b6bed1789f682fe78cdd324495afc}"
HF_REVISION="${HF_REVISION:-e6d0c1a17da07c33557852f9dfa2bd44cc75737d}"

WORK="${WORK:-$PWD/uji-cover-work}"
OUT="${OUT:-$PWD/output}"
mkdir -p "$WORK" "$OUT"
START_TS="$(date +%s)"
STAGE="setup"
stage() { STAGE="$1"; echo "== [$STAGE] elapsed=$(( $(date +%s) - START_TS ))s =="; }

package_output() {
  rc=$?
  trap - EXIT
  set +e
  mkdir -p "$OUT"
  {
    echo "exit_code=$rc"
    echo "stage_terakhir=$STAGE"
    echo "seg_start=$SEG_START seg_dur=$SEG_DUR profil=male-indonesian-pop-melayu-deep-chest varian=A-pitch-5-musik-turun5,B-pitch-2-musik-turun2 protect=0.5 index_rate=0.75 f0=rmvpe batas=timbre-dasar-f8-wanita-pitch+EQ-diarahkan-male-deep chest=lowshelf160Hz+2.5dB,250Hz+1.8dB,400Hz+1.2dB,600Hz+0.7dB,saturasi-tanh-threshold0.90-param0.45 vibrato-ekspresif=5.2Hz-depth0.05 dinamika-kuat=vokal-verse-0.5dB-ke-chorus+2.4dB,musik-verse-1.8dB-ke-chorus-0.4dB-ramp22-32s sidechain=threshold0.03-ratio2.5-attack20ms-release300ms kompresor-ratio1.6-attack40ms-release300ms alimiter0.89 lembut-empuk=lowpass8kHz,presence3kHz+0.5dB,deesser-i0.6,reverb-aecho75|150ms-decay0.19|0.10 grit-rock=dihapus-legato"
    echo "elapsed_detik=$(( $(date +%s) - START_TS ))"
  } > "$OUT/STATUS.txt"
  rm -f "$OUT/uji-cover-vocalset-negoro.mp4"
  (cd "$OUT" && sha256sum -- * > SHA256SUMS.txt) 2>/dev/null
  tmp_mp4="$(mktemp --suffix=.mp4)"; tmp_zip="$(mktemp --suffix=.zip)"
  if command -v ffmpeg >/dev/null 2>&1; then
    ffmpeg -v error -y -f lavfi -i color=c=black:s=320x240:r=1:d=1 \
      -f lavfi -i anullsrc=channel_layout=stereo:sample_rate=48000 \
      -c:v libx264 -pix_fmt yuv420p -c:a aac -shortest \
      -movflags +faststart "$tmp_mp4" 2>/dev/null
  fi
  python3 - "$tmp_zip" "$OUT" <<'PYEOF'
import os, sys, zipfile
zip_path, out_dir = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
    for name in sorted(os.listdir(out_dir)):
        path = os.path.join(out_dir, name)
        if os.path.isfile(path) and not name.endswith(".mp4"):
            z.write(path, name)
PYEOF
  cat "$tmp_mp4" "$tmp_zip" > "$OUT/uji-cover-vocalset-negoro.mp4"
  ls -lh "$OUT"
  exit "$rc"
}
trap package_output EXIT

# ---- 0. Validasi input sebelum unduhan apa pun ------------------------------
for v in MODEL_URL MODEL_SHA256 INDEX_URL INDEX_SHA256 AUDIO_URL; do
  case "${!v}" in
    ISI_*) echo "ABORT: $v belum diisi. Isi URL/sha256 Drive dulu sebelum dispatch."; exit 1 ;;
  esac
done

download_checked() { # url dest size sha256 label
  echo "-- unduh $5"
  curl -fL --retry 3 -o "$2" "$1"
  actual_size="$(stat -c%s "$2")"
  [ "$actual_size" = "$3" ] || { echo "ABORT $5: ukuran $actual_size != $3"; exit 1; }
  echo "$4  $2" | sha256sum -c - || { echo "ABORT $5: sha256 tidak cocok"; exit 1; }
}

cd "$WORK"

# ---- 1. Preflight RVC SEBELUM unduh model besar -----------------------------
# Pelajaran Render #90: script lama mencari tools/infer_cli.py / infer_cli.py
# yang TIDAK ADA di commit terpin ini, dan baru gagal setelah unduh+install.
# Struktur terbukti di commit 81eed5e (sama dengan training #89 sukses dan
# tsukuyomi-3-inferensi.sh yang sukses run #41/#43/#44): CLI inferensi adalah
# infer/cli.py, dipanggil "python -m infer.cli" dari root repo RVC.
stage "preflight-rvc"
if [ ! -d rvc/.git ]; then
  git init -q rvc && cd rvc
  git remote add origin https://github.com/RVC-Project/Retrieval-based-Voice-Conversion-WebUI.git
  git fetch -q --depth 1 origin "$RVC_COMMIT"
  git checkout -q FETCH_HEAD
  cd ..
fi
cd rvc
[ "$(git rev-parse HEAD)" = "$RVC_COMMIT" ] || { echo "ABORT: commit RVC tidak cocok dengan pin $RVC_COMMIT"; exit 1; }
echo "File inferensi di commit $RVC_COMMIT:"
ls -l infer/cli.py infer/vc/modules.py infer/vc/pipeline.py infer/hubert.py infer/rmvpe.py 2>&1 || true
find infer tools -maxdepth 2 -iname '*cli*' -o -maxdepth 2 -iname '*infer*' | sort
[ -f infer/cli.py ] || { echo "ABORT: infer/cli.py tidak ditemukan di commit $RVC_COMMIT"; ls -R infer tools 2>/dev/null | head -n 60; exit 1; }
# Buktikan nama argumen CLI dari isi file (tanpa import/menjalankan kode RVC).
for arg in --model --input --output --pitch --f0-method --index --index-rate --protect --rms-mix-rate --resample-sr --overwrite; do
  grep -q -- "\"$arg\"" infer/cli.py || { echo "ABORT: argumen $arg tidak ada di infer/cli.py commit ini"; grep -n 'add_argument' infer/cli.py; exit 1; }
done
echo "Preflight OK: infer/cli.py ada, argumen --model/--input/--output/--pitch/--f0-method/--index/--index-rate/--protect/--rms-mix-rate/--resample-sr/--overwrite terverifikasi dari isi file."
cd "$WORK"

stage "unduh-input"
download_checked "$MODEL_URL" vocalset-f8-wanita_e16_s832.pth "$MODEL_SIZE" "$MODEL_SHA256" "model e16"
download_checked "$INDEX_URL" added_IVF713_Flat_nprobe_1_vocalset-f8-wanita_v2.index "$INDEX_SIZE" "$INDEX_SHA256" "index"
download_checked "$AUDIO_URL" negoro-angin-asli.mp3 "$AUDIO_SIZE" "$AUDIO_SHA256" "audio Negoro Angin"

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
python -m pip install -q "huggingface_hub>=0.24" "demucs>=4.0"
python -c "import torch; print('torch', torch.__version__, 'cuda?', torch.cuda.is_available())"
python -m infer.cli --help | head -n 40

stage "unduh-pretrained"
mkdir -p assets/weights assets/indices logs
hf download lj1995/VoiceConversionWebUI --revision "$HF_REVISION" \
  --include "hubert_base/*" --local-dir assets >/dev/null
hf download lj1995/VoiceConversionWebUI rmvpe.pt --revision "$HF_REVISION" \
  --local-dir assets/rmvpe >/dev/null
# infer/hubert.py commit ini memuat HuBERT format Transformers dari
# assets/hubert_base (butuh config.json), bukan fairseq hubert_base.pt.
# Pola verifikasi sama dengan vocalset-2-training-rvc.sh yang sukses #89.
for f in assets/hubert_base/pytorch_model.bin assets/hubert_base/config.json \
         assets/hubert_base/preprocessor_config.json assets/rmvpe/rmvpe.pt; do
  [ -s "$f" ] || { echo "ABORT: file pretrained hilang: $f"; ls -R assets/hubert_base assets/rmvpe 2>/dev/null; exit 1; }
done
cp "$WORK/vocalset-f8-wanita_e16_s832.pth" assets/weights/
cp "$WORK/added_IVF713_Flat_nprobe_1_vocalset-f8-wanita_v2.index" assets/indices/
export weight_root="$PWD/assets/weights"
export index_root="$PWD/logs"
export outside_index_root="$PWD/assets/indices"
export rmvpe_root="$PWD/assets/rmvpe"

stage "potong-verse-chorus"
ffmpeg -v error -y -ss "$SEG_START" -t "$SEG_DUR" -i "$WORK/negoro-angin-asli.mp3" \
  -ar 44100 -ac 2 "$WORK/segment.wav"
ffprobe -v error -show_entries format=duration -of csv=p=0 "$WORK/segment.wav"

stage "demucs"
python -m demucs --two-stems vocals -n htdemucs -o "$WORK/separated" "$WORK/segment.wav"
VOCALS="$WORK/separated/htdemucs/segment/vocals.wav"
INST="$WORK/separated/htdemucs/segment/no_vocals.wav"
[ -s "$VOCALS" ] && [ -s "$INST" ] || { echo "ABORT: hasil Demucs tidak lengkap"; find "$WORK/separated" -type f; exit 1; }

# Potong vokal per 30 detik untuk inferensi CPU (pola terbukti
# tsukuyomi-3-inferensi.sh run #41/#43/#44 pada commit RVC yang sama).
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
    echo "Potongan terakhir terlalu pendek, digabung ke potongan sebelumnya."
  fi
fi
echo "Potongan vokal: $(ls "$CHUNK_DIR"/in-*.wav | wc -l)"

# ---- Transpose instrumental mengikuti pitch vokal tiap varian -------------
# Kunci vokal dan musik selalu sama. Tempo tetap: rubberband bila tersedia,
# bila tidak asetrate+atempo kompensasi. Durasi dibuktikan tetap SEG_DUR.
transpose_inst() { # semitone outfile
  local semi="$1" out="$2" factor tempo
  factor="$(awk -v s="$semi" 'BEGIN{printf "%.16f", 2^(s/12)}')"
  tempo="$(awk -v s="$semi" 'BEGIN{printf "%.16f", 2^(-s/12)}')"
  if ffmpeg -hide_banner -filters 2>/dev/null | grep -q ' rubberband '; then
    echo "rubberband=pitch=$factor (semitone $semi)" > "$WORK/transpose-method-$semi.txt"
    ffmpeg -v error -y -i "$INST" -af "rubberband=pitch=$factor" -ar 44100 -ac 2 -c:a pcm_s16le "$out"
  else
    echo "asetrate+atempo semitone $semi factor=$factor tempo=$tempo" > "$WORK/transpose-method-$semi.txt"
    ffmpeg -v error -y -i "$INST" -af "asetrate=44100*$factor,aresample=44100,atempo=$tempo" -ar 44100 -ac 2 -c:a pcm_s16le "$out"
  fi
  [ -s "$out" ] || { echo "ABORT: instrumental transpose $semi kosong"; exit 1; }
  local d; d="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$out")"
  echo "Transpose instrumental semitone $semi: $(cat "$WORK/transpose-method-$semi.txt") durasi=${d}s target ${SEG_DUR}s"
  awk -v d="$d" -v t="$SEG_DUR" 'BEGIN{diff=d-t; if(diff<0)diff=-diff; exit !(diff<0.5)}' || { echo "ABORT: durasi transpose $semi ${d}s menyimpang"; exit 1; }
}
stage "transpose-instrumental-male-melayu"
INST_TURUN5="$WORK/instrumental-turun5.wav"; INST_TURUN2="$WORK/instrumental-turun2.wav"
transpose_inst -5 "$INST_TURUN5"
transpose_inst -2 "$INST_TURUN2"
cat "$WORK/transpose-method--5.txt" "$WORK/transpose-method--2.txt" > "$WORK/transpose-method.txt" 2>/dev/null || true

for SPEC in "-5 male-melayu-A-pitchminus5-musik-turun5 $INST_TURUN5" "-2 male-melayu-B-pitchminus2-musik-turun2 $INST_TURUN2"; do
  set -- $SPEC
  PITCH="$1"; LABEL="$2"; INST_USE="$3"
  stage "rvc-inferensi-$LABEL"
  rm -f "$CHUNK_DIR"/out-*.wav
  i=0; total=$(ls "$CHUNK_DIR"/in-*.wav | wc -l)
  for src in "$CHUNK_DIR"/in-*.wav; do
    i=$((i+1)); dst="${src/in-/out-}"
    echo "RVC $LABEL (pitch $PITCH) $i/$total: $(basename "$src") -> $(basename "$dst")"
    python -m infer.cli \
      --model vocalset-f8-wanita_e16_s832.pth \
      --pitch "$PITCH" \
      --f0-method rmvpe \
      --index "$PWD/assets/indices/added_IVF713_Flat_nprobe_1_vocalset-f8-wanita_v2.index" \
      --index-rate 0.75 \
      --protect 0.5 \
      --rms-mix-rate 0.25 \
      --resample-sr 0 \
      --overwrite \
      --input "$src" \
      --output "$dst"
    [ -s "$dst" ] || { echo "ABORT: hasil RVC kosong: $dst"; exit 1; }
  done
  : > "$WORK/concat-$LABEL.txt"
  for f in "$CHUNK_DIR"/out-*.wav; do echo "file '$f'" >> "$WORK/concat-$LABEL.txt"; done
  ffmpeg -v error -y -f concat -safe 0 -i "$WORK/concat-$LABEL.txt" -c:a pcm_s16le "$WORK/vokal-clone-$LABEL.wav"
  [ -s "$WORK/vokal-clone-$LABEL.wav" ] || { echo "ABORT: vokal clone $LABEL kosong"; exit 1; }
  ffprobe -v error -show_entries format=duration -of csv=p=0 "$WORK/vokal-clone-$LABEL.wav"

  stage "mix-mastering-$LABEL"
  # Perbaikan keluhan Anwar (nada fals, vokal kalah musik, kurang lembut):
  # - Kunci vokal dan musik sama (varian A musik naik +7, varian B nada asli)
  #   menangani rasa fals akibat beda kunci di Render #92.
  # - Lebih kedengaran (Anwar setelah #100) + dinamika verse-lembut
  #   chorus-naik: otomasi vokal dinaikkan sekitar +1,5 dB dari #100,
  #   verse -1,5 -> 0,0 dB naik bertahap ke chorus +0,5 -> +1,9 dB,
  #   ramp halus detik 22-32 contoh (chorus masuk detik 30, yaitu 58
  #   detik lagu), tanpa lompatan. Musik diturunkan halus: verse
  #   -1,0 -> -1,6 dB ke chorus -0,3 -> -0,6 dB ramp yang sama.
  #   Selisih vokal-musik verse 1,6 dB dan chorus 2,5 dB sebelum
  #   sidechain, di antara #95 yang kurang kedengaran dan #94 yang
  #   terlalu menonjol. Sidechain ducking diperkuat halus threshold
  #   0,05 -> 0,03, ratio 2 -> 2,5, release 250 -> 300 ms agar vokal
  #   jelas tanpa musik berdenyut kasar.
  # - Lebih lembut empuk (Anwar setelah #100): kompresor vokal attack
  #   diperlambat lagi 35 -> 50 ms, release 250 -> 300 ms, ratio
  #   1,6 -> 1,4, threshold -18 dB, makeup 1,2 agar transien tidak
  #   kaku dan dinamika verse-chorus tidak diratakan; puncak vokal tetap
  #   dibatasi alimiter limit 0,89 supaya emosi naik tanpa berteriak.
  #   De-esser i 0,5 -> 0,6, presence diperhalus lagi +0,6 -> +0,3 dB
  #   @3,5 kHz, lowpass satu kutub 10 -> 8,5 kHz di jalur bersih
  #   melembutkan ujung atas tanpa menggerus artikulasi. Reverb sedikit
  #   lebih terasa dan hangat: aecho dua tap 65|130 ms decay
  #   0,17|0,09 (dari 55|110 ms decay 0,14|0,07 di #100), tetap wet
  #   rendah agar vokal tidak tenggelam.
  # - Bulat dipertahankan, lowshelf ditambah sangat tipis: 200 Hz
  #   +1,6 -> +1,8 dB (kehangatan dada), peaking 300 Hz +1,0 dB dan
  #   600 Hz +0,7 dB (low-mid), resonansi nasal diperhalus lagi
  #   peaking 1000 Hz +0,3 -> +0,15 dB Q1,2 dan 1200 Hz +0,2 ->
  #   +0,1 dB Q1,4 (karakter umum rekaman era awal, bukan
  #   meniru penyanyi tertentu), saturasi harmonik diperingan asoftclip
  #   tanh threshold 0,95 param 0,35 oversample 2 sebelum kompresor.
  #   Semua angka kecil agar tidak boomy/mendem.
  # - Vibrato relatif minim (arahan Anwar, nada lurus): vibrato=f=5.5:d=0.02
  #   pada vokal clone saja, sebelum reverb. Kedalaman turun drastis dari
  #   0,06 ke 0,02 sehingga nyaris nada lurus; cengkok tipis yang tersisa
  #   dari ornamen vokal sumber, bukan goyangan konstan. Berlaku sama A/B.
  # - Serak rock tetap sangat tipis, diturunkan lagi dari #100:
  #   setelah EQ bulat/nasal dan vibrato, vokal dipecah dua.
  #   Jalur bersih saturasi tanh threshold 0,95 param 0,35 +
  #   kompresor/de-esser/presence halus agar artikulasi lirik jelas.
  #   Jalur grit paralel khusus midrange lebih sempit dan ringan:
  #   highpass 350 Hz, lowpass 3200 Hz, peaking 1800 Hz +0,7 dB Q0,9,
  #   pre-drive volume +2 dB, asoftclip tanh threshold 0,65 output 0,6
  #   param 0,8 oversample 4, presence rock 2800 Hz +0,4 dB Q1. Blend
  #   grit diotomasi verse -28 dB naik halus ke chorus -21 dB ramp detik
  #   22-32 contoh (2 dB di bawah #100), jadi sisa serak hanya terasa
  #   tipis di chorus, tidak kasar/kaku, tanpa berteriak. Kedua jalur
  #   dicampur sebelum reverb/gain dinamika/alimiter yang sama. A/B sama.
  # Mastering akhir loudnorm -14 LUFS / TP -1,5. Guard durasi
  # asetpts+apad+atrim setelah loudnorm memastikan hasil tepat SEG_DUR
  # detik (rantai loudnorm/limiter dapat menggeser timestamp ~15 ms).
  ffmpeg -v error -y -i "$INST_USE" -i "$WORK/vokal-clone-$LABEL.wav" \
    -filter_complex "[1:a]aresample=48000,highpass=f=70,lowshelf=f=160:t=q:w=0.7:g=2.5,equalizer=f=250:t=q:w=0.9:g=1.8,equalizer=f=400:t=q:w=1:g=1.2,equalizer=f=600:t=q:w=1:g=0.7,vibrato=f=5.2:d=0.05,asoftclip=type=tanh:threshold=0.90:output=1:param=0.45:oversample=2,acompressor=threshold=-18dB:ratio=1.6:attack=40:release=300:makeup=1.3,deesser=i=0.6:m=0.5:f=0.5,equalizer=f=3000:t=q:w=1:g=0.5,lowpass=f=8000:poles=1,aecho=0.8:0.85:75|150:0.19|0.10,volume='pow(10\,if(lt(t\,22)\,-0.5\,if(gt(t\,32)\,2.4\,-0.5+2.9*(t-22)/10))/20)':eval=frame,alimiter=limit=0.89:level=false:latency=true,asplit=2[v][vsc];[0:a]aresample=48000,volume='pow(10\,if(lt(t\,22)\,-1.8\,if(gt(t\,32)\,-0.4\,-1.8+1.4*(t-22)/10))/20)':eval=frame[i];[i][vsc]sidechaincompress=threshold=0.03:ratio=2.5:attack=20:release=300:makeup=1[iduck];[iduck][v]amix=inputs=2:duration=first:normalize=0,loudnorm=I=-14:TP=-1.5:LRA=11,asetpts=N/SR/TB,apad=whole_dur=$SEG_DUR,atrim=0:$SEG_DUR[a]" \
    -map "[a]" -ar 48000 "$OUT/contoh-$LABEL.wav"
  ffmpeg -v error -y -i "$OUT/contoh-$LABEL.wav" \
    -codec:a libmp3lame -b:a 320k "$OUT/contoh-$LABEL.mp3"
done
cp "$WORK/vokal-clone-male-melayu-A-pitchminus5-musik-turun5.wav" "$OUT/vokal-clone-male-melayu-A-pitchminus5.wav"
cp "$WORK/vokal-clone-male-melayu-B-pitchminus2-musik-turun2.wav" "$OUT/vokal-clone-male-melayu-B-pitchminus2.wav"

stage "qc"
{
  echo "Uji cover clone VocalSet f8 e16 x Negoro Angin verse-chorus ${SEG_START}-$((SEG_START+SEG_DUR))s (chorus masuk 58s lagu = detik 30 contoh, ramp dinamika 22-32s)"
  echo "profil=male-indonesian-pop-melayu-deep-chest-bass-warm-legato-ornamen-melayu-bend-emosional-vibrato-ekspresif-dinamika-kuat-sedih-romantis batas=timbre-dasar-f8-wanita protect=0.5 index_rate=0.75 f0=rmvpe chest=lowshelf160Hz+2.5dB+250Hz+1.8dB+400Hz+1.2dB+600Hz+0.7dB+saturasi-tanh-threshold0.90-param0.45 vibrato=5.2Hz-depth0.05 dinamika=vokal-verse-0.5dB-ke-chorus+2.4dB-musik-verse-1.8dB-ke-chorus-0.4dB-ramp22-32s sidechain=threshold0.03-ratio2.5 kompresor=ratio1.6-attack40ms-release300ms alimiter0.89 lembut=lowpass8kHz+presence3kHz+0.5dB+deesser-i0.6+reverb75|150ms-decay0.19|0.10 grit=dihapus loudnorm=-14LUFS/TP-1.5"
  echo "transpose instrumental varian A/B: $(cat "$WORK/transpose-method.txt" 2>/dev/null || echo tidak tercatat)"
  echo "-- keseimbangan vokal vs musik (volumedetect)"
  for f in "$WORK/vokal-clone-male-melayu-A-pitchminus5-musik-turun5.wav" "$WORK/vokal-clone-male-melayu-B-pitchminus2-musik-turun2.wav" "$INST_TURUN5" "$INST_TURUN2"; do
    echo "   $(basename "$f")"
    ffmpeg -i "$f" -af volumedetect -f null - 2>&1 | grep -E 'mean_volume|max_volume' | sed 's/^/   /'
  done
  for LABEL in male-melayu-A-pitchminus5-musik-turun5 male-melayu-B-pitchminus2-musik-turun2; do
    echo "-- contoh-$LABEL.mp3"
    ffprobe -v error -show_entries format=duration,size -of default=noprint_wrappers=1 "$OUT/contoh-$LABEL.mp3"
    ffmpeg -i "$OUT/contoh-$LABEL.mp3" -af loudnorm=print_format=json -f null - 2>&1 | tail -n 15
    ffmpeg -i "$OUT/contoh-$LABEL.mp3" -af volumedetect -f null - 2>&1 | grep -E 'mean_volume|max_volume'
  done
} > "$OUT/qc-uji-cover.txt" 2>&1
cat "$OUT/qc-uji-cover.txt"
echo "== Uji cover selesai =="
