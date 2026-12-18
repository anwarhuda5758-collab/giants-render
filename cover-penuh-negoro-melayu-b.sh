#!/usr/bin/env bash
# =============================================================================
# cover-penuh-negoro-melayu-b.sh
# Cover PENUH Negoro Angin varian B pria Melayu pilihan Anwar (2026-12-19):
# RVC pitch -2, instrumental transpose -2 semitone (kunci sama), profil
# male Indonesian pop Melayu deep chest resonance, bass hangat tebal,
# legato mengalir, ornamen Melayu, vibrato ekspresif 5.2Hz depth 0.05,
# dinamika kuat, sedih romantis, vokal jelas kedengaran lembut empuk.
# Setelan mix PERSIS contoh B Render #102; satu-satunya penyesuaian waktu:
# ramp dinamika verse->chorus digeser dari detik 22-32 contoh (segmen
# mulai 28s) ke detik 50-60 lagu penuh (chorus masuk 58s), nilai gain sama.
# Sumber negoro-angin-asli.mp3 durasi penuh tercek 307,920 detik (5:08),
# 6.186.882 byte. Demucs htdemucs two-stems + RVC rmvpe protect 0.5
# index_rate 0.75, mastering loudnorm -14 LUFS / TP -1,5.
# Visual kartu pemutar senja bergerak realistis (sampul nyata ibu berkebaya
# di teras, asap kopi mengepul, nada emas melayang dari radio, dial radio
# berdenyut + jarum bergerak, vinyl berputar, waveform showcqt emas hidup,
# progress bar, judul Negoro Angin, branding Senja Dangdut Lawas).
# SATU job GitHub Actions: audio cover + visual digabung jadi video siap
# upload output/negoro-angin-cover-melayu-b.mp4 (1280x720 24fps) +
# output/negoro-angin-cover-melayu-b-audio.mp3 + paket STATUS/QC/frame di
# output/paket-cover-penuh-negoro-melayu-b.mp4 (ZIP di ekor MP4).
# JANGAN jalankan lokal/VPS. JANGAN upload sebelum Anwar cek hasil akhir.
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
COVER_ID="${COVER_ID:-1ojlms4Tnk-2yocnTeTdcFZnrmUs4pD1J}"
COVER_SIZE="${COVER_SIZE:-548326}"
COVER_SHA256="${COVER_SHA256:-6822476c8b7925760ce36a89ecc7af5db5fa50ce13f7bd2fc24aff446a0de5f3}"
RVC_COMMIT="${RVC_COMMIT:-81eed5e8f68b6bed1789f682fe78cdd324495afc}"
HF_REVISION="${HF_REVISION:-e6d0c1a17da07c33557852f9dfa2bd44cc75737d}"

WORK="${WORK:-$PWD/cover-penuh-work}"
OUT="${OUT:-$PWD/output}"
mkdir -p "$WORK" "$OUT"
START_TS="$(date +%s)"
STAGE="setup"
stage() { STAGE="$1"; echo "== [$STAGE] elapsed=$(( $(date +%s) - START_TS ))s =="; }
log() { echo "[cover-penuh] $*"; }

package_output() {
  rc=$?
  trap - EXIT
  set +e
  mkdir -p "$OUT"
  {
    echo "exit_code=$rc"
    echo "stage_terakhir=$STAGE"
    echo "cover_penuh=negoro-angin varian=B-male-melayu pitch=-2 musik-transpose=-2 durasi_sumber=307.920s profil=male-indonesian-pop-melayu-deep-chest-bass-warm-legato-ornamen-melayu-vibrato-ekspresif-5.2Hz-depth0.05-dinamika-kuat-sedih-romantis protect=0.5 index_rate=0.75 f0=rmvpe chest=lowshelf160Hz+2.5dB,250Hz+1.8dB,400Hz+1.2dB,600Hz+0.7dB,saturasi-tanh-threshold0.90-param0.45 dinamika=vokal-verse-0.5dB-ke-chorus+2.4dB,musik-verse-1.8dB-ke-chorus-0.4dB,ramp50-60s-lagu-penuh sidechain=threshold0.03-ratio2.5-attack20ms-release300ms kompresor=ratio1.6-attack40ms-release300ms alimiter0.89 lembut-empuk=lowpass8kHz,presence3kHz+0.5dB,deesser-i0.6,reverb-aecho75|150ms-decay0.19|0.10 loudnorm=-14LUFS/TP-1.5 visual=kartu-pemutar-senja-bergerak-asap-kopi-nada-radio-vinyl-showcqt-emas 1280x720-24fps"
    echo "elapsed_detik=$(( $(date +%s) - START_TS ))"
  } > "$OUT/STATUS.txt"
  rm -f "$OUT/paket-cover-penuh-negoro-melayu-b.mp4"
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
  cat "$tmp_mp4" "$tmp_zip" > "$OUT/paket-cover-penuh-negoro-melayu-b.mp4"
  rm -f "$tmp_mp4" "$tmp_zip"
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
         deesser lowpass aecho alimiter sidechaincompress amix showcqt \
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
download_checked "$AUDIO_URL" negoro-angin-asli.mp3 "$AUDIO_SIZE" "$AUDIO_SHA256" "audio Negoro Angin penuh"
download_checked "https://drive.usercontent.google.com/download?id=$COVER_ID&export=download&confirm=t" sampul-senja-nyata.jpg "$COVER_SIZE" "$COVER_SHA256" "sampul senja nyata"
ADUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 negoro-angin-asli.mp3)"
log "Durasi sumber penuh: ${ADUR}s (target tercek 307.920s)"
python3 -c "import sys; sys.exit(0 if 300 < float('$ADUR') < 316 else 1)" \
  || { echo "ABORT: durasi sumber ${ADUR}s di luar rentang lagu penuh"; exit 1; }
