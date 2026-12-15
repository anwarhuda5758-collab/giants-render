#!/usr/bin/env bash
# =============================================================================
# vocalset-2-training-rvc.sh
# Install RVC + training 1 penyanyi wanita VocalSet di GitHub Actions (Ubuntu,
# CPU saja, TANPA GPU). Target repo: anwarhuda5758-collab/giants-render.
#
# CARA PAKAI (di workflow GitHub Actions, JANGAN di mesin utama/VPS):
#   jobs:
#     rvc:
#       runs-on: ubuntu-24.04
#       timeout-minutes: 350        # batas keras job GitHub = 360 menit
#       steps:
#         - uses: actions/checkout@v4
#         - run: bash vocalset-2-training-rvc.sh
#         - uses: actions/upload-artifact@v4
#           if: always()
#           with: { name: rvc-vocalset, path: output/ }
#
# SAFETY-CHECK (15 Des 2026, baca teks saja, tidak menjalankan kode repo):
#   - RVC-Project/Retrieval-based-Voice-Conversion-WebUI: lisensi MIT
#     (LICENSE di repo), commit dipin di bawah. Sistem menandai clone repo ini
#     execution-risk, jadi hanya jalankan di runner GitHub Actions terisolasi,
#     tanpa secret/token apa pun di job ini.
#   - Dependensi CPU: torch/torchaudio/torchvision 2.4.1+cpu, gradio 3.14,
#     faiss-cpu, librosa, transformers 4.49, dll. (requirments_cpu_py312.txt,
#     ejaan nama file memang begitu dari upstream). File itu menunjuk mirror
#     PyPI Tiongkok; skrip ini MENGGANTINYA ke PyPI + download.pytorch.org resmi.
#   - Submodule VST (iPlug2/vst3sdk/vst2sdk) TIDAK diambil: tidak perlu training.
#   - Bobot pretrained dari HF lj1995/VoiceConversionWebUI (tag lisensi MIT),
#     revisi dipin. File .pth bisa membawa kode saat dimuat -> hanya dari repo
#     resmi ini, hanya di runner terisolasi.
#   - VocalSet (Zenodo 1442513): CC BY 4.0, wajib atribusi (ditulis ke output).
#     Zip VocalSet11.zip diverifikasi MD5 resmi sebelum diekstrak.
#
# REALITA CPU (jujur): training RVC v2 40k di CPU ~6 mnt/epoch untuk 9 mnt data
# di Xeon 24-thread; runner GitHub 4 vCPU jauh lebih lambat (perkiraan
# 8-15 mnt/epoch untuk 10 mnt data, batch 4). Model layak umumnya 100-300
# epoch = TIDAK muat 6 jam di CPU. Skrip ini pilot: target EPOCHS=50 tapi
# dipotong TRAIN_TIMEOUT, bobot disimpan tiap 5 epoch, jadi hasil parsial
# tetap bisa dipakai/diuji dan checkpoint G/D bisa dilanjutkan di job berikut.
# Untuk model final: GPU (Colab/Kaggle/rental) 100+ epoch, atau beberapa job
# CPU berurutan dengan resume checkpoint.
# =============================================================================
set -euo pipefail

# ---- Parameter (bisa dioverride dari env workflow) ---------------------------
SINGER_ID="${SINGER_ID:-f2}"        # ID penyanyi wanita VocalSet: f1..f9
EXP_NAME="${EXP_NAME:-vocalset-${SINGER_ID}-wanita}"
MAX_MINUTES="${MAX_MINUTES:-10}"    # menit audio latih (lebih banyak = lebih lambat/epoch)
EPOCHS="${EPOCHS:-50}"              # target; hampir pasti terpotong TRAIN_TIMEOUT di CPU
SAVE_EVERY="${SAVE_EVERY:-5}"
TRAIN_TIMEOUT="${TRAIN_TIMEOUT:-14400}"  # detik (4 jam) untuk fase training saja
F0_METHOD="${F0_METHOD:-rmvpe}"     # rmvpe (bagus, lambat di CPU) | pm (cepat)
RVC_COMMIT="81eed5e8f68b6bed1789f682fe78cdd324495afc"
HF_REVISION="e6d0c1a17da07c33557852f9dfa2bd44cc75737d"
VOCALSET_URL="https://zenodo.org/records/1442513/files/VocalSet11.zip?download=1"
VOCALSET_MD5="0c09396242f946e7111ad7d8fc649b81"

