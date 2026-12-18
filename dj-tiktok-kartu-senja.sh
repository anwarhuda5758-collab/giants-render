#!/usr/bin/env bash
# DJ TikTok Terbaru 2026 (Negoro Angin, Amnesia, Terbelah Jadi Dua) kartu senja bergerak.
# Sumber 2012,016s; senyap akhir 96,7s dipotong -> DUR 1918s (31:58). Loudnorm -14/TP-1,5, tanpa pitch.
# =============================================================================
# kartu-pemutar-contoh.sh — CONTOH 30 detik gaya footage BARU pengganti sawah:
# kartu pemutar musik (ATM referensi Anwar, dimodifikasi branding kita).
# Latar blur gelap dari foto senja nyata + sapuan gradien hue bergeser
# pelan, kartu kaca gelap, sampul VISUAL SENJA NYATA (ibu berkebaya batik
# di teras rumah kayu, radio tua, piringan hitam, kopi, langit senja)
# zoom sangat pelan Ken Burns, SEMUA BERGERAK: asap kopi mengepul dari
# cangkir, nada emas melayang dari radio, cahaya dial radio berdenyut +
# jarum bergerak, langit bergeser, piringan vinyl berputar
# mengintip di belakang kanan sampul, badge FULL ALBUM, judul lagu besar,
# waveform showcqt kuning-emas transparan hidup dari audio (standar kita,
# tanpa pita hitam), progress bar berjalan + label waktu, teks bawah judul
# lagu (BUKAN lirik karangan). Branding Senja Dangdut Lawas; TIDAK meniru
# branding/teks "SulapMusik / Sekarang jadi ROCK!" milik referensi.
# Audio contoh: Negoro Angin detik 58-88 dari file kita di Drive,
# loudnorm -14 LUFS / TP -1,5, fade in/out 0,5s. 1280x720 24fps.
# Contoh untuk dicek Anwar sebelum render penuh. JANGAN upload.
# Anti-loop versi penuh: warna latar bergeser antar lagu, judul/nomor/
# penyanyi ganti per lagu, vinyl terus berputar, sampul zoom pelan,
# waveform mengikuti audio — tidak ada footage yang diulang.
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
WORK="${WORK:-$PWD/work-dj-tiktok}"
OUT="${OUT:-$PWD/output}"
mkdir -p "$WORK" "$OUT"
START_TS="$(date +%s)"; STAGE="setup"
stage() { STAGE="$1"; echo "== [$STAGE] elapsed=$(( $(date +%s) - START_TS ))s =="; }
log() { echo "[kartu-pemutar] $*"; }

package_output() {
  rc=$?; trap - EXIT; set +e; mkdir -p "$OUT"
  {
    echo "exit_code=$rc"
    echo "stage_terakhir=$STAGE"
    echo "dj_tiktok_kartu_senja visual_senja_nyata_semua_bergerak dur=${DUR}s seg_start=${SEG_START} sumber=2012.016s senyap_akhir_96.7s_dipotong 1280x720 showcqt_emas loudnorm=-14LUFS/TP-1.5 tanpa_pitch"
    echo "elapsed_detik=$(( $(date +%s) - START_TS ))"
  } > "$OUT/STATUS.txt"
  rm -f "$OUT/dj-tiktok-kartu-senja-paket.mp4" "$OUT/dj-tiktok-terbaru-2026.mp4"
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
  # Video contoh ikut di ekor zip? Tidak: contoh playable ditaruh terpisah
  # sebagai output/contoh-kartu-pemutar.mp4 oleh tahap render; paket ini
  # hanya STATUS/QC/frame. Bila render gagal, mp4 paket tetap terbentuk.
  if [ -s "$WORK/dj-final.mp4" ]; then
    cp "$WORK/dj-final.mp4" "$OUT/dj-tiktok-terbaru-2026.mp4"
  fi
  cat "$tmp_mp4" "$tmp_zip" > "$OUT/dj-tiktok-kartu-senja-paket.mp4"
  rm -f "$tmp_mp4" "$tmp_zip"
  ls -lh "$OUT" || true
}
trap package_output EXIT