DUR="$(python3 -c "print(f'{float(\"$ADUR\"):.3f}')")"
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

stage "audio-penuh"
ffmpeg -v error -y -i "$WORK/negoro-angin-asli.mp3" -ar 44100 -ac 2 "$WORK/full.wav"
ffprobe -v error -show_entries format=duration -of csv=p=0 "$WORK/full.wav"

stage "demucs-penuh"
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

stage "transpose-instrumental-turun2"
INST_TURUN2="$WORK/instrumental-turun2.wav"
FACTOR="$(awk 'BEGIN{printf "%.16f", 2^(-2/12)}')"
TEMPO="$(awk 'BEGIN{printf "%.16f", 2^(2/12)}')"
if ffmpeg -hide_banner -filters 2>/dev/null | grep -q ' rubberband '; then
  echo "rubberband=pitch=$FACTOR (semitone -2)" > "$WORK/transpose-method.txt"
  ffmpeg -v error -y -i "$INST" -af "rubberband=pitch=$FACTOR" -ar 44100 -ac 2 -c:a pcm_s16le "$INST_TURUN2"
else
  echo "asetrate+atempo semitone -2 factor=$FACTOR tempo=$TEMPO" > "$WORK/transpose-method.txt"
  ffmpeg -v error -y -i "$INST" -af "asetrate=44100*$FACTOR,aresample=44100,atempo=$TEMPO" -ar 44100 -ac 2 -c:a pcm_s16le "$INST_TURUN2"
fi
[ -s "$INST_TURUN2" ] || { echo "ABORT: instrumental transpose kosong"; exit 1; }
IDUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$INST_TURUN2")"
echo "Transpose -2: $(cat "$WORK/transpose-method.txt") durasi=${IDUR}s target ${DUR}s"
awk -v d="$IDUR" -v t="$DUR" 'BEGIN{diff=d-t; if(diff<0)diff=-diff; exit !(diff<0.5)}' \
  || { echo "ABORT: durasi transpose menyimpang"; exit 1; }

stage "rvc-inferensi-pitchminus2"
rm -f "$CHUNK_DIR"/out-*.wav
i=0; total=$(ls "$CHUNK_DIR"/in-*.wav | wc -l)
for src in "$CHUNK_DIR"/in-*.wav; do
  i=$((i+1)); dst="${src/in-/out-}"
  echo "RVC pitch -2 $i/$total: $(basename "$src") -> $(basename "$dst")"
  python -m infer.cli \
    --model vocalset-f8-wanita_e16_s832.pth \
    --pitch -2 \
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
: > "$WORK/concat-clone.txt"
for f in "$CHUNK_DIR"/out-*.wav; do echo "file '$f'" >> "$WORK/concat-clone.txt"; done
ffmpeg -v error -y -f concat -safe 0 -i "$WORK/concat-clone.txt" -c:a pcm_s16le "$WORK/vokal-clone-melayu-b.wav"
[ -s "$WORK/vokal-clone-melayu-b.wav" ] || { echo "ABORT: vokal clone kosong"; exit 1; }
ffprobe -v error -show_entries format=duration -of csv=p=0 "$WORK/vokal-clone-melayu-b.wav"

