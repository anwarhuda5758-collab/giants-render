#!/usr/bin/env bash
# =============================================================================
# dj-tiktok-jedag-jedug.sh — DJ TikTok Terbaru 2026 visual JEDAG JEDUG
# (ATM referensi Anwar, dimodifikasi): logo lingkaran besar di tengah,
# blob waveform pink/magenta berdenyut mengikuti bass mengelilingi logo,
# latar gelap dramatis magenta. Branding SENJA DANGDUT LAWAS; logo tengah
# sampul senja nyata dalam lingkaran. TANPA logo/nama DJ Escobar, TANPA
# wajah anime referensi.
# Blob digambar per frame dari envelope bass audio asli (bandpass ~90Hz,
# RMS per frame, attack cepat release halus) -> jedag jedug sinkron beat,
# logo ikut pulse/zoom halus mengikuti drop.
# Audio: file DJ Anwar dari Drive, loudnorm -14 LUFS / TP -1,5 (sumber
# -7,45 LUFS TP +8,66 terlalu keras), tanpa pitch. Sumber 2012,016s,
# senyap akhir 96,7s dipotong -> DUR 1918s (31:58). 1280x720 24fps.
# =============================================================================
set -euo pipefail

AUDIO_ID="${AUDIO_ID:-12W9OlcEdnrepjxP1H-D-ZBuFUY3FQ2cr}"
AUDIO_SIZE="${AUDIO_SIZE:-40355508}"
AUDIO_SHA256="${AUDIO_SHA256:-161f08204bc4e0b6333a0ebcf714382fd4a6dd9fa76cb9013988de7662cd8b44}"
COVER_ID="${COVER_ID:-1ojlms4Tnk-2yocnTeTdcFZnrmUs4pD1J}"
COVER_SIZE="${COVER_SIZE:-548326}"
COVER_SHA256="${COVER_SHA256:-6822476c8b7925760ce36a89ecc7af5db5fa50ce13f7bd2fc24aff446a0de5f3}"
SEG_START="${SEG_START:-0}"
DUR="${DUR:-1918}"
FPS="${FPS:-24}"
WORK="${WORK:-$PWD/work-dj-jedag}"
OUT="${OUT:-$PWD/output}"
mkdir -p "$WORK" "$OUT"
START_TS="$(date +%s)"; STAGE="setup"
stage() { STAGE="$1"; echo "== [$STAGE] elapsed=$(( $(date +%s) - START_TS ))s =="; }
log() { echo "[dj-jedag] $*"; }

package_output() {
  rc=$?; trap - EXIT; set +e; mkdir -p "$OUT"
  {
    echo "exit_code=$rc"
    echo "stage_terakhir=$STAGE"
    echo "dj_tiktok_jedag_jedug blob_pink_bass logo_lingkaran_senja dur=${DUR}s seg_start=${SEG_START} sumber=2012.016s senyap_akhir_96.7s_dipotong 1280x720 loudnorm=-14LUFS/TP-1.5 tanpa_pitch"
    echo "elapsed_detik=$(( $(date +%s) - START_TS ))"
  } > "$OUT/STATUS.txt"
  rm -f "$OUT/dj-jedag-paket.mp4" "$OUT/dj-tiktok-terbaru-2026.mp4"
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
  if [ -s "$WORK/dj-final.mp4" ]; then
    cp "$WORK/dj-final.mp4" "$OUT/dj-tiktok-terbaru-2026.mp4"
  fi
  cat "$tmp_mp4" "$tmp_zip" > "$OUT/dj-jedag-paket.mp4"
  rm -f "$tmp_mp4" "$tmp_zip"
  ls -lh "$OUT" || true
}
trap package_output EXIT

bash -n "$0" || { echo "ERROR sintaks rusak" >&2; exit 1; }
for pair in "AUDIO_ID:$AUDIO_ID" "COVER_ID:$COVER_ID"; do
  val="${pair#*:}"
  case "$val" in ''|ISI_*|*PLACEHOLDER*) echo "ERROR ${pair%%:*} belum diisi: $val" >&2; exit 1;; esac
  [ "${#val}" -ge 20 ] || { echo "ERROR ${pair%%:*} terlalu pendek: $val" >&2; exit 1; }