WORK="${WORK:-$PWD/rvc-work}"
OUT="${OUT:-$PWD/output}"
mkdir -p "$WORK" "$OUT"
cd "$WORK"

NPROC="$(nproc)"
RAM_GB="$(awk '/MemTotal/ {printf "%d", $2/1024/1024}' /proc/meminfo)"
# Batch: 4 di runner 16 GB; 2 kalau RAM kecil (repo privat bisa 7 GB).
BATCH="${BATCH:-$([ "$RAM_GB" -ge 10 ] && echo 4 || echo 2)}"
export OMP_NUM_THREADS="$NPROC" MKL_NUM_THREADS="$NPROC" MALLOC_ARENA_MAX=2
export TOKENIZERS_PARALLELISM=false HF_HUB_DISABLE_TELEMETRY=1
echo "== CPU=$NPROC RAM=${RAM_GB}GB batch=$BATCH singer=$SINGER_ID epoch_target=$EPOCHS =="
df -h . | tail -1; free -h | head -2

# ---- 1. Dependensi sistem + Python 3.12 --------------------------------------
sudo apt-get update -qq
sudo apt-get install -y -qq ffmpeg unzip libsndfile1 libportaudio2 python3.12-venv >/dev/null
python3.12 -m venv .venv
# shellcheck disable=SC1091
source .venv/bin/activate
python -m pip install -q --upgrade pip setuptools wheel

# ---- 2. Clone RVC (commit dipin, tanpa submodule) ----------------------------
if [ ! -d rvc/.git ]; then
  git init -q rvc && cd rvc
  git remote add origin https://github.com/RVC-Project/Retrieval-based-Voice-Conversion-WebUI.git
  git fetch -q --depth 1 origin "$RVC_COMMIT"
  git checkout -q FETCH_HEAD
  cd ..
fi
cd rvc
[ "$(git rev-parse HEAD)" = "$RVC_COMMIT" ] || { echo "Commit RVC tidak cocok, berhenti."; exit 1; }
# Skrip training upstream mengimpor package train.* / infer.* dari root repo
# RVC, jadi root repo wajib ada di PYTHONPATH. TAPI itu saja tidak cukup:
# "python train/train.py" memasukkan folder train/ ke sys.path[0], sehingga
# "from train import utils" menemukan file train/train.py itu sendiri sebagai
# modul top-level "train" -> ImportError circular import utils (run #42,
# gagal di preprocessing). Semua entry point upstream WAJIB dijalankan
# sebagai modul dari root repo: "python -m train.train", "-m train.preprocess",
# "-m train.dataset.extract_f0", dst. Jangan kembali ke "python train/...py".
export PYTHONPATH="$PWD${PYTHONPATH:+:$PYTHONPATH}"

# Requirements CPU, tapi index diganti ke sumber resmi (bukan mirror upstream).
grep -vE '^--(extra-)?index-url' requirments_cpu_py312.txt > /tmp/req-cpu.txt
python -m pip install -q -r /tmp/req-cpu.txt \
  --index-url https://pypi.org/simple \
  --extra-index-url https://download.pytorch.org/whl/cpu
python -m pip install -q "huggingface_hub>=0.24"
python -c "import torch; print('torch', torch.__version__, 'cuda?', torch.cuda.is_available())"

# Cek import MURAH sebelum unduhan pretrained/dataset yang lama: pastikan
# package train/infer/configs/tools/i18n ter-resolve dari root repo (bukan
# file train/train.py) dan semua modul yang dipakai entry point training
# bisa diimpor. Entry point-nya sendiri (train.train, train.preprocess, ...)
# tidak diimpor di sini karena mereka mem-parse sys.argv saat import.
# Kalau ini gagal, job berhenti dalam hitungan menit, bukan setelah ~30 mnt.
python - <<'PYEOF'
import os, sys
import train
assert hasattr(train, "__path__"), (
    "modul 'train' ter-resolve ke file, bukan package: %r" % (getattr(train, "__file__", None),))
root = os.path.realpath(os.getcwd())
for name in ("train.utils", "train.data_utils", "train.losses",
             "train.mel_processing", "train.process_ckpt",
             "train.dataset.slicer2", "infer.audio", "infer.hubert",
             "infer.module.commons", "configs.config", "i18n.i18n",
             "tools.progress", "tools.multispeaker"):
    mod = __import__(name, fromlist=["__name__"])
    path = os.path.realpath(mod.__file__)
    assert path.startswith(root + os.sep), "%s dari luar root repo: %s" % (name, path)
    print("import OK:", name)