bash -n "$0" || { echo "ERROR sintaks rusak" >&2; exit 1; }
# Guard input Drive: ID/ukuran/sha harus bentuk aslinya, bukan placeholder.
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
for f in scale crop fps setsar format overlay colorkey colorchannelmixer asplit \
         volume highpass bass treble showcqt loudnorm aresample afade drawtext \
         drawbox rotate hue zoompan loop trim setpts; do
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
export FONT WORK DUR
ffmpeg -version | awk "NR==1"
log "Cek awal OK: DJ TikTok kartu senja ${DUR}s 1280x720, font $FONT"

stage "unduh-audio"
AUDIO="$WORK/dj-tiktok-negoro-angin-2026.mp3"
if [ -n "${AUDIO_LOCAL:-}" ] && [ -s "$AUDIO_LOCAL" ]; then
  cp "$AUDIO_LOCAL" "$AUDIO"; log "Audio lokal dipakai: $AUDIO_LOCAL"
elif [ -s "$AUDIO" ] && [ "$(stat -c%s "$AUDIO")" = "$AUDIO_SIZE" ] && \
     echo "$AUDIO_SHA256  $AUDIO" | sha256sum -c - >/dev/null 2>&1; then
  log "Audio sudah ada, sha256 cocok"
else
  log "Unduh audio DJ TikTok dari Drive (Range)..."
  chunk=4194304; start=0; : > "$AUDIO.tmp"
  while [ "$start" -lt "$AUDIO_SIZE" ]; do
    end=$((start + chunk - 1)); [ "$end" -ge "$AUDIO_SIZE" ] && end=$((AUDIO_SIZE - 1))
    want=$((end - start + 1)); ok=0
    for try in 1 2 3 4 5; do
      if curl -sL --fail -r "$start-$end" -o "$WORK/dl.chunk" \
         "https://drive.usercontent.google.com/download?id=$AUDIO_ID&export=download&confirm=t" \
         && [ "$(stat -c%s "$WORK/dl.chunk")" = "$want" ]; then ok=1; break; fi
      log "Potongan $start-$end gagal (percobaan $try), ulang..."; sleep $((try * 10))
    done
    [ "$ok" = "1" ] || { echo "ERROR unduh audio $start-$end (quota/izin Drive?)" >&2; exit 1; }
    cat "$WORK/dl.chunk" >> "$AUDIO.tmp"; start=$((end + 1))
  done
  mv "$AUDIO.tmp" "$AUDIO"
  [ "$(stat -c%s "$AUDIO")" = "$AUDIO_SIZE" ] || { echo "ERROR ukuran audio tidak cocok" >&2; exit 1; }
  echo "$AUDIO_SHA256  $AUDIO" | sha256sum -c - || { echo "ERROR sha256 audio tidak cocok" >&2; exit 1; }
  log "Audio OK: $AUDIO_SIZE byte sha256 cocok"
fi
ADUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$AUDIO")"
python3 -c "import sys; sys.exit(0 if float('$ADUR') > $SEG_START + $DUR else 1)" \
  || { echo "ERROR audio terlalu pendek: ${ADUR}s" >&2; exit 1; }

stage "unduh-sampul-nyata"
COVER="$WORK/sampul-senja-nyata.jpg"
if [ -n "${COVER_LOCAL:-}" ] && [ -s "$COVER_LOCAL" ]; then
  cp "$COVER_LOCAL" "$COVER"; log "Sampul lokal dipakai: $COVER_LOCAL"
elif [ -s "$COVER" ] && [ "$(stat -c%s "$COVER")" = "$COVER_SIZE" ] && \
     echo "$COVER_SHA256  $COVER" | sha256sum -c - >/dev/null 2>&1; then
  log "Sampul nyata sudah ada, sha256 cocok"