done
case "$AUDIO_SIZE$COVER_SIZE" in *[!0-9]*|'') echo "ERROR AUDIO_SIZE/COVER_SIZE harus angka" >&2; exit 1;; esac
for h in "$AUDIO_SHA256" "$COVER_SHA256"; do
  [ "${#h}" = "64" ] || { echo "ERROR sha256 harus 64 hex: $h" >&2; exit 1; }
  case "$h" in *[!0-9a-f]*) echo "ERROR sha256 bukan hex kecil: $h" >&2; exit 1;; esac
done
for cmd in ffmpeg ffprobe curl python3; do
  command -v "$cmd" >/dev/null || { echo "ERROR $cmd tidak ada" >&2; exit 1; }
done
FILTERS="$(ffmpeg -hide_banner -filters 2>/dev/null)"
for f in fps setsar format overlay loudnorm aresample afade drawbox hue bandpass; do
  grep -qw "$f" <<<"$FILTERS" || { echo "ERROR filter $f tidak tersedia" >&2; exit 1; }
done
ENCODERS="$(ffmpeg -hide_banner -encoders 2>/dev/null)"
for e in libx264 aac; do
  grep -qw "$e" <<<"$ENCODERS" || { echo "ERROR encoder $e tidak tersedia" >&2; exit 1; }
done
FONT=""
for cand in /usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf \
            /usr/share/fonts/truetype/noto/NotoSans-Bold.ttf \
            /usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf; do
  [ -f "$cand" ] && { FONT="$cand"; break; }
done
[ -n "$FONT" ] || { echo "ERROR font bold tidak ditemukan di runner" >&2; exit 1; }
export FONT WORK DUR SEG_START FPS
ffmpeg -version | awk "NR==1"
log "Cek awal OK: DJ jedag jedug ${DUR}s 1280x720 ${FPS}fps, font $FONT"

download_drive() { # id size sha dest label
  local id="$1" size="$2" sha="$3" dest="$4" label="$5"
  if [ -s "$dest" ] && [ "$(stat -c%s "$dest")" = "$size" ] && \
     echo "$sha  $dest" | sha256sum -c - >/dev/null 2>&1; then
    log "$label sudah ada, sha256 cocok"; return 0
  fi
  log "Unduh $label dari Drive (Range)..."
  local chunk=4194304 start=0 end want ok try
  : > "$dest.tmp"
  while [ "$start" -lt "$size" ]; do
    end=$((start + chunk - 1)); [ "$end" -ge "$size" ] && end=$((size - 1))
    want=$((end - start + 1)); ok=0
    for try in 1 2 3 4 5; do
      if curl -sL --fail -r "$start-$end" -o "$WORK/dl.chunk" \
         "https://drive.usercontent.google.com/download?id=$id&export=download&confirm=t" \
         && [ "$(stat -c%s "$WORK/dl.chunk")" = "$want" ]; then ok=1; break; fi
      log "Potongan $label $start-$end gagal (percobaan $try), ulang..."; sleep $((try * 10))
    done
    [ "$ok" = "1" ] || { echo "ERROR unduh $label $start-$end (quota/izin Drive?)" >&2; exit 1; }
    cat "$WORK/dl.chunk" >> "$dest.tmp"; start=$((end + 1))
  done
  mv "$dest.tmp" "$dest"
  [ "$(stat -c%s "$dest")" = "$size" ] || { echo "ERROR ukuran $label tidak cocok" >&2; exit 1; }
  echo "$sha  $dest" | sha256sum -c - || { echo "ERROR sha256 $label tidak cocok" >&2; exit 1; }
  log "$label OK: $size byte sha256 cocok"
}

stage "unduh-audio"
AUDIO="$WORK/dj-tiktok-negoro-angin-2026.mp3"
if [ -n "${AUDIO_LOCAL:-}" ] && [ -s "$AUDIO_LOCAL" ]; then
  cp "$AUDIO_LOCAL" "$AUDIO"; log "Audio lokal dipakai: $AUDIO_LOCAL"
else
  download_drive "$AUDIO_ID" "$AUDIO_SIZE" "$AUDIO_SHA256" "$AUDIO" "audio DJ"
fi
ADUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$AUDIO")"
python3 -c "import sys; sys.exit(0 if float('$ADUR') > $SEG_START + $DUR else 1)" \
  || { echo "ERROR audio terlalu pendek: ${ADUR}s" >&2; exit 1; }
export AUDIO