print("== Cek import training OK ==")
PYEOF

# ---- 3. Bobot pretrained (hanya yang perlu: HuBERT, RMVPE, f0 40k v2, mute) --
mkdir -p assets/weights assets/indices logs
hf download lj1995/VoiceConversionWebUI --revision "$HF_REVISION" \
  --include "hubert_base/*" --local-dir assets >/dev/null
hf download lj1995/VoiceConversionWebUI rmvpe.pt --revision "$HF_REVISION" \
  --local-dir assets/rmvpe >/dev/null
hf download lj1995/VoiceConversionWebUI \
  pretrained_v2/f0G40k.pth pretrained_v2/f0D40k.pth \
  --revision "$HF_REVISION" --local-dir assets >/dev/null
hf download lj1995/VoiceConversionWebUI mute.zip --revision "$HF_REVISION" \
  --local-dir .model-downloads >/dev/null
python -m zipfile -e .model-downloads/mute.zip logs
for f in assets/hubert_base/pytorch_model.bin assets/rmvpe/rmvpe.pt \
         assets/pretrained_v2/f0G40k.pth assets/pretrained_v2/f0D40k.pth \
         logs/mute/0_gt_wavs/mute40k.wav; do
  [ -s "$f" ] || { echo "File pretrained hilang: $f"; exit 1; }
done
echo "== Pretrained OK =="

# ---- 4. Dataset VocalSet: 1 penyanyi wanita, teknik nyanyi wajar saja --------
cd "$WORK"
if [ ! -s VocalSet11.zip ]; then
  curl -fL --retry 3 -o VocalSet11.zip "$VOCALSET_URL"
fi
echo "$VOCALSET_MD5  VocalSet11.zip" | md5sum -c -
mkdir -p vocalset-raw dataset
unzip -q -o VocalSet11.zip -d vocalset-raw
rm -f VocalSet11.zip

# Pilih wav milik SINGER_ID (nama file f2_... / folder female2), buang teknik
# yang merusak model nyanyi (spoken/inhaled/lip_trill/vocal_fry/trill/breathy),
# urutkan, lalu ambil sampai MAX_MINUTES. Konversi ke WAV 40 kHz mono.
python3 - "$SINGER_ID" "$MAX_MINUTES" <<'PYEOF'
import os, re, subprocess, sys
singer, max_min = sys.argv[1].lower(), float(sys.argv[2])
num = singer.lstrip("f")
pat = re.compile(r"(^|[/_])f%s([/_]|$)|female%s([/_]|$)" % (num, num))
bad = ("spoken", "inhaled", "lip_trill", "vocal_fry", "trill", "trillo", "breathy")
cands = []
for root, _dirs, files in os.walk("vocalset-raw"):
    for fn in files:
        p = os.path.join(root, fn)
        low = p.lower()
        if fn.lower().endswith(".wav") and pat.search(low) and not any(b in low for b in bad):
            cands.append(p)
cands.sort()
if not cands:
    sys.exit("Tidak ada wav untuk penyanyi %s di VocalSet11" % singer)
total, picked = 0.0, []
for p in cands:
    dur = float(subprocess.check_output(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration",
         "-of", "csv=p=0", p]).strip() or 0)
    if total + dur > max_min * 60 and picked:
        continue
    picked.append(p); total += dur
    if total >= max_min * 60:
        break
print("Dipilih %d file, total %.1f menit" % (len(picked), total / 60))
for i, p in enumerate(picked):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", p, "-ac", "1",
                    "-ar", "40000", "dataset/%03d.wav" % i], check=True)
PYEOF
rm -rf vocalset-raw
ls dataset | wc -l

# ---- 5. Preprocess + ekstraksi F0 + fitur HuBERT (semua CPU) -----------------
cd "$WORK/rvc"
export PYTHONPATH="$PWD${PYTHONPATH:+:$PYTHONPATH}"
mkdir -p "logs/$EXP_NAME"
python -m train.preprocess "$WORK/dataset" 40000 "$NPROC" \
  "$PWD/logs/$EXP_NAME" False 3.0
python -m train.dataset.extract_f0 cpu "$PWD/logs/$EXP_NAME" "$NPROC" "$F0_METHOD"
python -m train.dataset.extract_hubert_feature cpu 1 0 \
  "$PWD/logs/$EXP_NAME" v2 False
echo "== Ekstraksi fitur selesai =="