stage "mix-mastering-melayu-b"
# Filter PERSIS contoh B Render #102; ramp dinamika 50-60s lagu penuh
# (contoh 22-32s + offset segmen 28s; chorus masuk 58s).
ffmpeg -v error -y -i "$INST_TURUN2" -i "$WORK/vokal-clone-melayu-b.wav" \
  -filter_complex "[1:a]aresample=48000,highpass=f=70,lowshelf=f=160:t=q:w=0.7:g=2.5,equalizer=f=250:t=q:w=0.9:g=1.8,equalizer=f=400:t=q:w=1:g=1.2,equalizer=f=600:t=q:w=1:g=0.7,vibrato=f=5.2:d=0.05,asoftclip=type=tanh:threshold=0.90:output=1:param=0.45:oversample=2,acompressor=threshold=-18dB:ratio=1.6:attack=40:release=300:makeup=1.3,deesser=i=0.6:m=0.5:f=0.5,equalizer=f=3000:t=q:w=1:g=0.5,lowpass=f=8000:poles=1,aecho=0.8:0.85:75|150:0.19|0.10,volume='pow(10\,if(lt(t\,50)\,-0.5\,if(gt(t\,60)\,2.4\,-0.5+2.9*(t-50)/10))/20)':eval=frame,alimiter=limit=0.89:level=false:latency=true,asplit=2[v][vsc];[0:a]aresample=48000,volume='pow(10\,if(lt(t\,50)\,-1.8\,if(gt(t\,60)\,-0.4\,-1.8+1.4*(t-50)/10))/20)':eval=frame[i];[i][vsc]sidechaincompress=threshold=0.03:ratio=2.5:attack=20:release=300:makeup=1[iduck];[iduck][v]amix=inputs=2:duration=first:normalize=0,loudnorm=I=-14:TP=-1.5:LRA=11,asetpts=N/SR/TB,apad=whole_dur=$DUR,atrim=0:$DUR[a]" \
  -map "[a]" -ar 48000 "$WORK/cover-audio-master.wav"
ffmpeg -v error -y -i "$WORK/cover-audio-master.wav" \
  -codec:a libmp3lame -b:a 320k "$OUT/negoro-angin-cover-melayu-b-audio.mp3"