stage "unduh-sampul"
COVER="$WORK/sampul-senja-nyata.jpg"
if [ -n "${COVER_LOCAL:-}" ] && [ -s "$COVER_LOCAL" ]; then
  cp "$COVER_LOCAL" "$COVER"; log "Sampul lokal dipakai: $COVER_LOCAL"
else
  download_drive "$COVER_ID" "$COVER_SIZE" "$COVER_SHA256" "$COVER" "sampul senja"
fi
CDIM="$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "$COVER")"
[ "$CDIM" = "1200,1200" ] || { echo "ERROR sampul bukan 1200x1200: $CDIM" >&2; exit 1; }
export COVER

stage "aset-visual"
python3 -c "import PIL, numpy" 2>/dev/null || pip install --quiet pillow numpy
python3 - <<'PYEOF'
import os, math, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance
W = os.environ["WORK"]; FONT = os.environ["FONT"]
def F(size): return ImageFont.truetype(FONT, size)
src = Image.open(os.environ["COVER"]).convert("RGB")
assert src.size == (1200, 1200), src.size

# Latar gelap dramatis: sampul senja blur kuat, gelap, tint magenta-ungu.
bg = src.crop((0, 100, 1200, 775)).resize((1280, 720), Image.LANCZOS)
bg = bg.filter(ImageFilter.GaussianBlur(30))
bg = ImageEnhance.Brightness(bg).enhance(0.34)
bg = ImageEnhance.Color(bg).enhance(1.25)
tint = Image.new("RGBA", (1280, 720), (0, 0, 0, 0)); tp = tint.load()
for y in range(720):
    for x in range(0, 1280, 4):
        t = x / 1280 * 0.5 + y / 720 * 0.5
        col = (int(120 + 90 * t), int(8 + 10 * t), int(90 + 70 * (1 - t)))
        for dx in range(4): tp[x + dx, y] = col + (74,)
bg = Image.alpha_composite(bg.convert("RGBA"), tint)
# bokeh magenta halus + vignette gelap tepi
bok = Image.new("RGBA", (1280, 720), (0, 0, 0, 0)); bd = ImageDraw.Draw(bok)
random.seed(20261219)
for _ in range(26):
    r = random.randint(18, 90); x, y = random.randint(0, 1280), random.randint(0, 720)
    bd.ellipse([x - r, y - r, x + r, y + r], fill=(255, 40, 170, random.randint(10, 30)))
bg = Image.alpha_composite(bg, bok.filter(ImageFilter.GaussianBlur(16)))
vig = Image.new("L", (1280, 720), 0); vd = ImageDraw.Draw(vig)
vd.ellipse([-260, -180, 1540, 900], fill=255)
vig = vig.filter(ImageFilter.GaussianBlur(120))
dark = Image.new("RGBA", (1280, 720), (5, 0, 12, 255))
bg = Image.composite(bg, dark, vig)
bg.convert("RGB").save(f"{W}/bg.png")

# Logo lingkaran: sampul senja crop fokus ibu, ring pink-emas, teks brand.
S = 560
cov = src.crop((60, 40, 1110, 1090)).resize((S, S), Image.LANCZOS).convert("RGBA")
cov = ImageEnhance.Color(cov).enhance(1.06)
mask = Image.new("L", (S, S), 0)
ImageDraw.Draw(mask).ellipse([6, 6, S - 7, S - 7], fill=255)
logo = Image.new("RGBA", (S, S), (0, 0, 0, 0))
logo.paste(cov, (0, 0), mask)
ld = ImageDraw.Draw(logo)
ld.ellipse([3, 3, S - 4, S - 4], outline=(255, 45, 170, 255), width=7)
ld.ellipse([13, 13, S - 14, S - 14], outline=(255, 210, 110, 230), width=3)
# pita brand bawah lingkaran
band = Image.new("RGBA", (S, S), (0, 0, 0, 0)); bdd = ImageDraw.Draw(band)
bdd.rounded_rectangle([70, S - 128, S - 70, S - 58], 34, fill=(24, 4, 34, 205),
                      outline=(255, 205, 110, 255), width=3)