# ---- 6. filelist.txt + config.json (meniru logika WebUI upstream) ------------
# RVC v2 40k memakai configs/v1/40k.json di upstream (tidak ada v2/40k.json).
python3 - "$EXP_NAME" <<'PYEOF'
import os, random, shutil, sys
exp = sys.argv[1]; base = os.path.join("logs", exp)
names = None
for d in ("0_gt_wavs", "3_feature768", "2a_f0", "2b-f0nsf"):
    s = {os.path.splitext(f)[0] for f in os.listdir(os.path.join(base, d))}
    names = s if names is None else names & s
assert names, "Tidak ada slice valid hasil preprocess/ekstraksi"
lines = []
for n in sorted(names):
    b = os.path.abspath(base)
    lines.append("%s/0_gt_wavs/%s.wav|%s/3_feature768/%s.npy|%s/2a_f0/%s.wav.npy|%s/2b-f0nsf/%s.wav.npy|0"
                 % (b, n, b, n, b, n, b, n))
m = os.path.abspath("logs/mute")
for _ in range(2):
    lines.append("%s/0_gt_wavs/mute40k.wav|%s/3_feature768/mute.npy|%s/2a_f0/mute.wav.npy|%s/2b-f0nsf/mute.wav.npy|0"
                 % (m, m, m, m))
random.Random(1234).shuffle(lines)
open(os.path.join(base, "filelist.txt"), "w").write("\n".join(lines) + "\n")
shutil.copyfile("configs/v1/40k.json", os.path.join(base, "config.json"))
print("filelist:", len(lines), "baris")
PYEOF

# ---- 7. Training CPU dengan batas waktu keras --------------------------------
# Tanpa -g: upstream mendeteksi tidak ada GPU dan jatuh ke CPU (fp32).
# -sw 1: simpan bobot siap pakai tiap SAVE_EVERY epoch; -l 1: checkpoint
# G/D terbaru saja (untuk resume job berikutnya). -c 0: tanpa cache GPU.
set +e
timeout --signal=INT --kill-after=120 "$TRAIN_TIMEOUT" \
  python -m train.train -e "$EXP_NAME" -sr 40k -f0 1 -bs "$BATCH" \
    -te "$EPOCHS" -se "$SAVE_EVERY" \
    -pg assets/pretrained_v2/f0G40k.pth -pd assets/pretrained_v2/f0D40k.pth \
    -l 1 -c 0 -sw 1 -v v2
TRAIN_RC=$?
set -e
echo "== Training berhenti rc=$TRAIN_RC (124/130 = kena batas waktu, hasil parsial dipakai) =="
ls -lh assets/weights/ "logs/$EXP_NAME"/*.pth 2>/dev/null || true

# ---- 8. Index FAISS + kemas output -------------------------------------------
python -m train.train_index "$EXP_NAME" v2 "$PWD/assets/indices" "$NPROC" single || \
  echo "PERINGATAN: train_index gagal, model .pth tetap dikemas tanpa index."

mkdir -p "$OUT"
cp -v assets/weights/"$EXP_NAME"*.pth "$OUT"/ 2>/dev/null || \
  echo "PERINGATAN: belum ada bobot .pth (training belum mencapai $SAVE_EVERY epoch?)"
cp -v assets/indices/*.index "$OUT"/ 2>/dev/null || true
cp -v "logs/$EXP_NAME"/added_*.index "$OUT"/ 2>/dev/null || true
# Checkpoint resume untuk job CPU berikutnya (taruh kembali ke logs/<exp>/).
cp -v "logs/$EXP_NAME"/G_2333333.pth "logs/$EXP_NAME"/D_2333333.pth "$OUT"/ 2>/dev/null || true
cp -v "logs/$EXP_NAME"/train.log "$OUT"/ 2>/dev/null || true
cat > "$OUT/ATRIBUSI.txt" <<EOF
Model RVC v2 40kHz dilatih dari VocalSet (penyanyi $SINGER_ID).
VocalSet: Wilkins, Seetharaman, Wahl & Pardo (2018), Zenodo 1442513,
lisensi CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/).
Kode RVC: RVC-Project, lisensi MIT. Bobot pretrained: lj1995/VoiceConversionWebUI (MIT).
Penyanyi VocalSet tidak meng-endorse hasil ini.
EOF
(cd "$OUT" && sha256sum -- * > SHA256SUMS.txt) || true
ls -lh "$OUT"
echo "SELESAI. Artefak di $OUT (upload sebagai artifact workflow)."