else
  log "Unduh sampul senja nyata dari Drive (Range)..."
  chunk=4194304; start=0; : > "$COVER.tmp"
  while [ "$start" -lt "$COVER_SIZE" ]; do
    end=$((start + chunk - 1)); [ "$end" -ge "$COVER_SIZE" ] && end=$((COVER_SIZE - 1))
    want=$((end - start + 1)); ok=0
    for try in 1 2 3 4 5; do
      if curl -sL --fail -r "$start-$end" -o "$WORK/dl-cover.chunk" \
         "https://drive.usercontent.google.com/download?id=$COVER_ID&export=download&confirm=t" \
         && [ "$(stat -c%s "$WORK/dl-cover.chunk")" = "$want" ]; then ok=1; break; fi
      log "Potongan sampul $start-$end gagal (percobaan $try), ulang..."; sleep $((try * 10))
    done
    [ "$ok" = "1" ] || { echo "ERROR unduh sampul $start-$end (quota/izin Drive?)" >&2; exit 1; }
    cat "$WORK/dl-cover.chunk" >> "$COVER.tmp"; start=$((end + 1))
  done
  mv "$COVER.tmp" "$COVER"
  [ "$(stat -c%s "$COVER")" = "$COVER_SIZE" ] || { echo "ERROR ukuran sampul tidak cocok" >&2; exit 1; }
  echo "$COVER_SHA256  $COVER" | sha256sum -c - || { echo "ERROR sha256 sampul tidak cocok" >&2; exit 1; }
  log "Sampul nyata OK: $COVER_SIZE byte sha256 cocok"
fi
CDIM="$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "$COVER")"
[ "$CDIM" = "1200,1200" ] || { echo "ERROR sampul bukan 1200x1200: $CDIM" >&2; exit 1; }