band.putalpha(Image.composite(band.split()[3], Image.new("L", (S, S), 0), mask))
logo = Image.alpha_composite(logo, band)
ld = ImageDraw.Draw(logo)
ld.text((S // 2, S - 93), "SENJA DANGDUT LAWAS", font=F(28),
        fill=(255, 226, 160, 255), anchor="mm")
logo.save(f"{W}/logo.png")

# Teks atas/bawah statis (alpha).
txt = Image.new("RGBA", (1280, 720), (0, 0, 0, 0)); td = ImageDraw.Draw(txt)
td.text((640, 52), "DJ TIKTOK TERBARU 2026", font=F(52), fill=(255, 255, 255, 255),
        anchor="mm", stroke_width=3, stroke_fill=(90, 0, 60, 255))
td.text((640, 104), "DJ NONSTOP FULL BASS", font=F(30), fill=(255, 120, 205, 255),
        anchor="mm", stroke_width=2, stroke_fill=(60, 0, 40, 255))
td.text((640, 668), "Negoro Angin  •  Amnesia  •  Terbelah Jadi Dua", font=F(36),
        fill=(255, 255, 255, 255), anchor="mm", stroke_width=2,
        stroke_fill=(60, 0, 40, 255))
txt.save(f"{W}/text.png")
print("aset jedag OK: bg gelap magenta, logo lingkaran senja, teks")
PYEOF
for a in bg logo text; do
  [ -s "$WORK/$a.png" ] || { echo "ERROR aset $a.png gagal dibuat" >&2; exit 1; }
done

stage "render-jedag"
# Python menggambar layer blob+logo 720x720 per frame dari envelope bass
# dan mem-pipe rawvideo RGBA ke ffmpeg; ffmpeg menyusun bg + blob + teks
# + progress bar + audio loudnorm.
END_LABEL="$(printf '%d\\:%02d' $((DUR / 60)) $((DUR % 60)))"
FILTER="[1:v]fps=${FPS},setsar=1,hue=h='10*sin(t/53)':s=1.05[bg];"
FILTER+="[bg][0:v]overlay=x=280:y=0:shortest=1[b1];"
FILTER+="[b1][2:v]overlay=x=0:y=0:shortest=1,"
FILTER+="drawbox=x=190:y=712:w=900:h=6:color=white@0.30:t=fill,"
FILTER+="drawbox=x=190:y=712:w='900*min(t/${DUR},1)':h=6:color=0xFF2DAA:t=fill,"
FILTER+="format=yuv420p,setsar=1[vout];"
FILTER+="[3:a]loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000,"
FILTER+="afade=t=in:st=0:d=0.5,afade=t=out:st=$((DUR - 1)):d=0.5[aout]"
log "Render jedag jedug ${DUR}s ${FPS}fps CRF20 (blob bass per frame)..."
python3 - <<'PYEOF' | ffmpeg -y -v error -stats \
  -f rawvideo -pix_fmt rgba -s 720x720 -r "$FPS" -i - \
  -loop 1 -framerate "$FPS" -t "$DUR" -i "$WORK/bg.png" \
  -loop 1 -framerate "$FPS" -t "$DUR" -i "$WORK/text.png" \
  -ss "$SEG_START" -t "$DUR" -i "$AUDIO" \
  -filter_complex "$FILTER" -map "[vout]" -map "[aout]" \
  -c:v libx264 -preset veryfast -crf 20 -maxrate 2500k -bufsize 5000k \
  -r "$FPS" -g 48 -c:a aac -b:a 192k -ar 48000 -ac 2 \
  -t "$DUR" -movflags +faststart "$WORK/dj-final.mp4"
import os, sys, math, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
W = os.environ["WORK"]; DUR = int(os.environ["DUR"])
SEG = float(os.environ["SEG_START"]); FPS = int(os.environ["FPS"])
FRAMES = DUR * FPS

# Envelope bass: bandpass ~90Hz, mono 8kHz, RMS per frame.
cmd = ["ffmpeg", "-v", "error", "-ss", str(SEG), "-t", str(DUR),
       "-i", os.environ["AUDIO"],
       "-af", "bandpass=f=90:width_type=o:width=1.2,aresample=8000",
       "-ac", "1", "-f", "s16le", "-"]
raw = subprocess.run(cmd, capture_output=True, check=True).stdout
samples = np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0
spf = 8000 // FPS
n = min(FRAMES, len(samples) // spf)
rms = np.sqrt(np.mean(samples[:n * spf].reshape(n, spf) ** 2, axis=1))
env = np.zeros(FRAMES, dtype=np.float32); env[:n] = rms
ref = np.percentile(env[env > 0], 92) if np.any(env > 0) else 1.0
env = np.clip(env / max(ref, 1e-6), 0, 1)
# Attack cepat, release halus supaya jedag terasa menghentak lalu turun.
smooth = np.zeros_like(env); cur = 0.0
for i, v in enumerate(env):
    cur = v if v > cur else cur * 0.72 + v * 0.28
    smooth[i] = cur
env = smooth
print(f"envelope bass OK: {FRAMES} frame, ref92={ref:.4f}, "
      f"mean={env.mean():.3f} max={env.max():.3f}", file=sys.stderr)

# Sprite blob terkuantisasi: 40 level bass x 8 fase gelombang.
SIZE = 720; C = SIZE // 2
logo_src = Image.open(f"{W}/logo.png").convert("RGBA")
sprites = {}
for level in range(40):
    lv = level / 39.0
    for phase in range(8):
        ph = phase / 8.0 * 2 * math.pi
        img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
        pts = []
        for k in range(160):
            th = k / 160.0 * 2 * math.pi
            wob = (0.055 * math.sin(3 * th + ph) + 0.040 * math.sin(5 * th - ph * 1.7)
                   + 0.025 * math.sin(8 * th + ph * 2.3)) * (0.35 + lv)
            r = 228 + 46 * lv + 228 * wob
            pts.append((C + r * math.cos(th), C + r * math.sin(th)))
        glow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)
        gd.polygon(pts, fill=(255, 20, 160, 150))
        glow = glow.filter(ImageFilter.GaussianBlur(18))
        img = Image.alpha_composite(img, glow)
        d = ImageDraw.Draw(img)
        d.polygon(pts, fill=(10, 2, 16, 255))
        d.line(pts + [pts[0]], fill=(255, 45, 175, 255), width=7, joint="curve")
        d.line(pts + [pts[0]], fill=(255, 150, 220, 220), width=2, joint="curve")
        # Logo pulse/zoom halus mengikuti bass (kuantisasi 40 level).
        ls = int(416 * (1 + 0.055 * lv))
        logo = logo_src.resize((ls, ls), Image.LANCZOS)
        img.alpha_composite(logo, (C - ls // 2, C - ls // 2))
        sprites[(level, phase)] = img.tobytes()
print("sprite blob OK: 320 varian level x fase", file=sys.stderr)

out = sys.stdout.buffer
for i in range(FRAMES):
    level = int(min(39, max(0, round(float(env[i]) * 39))))
    phase = (i // 3) % 8
    out.write(sprites[(level, phase)])
out.flush()
print(f"frame jedag terkirim: {FRAMES}", file=sys.stderr)
PYEOF
[ -s "$WORK/dj-final.mp4" ] || { echo "ERROR hasil DJ jedag tidak ada" >&2; exit 1; }

stage "qc"
OW="$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$WORK/dj-final.mp4")"
OH="$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$WORK/dj-final.mp4")"
ODUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$WORK/dj-final.mp4")"
OSIZE="$(stat -c%s "$WORK/dj-final.mp4")"
OA="$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$WORK/dj-final.mp4" | awk "NR==1" || true)"
[ "$OW" = "1280" ] && [ "$OH" = "720" ] || { echo "ERROR hasil bukan 1280x720: ${OW}x${OH}" >&2; exit 1; }
[ -n "$OA" ] || { echo "ERROR hasil tidak ada audio" >&2; exit 1; }
python3 -c "
import sys; d=float('$ODUR'); s=int('$OSIZE'); want=float('$DUR')
print(f'[dj-jedag] QC durasi {d:.2f}s ukuran {s} byte')
sys.exit(0 if abs(d-want)<3 and s<1200000000 else 1)" \
  || { echo "ERROR durasi/ukuran DJ di luar target ${DUR}s/<1.2GB" >&2; exit 1; }
for t in 10 900 1800; do
  [ "$t" -lt "$DUR" ] && ffmpeg -y -v error -ss "$t" -i "$WORK/dj-final.mp4" \
    -frames:v 1 "$OUT/frame-jedag-${t}s.jpg"
done
ffmpeg -i "$WORK/dj-final.mp4" -af volumedetect -f null - 2>&1 | \
  grep -E 'mean_volume|max_volume' > "$OUT/qc-dj-jedag.txt" || true
echo "durasi=${ODUR}s ukuran=${OSIZE} 1280x720" >> "$OUT/qc-dj-jedag.txt"
cat "$OUT/qc-dj-jedag.txt"
log "SELESAI DJ JEDAG: output/dj-tiktok-terbaru-2026.mp4 (${ODUR}s, ${OSIZE} byte)"