cp "$WORK/vokal-clone-melayu-b.wav" "$OUT/vokal-clone-melayu-b.wav"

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
cd.text((880, 61), "COVER MELAYU", font=F(40), fill=(255, 255, 255, 255), anchor="mm")
# badge + judul kanan
cd.rounded_rectangle([700, 150, 952, 196], 23, fill=(212, 160, 32, 255))
cd.text((826, 173), "COVER MELAYU", font=F(27), fill=(50, 28, 0, 255), anchor="mm")
title = "NEGORO ANGIN"; ts = 63
while ts > 30 and cd.textlength(title, font=F(ts)) > 495: ts -= 2
cd.text((700, 242), title, font=F(ts), fill=(255, 255, 255, 255), anchor="lm")
cd.text((700, 306), "Cover Pria Pop Melayu", font=F(32), fill=(255, 225, 170, 255), anchor="lm")
cd.text((700, 352), "Lagu Jawa Terbaru 2026", font=F(28), fill=(240, 210, 255, 255), anchor="lm")
cd.text((640, 662), "Negoro Angin - Cover Senja Dangdut Lawas",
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

stage "render-video-penuh"
FRAMES="$(python3 -c "import math; print(math.ceil(float('$DUR')*24))")"
FILTER="[0:v]fps=24,setsar=1,hue=h='7*sin(t/8)':s=1[bg];"
FILTER+="[1:v]scale=380:380,format=rgba,rotate=angle='t*0.9':ow=380:oh=380:c=none[vin];"
FILTER+="[bg][vin]overlay=x=300:y=175:shortest=1[b1];"
FILTER+="[2:v]scale=880:880,zoompan=z='1+0.05*on/${FRAMES}':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=1:s=400x400:fps=24,format=rgba[cov];"
FILTER+="[b1][cov]overlay=x=90:y=165:shortest=1[b2];"
FILTER+="[3:v]format=rgba[card];[b2][card]overlay=x=0:y=0:shortest=1[b3];"
FILTER+="[4:v]fps=24,format=rgba[anim];[b3][anim]overlay=x=0:y=0:shortest=1[b4];"
FILTER+="[5:a]asplit=2[aout0][avis];"
FILTER+="[avis]highpass=f=80,bass=g=-6,treble=g=6,volume=4dB,showcqt=s=480x110:fps=24:bar_h=110:axis_h=0:sono_h=0:axis=0:bar_v=22:bar_g=1.5:tc=0.3:count=6:basefreq=50:endfreq=12000:cscheme=1|0.85|0.2|1|0.85|0.2,scale=500:110:flags=neighbor,format=rgba,colorkey=0x000000:0.15:0.1,colorchannelmixer=aa=0.95[viz];"
FILTER+="[b4][viz]overlay=x=700:y=398:shortest=1,"
FILTER+="drawbox=x=700:y=528:w=500:h=8:color=white@0.35:t=fill,"
FILTER+="drawbox=x=700:y=528:w='500*min(t/${DUR},1)':h=8:color=0xFFC93C:t=fill,"
FILTER+="drawbox=x='694+500*min(t/${DUR},1)':y=521:w=12:h=22:color=white:t=fill,"
FILTER+="drawtext=fontfile=${FONT}:text='0\\:00':fontsize=24:fontcolor=white:x=700:y=545,"
FILTER+="drawtext=fontfile=${FONT}:text='5\\:08':fontsize=24:fontcolor=white:x=1152:y=545,"
FILTER+="format=yuv420p,setsar=1[vout];"
FILTER+="[aout0]aresample=48000,apad=whole_dur=$DUR,atrim=0:$DUR[aout]"
log "Render video penuh ${DUR}s frames ${FRAMES} CRF20 maxrate 2500k..."
ffmpeg -y -v error -stats \
  -loop 1 -framerate 24 -t "$DUR" -i "$WORK/bg.png" \
  -loop 1 -framerate 24 -t "$DUR" -i "$WORK/vinyl.png" \
  -loop 1 -framerate 24 -t "$DUR" -i "$WORK/cover.png" \
  -loop 1 -framerate 24 -t "$DUR" -i "$WORK/card.png" \
  -framerate 24 -stream_loop -1 -t "$DUR" -i "$WORK/anim/frame%04d.png" \
  -i "$WORK/cover-audio-master.wav" \
  -filter_complex "$FILTER" -map "[vout]" -map "[aout]" \
  -c:v libx264 -preset veryfast -crf 20 -maxrate 2500k -bufsize 5000k \
  -r 24 -g 48 -c:a aac -b:a 192k -ar 48000 -ac 2 \
  -t "$DUR" -frames:v "$FRAMES" -movflags +faststart \
  "$OUT/negoro-angin-cover-melayu-b.mp4"
[ -s "$OUT/negoro-angin-cover-melayu-b.mp4" ] || { echo "ABORT: video hasil tidak ada"; exit 1; }

stage "qc"
{
  echo "Cover penuh Negoro Angin varian B male Melayu pitch -2 musik -2, durasi sumber ${DUR}s"
  echo "transpose: $(cat "$WORK/transpose-method.txt")"
  ffprobe -v error -show_entries format=duration,size -show_entries stream=codec_type,codec_name,width,height,r_frame_rate,sample_rate -of default=noprint_wrappers=1 "$OUT/negoro-angin-cover-melayu-b.mp4"
  echo "-- loudnorm terukur audio cover"
  ffmpeg -i "$OUT/negoro-angin-cover-melayu-b-audio.mp3" -af loudnorm=print_format=json -f null - 2>&1 | tail -n 15
  ffmpeg -i "$OUT/negoro-angin-cover-melayu-b.mp4" -af volumedetect -f null - 2>&1 | grep -E 'mean_volume|max_volume'
} > "$OUT/qc-cover-penuh.txt" 2>&1
cat "$OUT/qc-cover-penuh.txt"
OW="$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$OUT/negoro-angin-cover-melayu-b.mp4")"
OH="$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$OUT/negoro-angin-cover-melayu-b.mp4")"
ODUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT/negoro-angin-cover-melayu-b.mp4")"
[ "$OW" = "1280" ] && [ "$OH" = "720" ] || { echo "ABORT: hasil bukan 1280x720: ${OW}x${OH}"; exit 1; }
python3 -c "import sys; sys.exit(0 if abs(float('$ODUR')-float('$DUR'))<2 else 1)" \
  || { echo "ABORT: durasi hasil ${ODUR}s menyimpang dari ${DUR}s"; exit 1; }
for t in 10 60 180 300; do
  ffmpeg -y -v error -ss "$t" -i "$OUT/negoro-angin-cover-melayu-b.mp4" \
    -frames:v 1 "$OUT/frame-cover-${t}s.jpg"
done
log "SELESAI: output/negoro-angin-cover-melayu-b.mp4 (${ODUR}s) siap dicek Anwar sebelum upload"