stage "aset-visual"
python3 -c "import PIL" 2>/dev/null || pip install --quiet pillow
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
cd.text((880, 61), "DJ TIKTOK 2026", font=F(40), fill=(255, 255, 255, 255), anchor="mm")
# badge + judul kanan
cd.rounded_rectangle([700, 150, 952, 196], 23, fill=(212, 160, 32, 255))
cd.text((826, 173), "DJ NONSTOP", font=F(27), fill=(50, 28, 0, 255), anchor="mm")
title = "DJ TIKTOK"; ts = 63
while ts > 30 and cd.textlength(title, font=F(ts)) > 495: ts -= 2
cd.text((700, 242), title, font=F(ts), fill=(255, 255, 255, 255), anchor="lm")
cd.text((700, 306), "Terbaru 2026 Nonstop", font=F(32), fill=(255, 225, 170, 255), anchor="lm")
cd.text((700, 352), "Negoro Angin - Amnesia", font=F(28), fill=(240, 210, 255, 255), anchor="lm")
cd.text((640, 662), "Negoro Angin - Amnesia - Terbelah Jadi Dua",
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
  [ -s "$WORK/$a.png" ] || { echo "ERROR aset $a.png gagal dibuat" >&2; exit 1; }
done

stage "render-penuh"
FRAMES=$(( DUR * 24 ))
FILTER="[0:v]fps=24,setsar=1,hue=h='18*sin(t/47)+10*sin(t/311)':s=1.05[bg];"
FILTER+="[1:v]scale=380:380,format=rgba,rotate=angle='t*0.9':ow=380:oh=380:c=none[vin];"
FILTER+="[bg][vin]overlay=x=300:y=175:shortest=1[b1];"
FILTER+="[2:v]scale=880:880,zoompan=z='1+0.05*on/${FRAMES}':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=1:s=400x400:fps=24,format=rgba[cov];"
FILTER+="[b1][cov]overlay=x=90:y=165:shortest=1[b2];"
FILTER+="[3:v]format=rgba[card];[b2][card]overlay=x=0:y=0:shortest=1[b3];"
FILTER+="[4:v]fps=24,format=rgba[anim];[b3][anim]overlay=x=0:y=0:shortest=1[b4];"
FILTER+="[5:a]asplit=2[aout0][avis];"
FILTER+="[avis]highpass=f=80,bass=g=-10,treble=g=2,volume=-10dB,showcqt=s=480x110:fps=24:bar_h=110:axis_h=0:sono_h=0:axis=0:bar_v=22:bar_g=1.5:tc=0.3:count=6:basefreq=50:endfreq=12000:cscheme=1|0.85|0.2|1|0.85|0.2,scale=500:110:flags=neighbor,format=rgba,colorkey=0x000000:0.15:0.1,colorchannelmixer=aa=0.95[viz];"
FILTER+="[b4][viz]overlay=x=700:y=398:shortest=1,"
FILTER+="drawbox=x=700:y=528:w=500:h=8:color=white@0.35:t=fill,"
FILTER+="drawbox=x=700:y=528:w='500*min(t/${DUR},1)':h=8:color=0xFFC93C:t=fill,"
FILTER+="drawbox=x='694+500*min(t/${DUR},1)':y=521:w=12:h=22:color=white:t=fill,"
FILTER+="drawtext=fontfile=${FONT}:text='0\\:00':fontsize=24:fontcolor=white:x=700:y=545,"
FILTER+="drawtext=fontfile=${FONT}:text='0\\:${DUR}':fontsize=24:fontcolor=white:x=1152:y=545,"
FILTER+="format=yuv420p,setsar=1[vout];"
FILTER+="[aout0]loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000,afade=t=in:st=0:d=0.5,afade=t=out:st=$((DUR - 1)):d=0.5[aout]"
log "Render penuh DJ TikTok ${DUR}s frames ${FRAMES} CRF20..."
ffmpeg -y -v error -stats \
  -loop 1 -framerate 24 -t "$DUR" -i "$WORK/bg.png" \
  -loop 1 -framerate 24 -t "$DUR" -i "$WORK/vinyl.png" \
  -loop 1 -framerate 24 -t "$DUR" -i "$WORK/cover.png" \
  -loop 1 -framerate 24 -t "$DUR" -i "$WORK/card.png" \
  -framerate 24 -stream_loop -1 -t "$DUR" -i "$WORK/anim/frame%04d.png" \
  -ss "$SEG_START" -t "$DUR" -i "$AUDIO" \
  -filter_complex "$FILTER" -map "[vout]" -map "[aout]" \
  -c:v libx264 -preset veryfast -crf 20 -maxrate 2500k -bufsize 5000k \
  -r 24 -g 48 -c:a aac -b:a 192k -ar 48000 -ac 2 \
  -t "$DUR" -frames:v "$FRAMES" -movflags +faststart "$WORK/dj-final.mp4"
[ -s "$WORK/dj-final.mp4" ] || { echo "ERROR hasil DJ tidak ada" >&2; exit 1; }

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
print(f'[kartu-pemutar] QC durasi {d:.2f}s ukuran {s} byte')
sys.exit(0 if abs(d-want)<3 and s<1200000000 else 1)" \
  || { echo "ERROR durasi/ukuran DJ di luar target ${DUR}s/<1.2GB" >&2; exit 1; }
for t in 10 900 1800; do
  [ "$t" -lt "$DUR" ] && ffmpeg -y -v error -ss "$t" -i "$WORK/dj-final.mp4" \
    -frames:v 1 "$OUT/frame-dj-${t}s.jpg"
done
ffmpeg -i "$WORK/dj-final.mp4" -af volumedetect -f null - 2>&1 | \
  grep -E 'mean_volume|max_volume' > "$OUT/qc-dj-tiktok.txt" || true
echo "durasi=${ODUR}s ukuran=${OSIZE} 1280x720" >> "$OUT/qc-dj-tiktok.txt"
cat "$OUT/qc-dj-tiktok.txt"
log "SELESAI DJ: output/dj-tiktok-terbaru-2026.mp4 (${ODUR}s, ${OSIZE} byte)"
