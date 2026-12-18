#!/usr/bin/env bash
# =============================================================================
# kartu-pemutar-contoh.sh — CONTOH 30 detik gaya footage BARU pengganti sawah:
# kartu pemutar musik (ATM referensi Anwar, dimodifikasi branding kita).
# Latar gradien oranye-merah-ungu bergeser pelan (hue), kartu kaca gelap,
# sampul senja prosedural zoom sangat pelan, piringan vinyl berputar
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

AUDIO_ID="${AUDIO_ID:-1GOQfcjZ2LXBCvGd614hpMBYjNxsXNp0p}"
AUDIO_SIZE="${AUDIO_SIZE:-6186882}"
AUDIO_SHA256="${AUDIO_SHA256:-ebb0949cfb4bb103e20230ddfbf60af5e9f73af972a067517e4fd4f97ee59f48}"
SEG_START="${SEG_START:-58}"
DUR="${DUR:-30}"
WORK="${WORK:-$PWD/work-kartu-pemutar}"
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
    echo "contoh_kartu_pemutar dur=${DUR}s seg_start=${SEG_START} 1280x720 showcqt_emas loudnorm=-14LUFS/TP-1.5"
    echo "elapsed_detik=$(( $(date +%s) - START_TS ))"
  } > "$OUT/STATUS.txt"
  rm -f "$OUT/kartu-pemutar-contoh.mp4" "$OUT/contoh-kartu-pemutar.mp4"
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
  if [ -s "$WORK/contoh-final.mp4" ]; then
    cp "$WORK/contoh-final.mp4" "$OUT/contoh-kartu-pemutar.mp4"
  fi
  cat "$tmp_mp4" "$tmp_zip" > "$OUT/kartu-pemutar-contoh.mp4"
  rm -f "$tmp_mp4" "$tmp_zip"
  ls -lh "$OUT" || true
}
trap package_output EXIT

bash -n "$0" || { echo "ERROR sintaks rusak" >&2; exit 1; }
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
log "Cek awal OK: contoh kartu pemutar ${DUR}s 1280x720, font $FONT"

stage "unduh-audio"
AUDIO="$WORK/negoro-angin-asli.mp3"
if [ -n "${AUDIO_LOCAL:-}" ] && [ -s "$AUDIO_LOCAL" ]; then
  cp "$AUDIO_LOCAL" "$AUDIO"; log "Audio lokal dipakai: $AUDIO_LOCAL"
elif [ -s "$AUDIO" ] && [ "$(stat -c%s "$AUDIO")" = "$AUDIO_SIZE" ] && \
     echo "$AUDIO_SHA256  $AUDIO" | sha256sum -c - >/dev/null 2>&1; then
  log "Audio sudah ada, sha256 cocok"
else
  log "Unduh audio Negoro Angin dari Drive (Range)..."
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

stage "aset-visual"
python3 -c "import PIL" 2>/dev/null || pip install --quiet pillow
python3 - <<'PYEOF'
import os, math, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
W = os.environ["WORK"]; FONT = os.environ["FONT"]
def F(size): return ImageFont.truetype(FONT, size)
def lerp(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

# --- Latar gradien diagonal oranye -> merah -> ungu + bokeh lembut ---
bg = Image.new("RGB", (1280, 720))
px = bg.load()
c1, c2, c3 = (245, 124, 0), (198, 40, 40), (74, 20, 140)
for y in range(720):
    for x in range(0, 1280, 4):
        t = (x / 1280 * 0.55 + y / 720 * 0.45)
        col = lerp(c1, c2, t * 2) if t < 0.5 else lerp(c2, c3, (t - 0.5) * 2)
        for dx in range(4): px[x + dx, y] = col
bok = Image.new("RGBA", (1280, 720), (0, 0, 0, 0))
bd = ImageDraw.Draw(bok); random.seed(20261218)
for _ in range(26):
    r = random.randint(24, 110); x, y = random.randint(0, 1280), random.randint(0, 720)
    bd.ellipse([x - r, y - r, x + r, y + r], fill=(255, 190, 90, random.randint(10, 30)))
bg = Image.alpha_composite(bg.convert("RGBA"), bok.filter(ImageFilter.GaussianBlur(18)))
bg.convert("RGB").save(f"{W}/bg.png")

# --- Sampul senja prosedural 440x440 (matahari, bukit, burung) ---
S = 440; cov = Image.new("RGB", (S, S)); cp = cov.load()
top, mid, bot = (255, 170, 60), (230, 80, 60), (90, 30, 110)
for y in range(S):
    t = y / S
    col = lerp(top, mid, t * 2) if t < 0.5 else lerp(mid, bot, (t - 0.5) * 2)
    for x in range(S): cp[x, y] = col
d = ImageDraw.Draw(cov, "RGBA")
d.ellipse([150, 120, 290, 260], fill=(255, 225, 150, 255))          # matahari
d.ellipse([132, 102, 308, 278], outline=(255, 240, 190, 120), width=6)
for pts, col in [([(0, 320), (140, 250), (300, 330), (440, 270), (440, 440), (0, 440)], (70, 35, 80, 255)),
                 ([(0, 370), (170, 305), (330, 380), (440, 330), (440, 440), (0, 440)], (35, 18, 55, 255))]:
    d.polygon(pts, fill=col)
for bx, by, s in [(90, 90, 16), (140, 65, 12), (330, 80, 14), (370, 115, 10)]:
    d.arc([bx - s, by - s // 2, bx, by + s // 2], 300, 60, fill=(40, 20, 50, 255), width=3)
    d.arc([bx, by - s // 2, bx + s, by + s // 2], 120, 240, fill=(40, 20, 50, 255), width=3)
d.text((S // 2, 392), "SENJA", font=F(34), fill=(255, 215, 130, 255), anchor="mm")
mask = Image.new("L", (S, S), 0)
ImageDraw.Draw(mask).rounded_rectangle([0, 0, S - 1, S - 1], 36, fill=255)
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
cd.text((880, 61), "FULL ALBUM 12 LAGU", font=F(40), fill=(255, 255, 255, 255), anchor="mm")
# badge + judul kanan
cd.rounded_rectangle([700, 150, 952, 196], 23, fill=(212, 160, 32, 255))
cd.text((826, 173), "FULL ALBUM", font=F(27), fill=(50, 28, 0, 255), anchor="mm")
title = "NEGORO ANGIN"; ts = 63
while ts > 30 and cd.textlength(title, font=F(ts)) > 495: ts -= 2
cd.text((700, 242), title, font=F(ts), fill=(255, 255, 255, 255), anchor="lm")
cd.text((700, 306), "Lagu Jawa Terbaru 2026", font=F(32), fill=(255, 225, 170, 255), anchor="lm")
cd.text((700, 352), "Lagu 01 dari 12", font=F(28), fill=(240, 210, 255, 255), anchor="lm")
cd.text((640, 662), "Negoro Angin - Full Album 12 Lagu",
        font=F(36), fill=(255, 255, 255, 255), anchor="mm")
card.save(f"{W}/card.png")
print("aset visual OK: bg, cover, vinyl, card")
PYEOF
for a in bg cover vinyl card; do
  [ -s "$WORK/$a.png" ] || { echo "ERROR aset $a.png gagal dibuat" >&2; exit 1; }
done

stage "render-contoh"
FRAMES=$(( DUR * 24 ))
FILTER="[0:v]fps=24,setsar=1,hue=h='7*sin(t/8)':s=1[bg];"
FILTER+="[1:v]scale=380:380,format=rgba,rotate=angle='t*0.9':ow=380:oh=380:c=none[vin];"
FILTER+="[bg][vin]overlay=x=300:y=175:shortest=1[b1];"
FILTER+="[2:v]scale=880:880,zoompan=z='1+0.05*on/${FRAMES}':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=1:s=400x400:fps=24,format=rgba[cov];"
FILTER+="[b1][cov]overlay=x=90:y=165:shortest=1[b2];"
FILTER+="[3:v]format=rgba[card];[b2][card]overlay=x=0:y=0:shortest=1[b3];"
FILTER+="[4:a]asplit=2[aout0][avis];"
FILTER+="[avis]highpass=f=80,bass=g=-6,treble=g=6,volume=4dB,showcqt=s=480x110:fps=24:bar_h=110:axis_h=0:sono_h=0:axis=0:bar_v=22:bar_g=1.5:tc=0.3:count=6:basefreq=50:endfreq=12000:cscheme=1|0.85|0.2|1|0.85|0.2,scale=500:110:flags=neighbor,format=rgba,colorkey=0x000000:0.15:0.1,colorchannelmixer=aa=0.95[viz];"
FILTER+="[b3][viz]overlay=x=700:y=398:shortest=1,"
FILTER+="drawbox=x=700:y=528:w=500:h=8:color=white@0.35:t=fill,"
FILTER+="drawbox=x=700:y=528:w='500*min(t/${DUR},1)':h=8:color=0xFFC93C:t=fill,"
FILTER+="drawbox=x='694+500*min(t/${DUR},1)':y=521:w=12:h=22:color=white:t=fill,"
FILTER+="drawtext=fontfile=${FONT}:text='0\\:00':fontsize=24:fontcolor=white:x=700:y=545,"
FILTER+="drawtext=fontfile=${FONT}:text='0\\:${DUR}':fontsize=24:fontcolor=white:x=1152:y=545,"
FILTER+="format=yuv420p,setsar=1[vout];"
FILTER+="[aout0]loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000,afade=t=in:st=0:d=0.5,afade=t=out:st=$((DUR - 1)):d=0.5[aout]"
log "Render contoh kartu pemutar ${DUR}s frames ${FRAMES} CRF19..."
ffmpeg -y -v error -stats \
  -loop 1 -framerate 24 -t "$DUR" -i "$WORK/bg.png" \
  -loop 1 -framerate 24 -t "$DUR" -i "$WORK/vinyl.png" \
  -loop 1 -framerate 24 -t "$DUR" -i "$WORK/cover.png" \
  -loop 1 -framerate 24 -t "$DUR" -i "$WORK/card.png" \
  -ss "$SEG_START" -t "$DUR" -i "$AUDIO" \
  -filter_complex "$FILTER" -map "[vout]" -map "[aout]" \
  -c:v libx264 -preset veryfast -crf 19 -maxrate 1600k -bufsize 3200k \
  -r 24 -g 48 -c:a aac -b:a 192k -ar 48000 -ac 2 \
  -t "$DUR" -frames:v "$FRAMES" -movflags +faststart "$WORK/contoh-final.mp4"
[ -s "$WORK/contoh-final.mp4" ] || { echo "ERROR hasil contoh tidak ada" >&2; exit 1; }

stage "qc"
OW="$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$WORK/contoh-final.mp4")"
OH="$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$WORK/contoh-final.mp4")"
ODUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$WORK/contoh-final.mp4")"
OSIZE="$(stat -c%s "$WORK/contoh-final.mp4")"
OA="$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$WORK/contoh-final.mp4" | awk "NR==1" || true)"
[ "$OW" = "1280" ] && [ "$OH" = "720" ] || { echo "ERROR hasil bukan 1280x720: ${OW}x${OH}" >&2; exit 1; }
[ -n "$OA" ] || { echo "ERROR hasil tidak ada audio" >&2; exit 1; }
python3 -c "
import sys; d=float('$ODUR'); s=int('$OSIZE'); want=float('$DUR')
print(f'[kartu-pemutar] QC durasi {d:.2f}s ukuran {s} byte')
sys.exit(0 if abs(d-want)<2 and s<16000000 else 1)" \
  || { echo "ERROR durasi/ukuran contoh di luar target ${DUR}s/<16MB" >&2; exit 1; }
for t in 3 15 27; do
  [ "$t" -lt "$DUR" ] && ffmpeg -y -v error -ss "$t" -i "$WORK/contoh-final.mp4" \
    -frames:v 1 "$OUT/frame-kartu-${t}s.jpg"
done
ffmpeg -i "$WORK/contoh-final.mp4" -af volumedetect -f null - 2>&1 | \
  grep -E 'mean_volume|max_volume' > "$OUT/qc-kartu-pemutar.txt" || true
echo "durasi=${ODUR}s ukuran=${OSIZE} 1280x720" >> "$OUT/qc-kartu-pemutar.txt"
cat "$OUT/qc-kartu-pemutar.txt"
log "SELESAI CONTOH: output/contoh-kartu-pemutar.mp4 (${ODUR}s, ${OSIZE} byte)"
