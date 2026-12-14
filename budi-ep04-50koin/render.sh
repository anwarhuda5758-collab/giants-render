#!/usr/bin/env bash
# Budi Ep04 "50 Koin Budi Mau Hilang!" — render vertikal 1080x1920 (GitHub Actions).
# Konsep: ../../KONSEP-EP04-VIRAL-FINAL.md  Soal 50 + 50 x 0 = ? (jawaban TIDAK dibuka)
# VO final WAJIB suara asli Anwar. Tanpa audio/vo-user.wav -> PREVIEW TANPA VO
# (label dibakar di layar, musik/SFX sintesis orisinal saja, TANPA TTS).
set -euo pipefail
cd "$(dirname "$0")"

W="${WIDTH:-1080}"; H="${HEIGHT:-1920}"; FPS=30
TOTAL=21.000
STRICT="${REQUIRE_KEYFRAMES:-0}"          # 1 = gagal bila keyframe belum lengkap
VO="audio/vo-user.wav"
[ -f audio/vo-user.mp3 ] && VO="audio/vo-user.mp3"
FONT="${FONT:-/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf}"
[ -f "$FONT" ] || FONT="$(fc-list 2>/dev/null | grep -i 'DejaVuSans-Bold' | head -1 | cut -d: -f1)"
[ -n "${FONT:-}" ] && [ -f "$FONT" ] || { echo "FONT TIDAK DITEMUKAN (install fonts-dejavu-core)"; exit 1; }
command -v ffmpeg >/dev/null && command -v ffprobe >/dev/null || { echo "ffmpeg/ffprobe tidak ada"; exit 1; }

# skala font mengikuti lebar (default 1080 -> faktor 1)
fs(){ awk "BEGIN{printf \"%d\", $1*$W/1080}"; }

# --- cari keyframe: $KEYFRAMES_DIR, ./keyframes (paket/repo), ../keyframes (lokal) ---
KFDIR=""
for d in "${KEYFRAMES_DIR:-}" "keyframes" "../keyframes"; do
  [ -n "$d" ] && [ -d "$d" ] && [ -n "$(find "$d" -maxdepth 1 \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) -print -quit)" ] && { KFDIR="$d"; break; }
done
[ -n "$KFDIR" ] || KFDIR="keyframes"
echo "KEYFRAMES_DIR=$KFDIR"

# nama placeholder yang jelas bila gambar final belum masuk
NAMES=(s1-hook-koin-hilang s2-soal-koin-beterbangan s3-tim0-habis s4-tim50-masih-ada
       s5-minta-tolong s6-countdown s7-tulis-timmu s8-jangan-kabur-loop)
STARTS=(0.000 3.311 5.446 7.664 10.142 14.960 17.364 18.853)
ENDS=(3.311 5.446 7.664 10.142 14.960 17.364 18.853 21.000)
MODES=(zoomin pulse panleft zoomout push shake pandown zoominstrong)

find_kf(){ # nomor scene -> path atau kosong; terima sN-*, beat0N-*, beatN-*
  # TOLAK file gagal QC/draft; utamakan FINAL/LULUS bila ada.
  local i="$1" p f best=""
  for p in "s${i}-" "beat0${i}-" "beat${i}-"; do
    for f in "$KFDIR/$p"*.png "$KFDIR/$p"*.jpg "$KFDIR/$p"*.jpeg "$KFDIR/$p"*.webp; do
      [ -f "$f" ] || continue
      case "$(basename "$f" | tr '[:lower:]' '[:upper:]')" in
        *QC-GAGAL*|*GAGAL*|*REJECT*|*DRAFT*|*BUANG*) continue;;
      esac
      case "$(basename "$f" | tr '[:lower:]' '[:upper:]')" in
        *FINAL*|*LULUS*) echo "$f"; return 0;;
      esac
      [ -z "$best" ] && best="$f"
    done
  done
  [ -n "$best" ] && echo "$best"
  return 0
}

mkdir -p work output
declare -a IMGS=(); MISSING=(); NOTSTRICT=()
# Preview: scene 5-8 belum ada keyframe sendiri -> pakai ulang keyframe v2
# terbaik yang anatominya layak (bukan placeholder). Final ketat
# (REQUIRE_KEYFRAMES=1) tetap menuntut keyframe FINAL/LULUS sendiri per scene.
REUSE=(0 0 0 0 1 3 4 1)
for i in 1 2 3 4 5 6 7 8; do
  f="$(find_kf "$i")"
  if [ -z "$f" ] && [ "${REUSE[$((i-1))]}" != "0" ]; then
    f="$(find_kf "${REUSE[$((i-1))]}")"
    [ -n "$f" ] && echo "scene$i: PAKAI ULANG beat0${REUSE[$((i-1))]} untuk preview: $f"
  fi
  if [ -n "$f" ]; then
    IMGS+=("$f"); echo "scene$i: $f"
    case "$(basename "$f" | tr '[:lower:]' '[:upper:]')" in
      *PREVIEW*|*BELUM*) NOTSTRICT+=("scene$i keyframe preview belum lolos QC ketat: $(basename "$f")") ;;
      *FINAL*|*LULUS*) [ "${REUSE[$((i-1))]}" = "0" ] || NOTSTRICT+=("scene$i pakai ulang") ;;
      *) NOTSTRICT+=("scene$i belum FINAL/LULUS: $(basename "$f")") ;;
    esac
  else IMGS+=(""); MISSING+=("${NAMES[$((i-1))]}.png"); NOTSTRICT+=("scene$i belum ada")
       echo "scene$i: BELUM ADA -> placeholder ${NAMES[$((i-1))]}.png"; fi
done

if [ "${1:-}" = "--check" ]; then
  echo "PREFLIGHT: ${#MISSING[@]} keyframe belum ada: ${MISSING[*]:-tidak ada}"
  [ -f "$VO" ] && echo "VO: $VO ada" || echo "VO: belum ada -> PREVIEW TANPA VO"
  [ "$STRICT" = "1" ] && [ "${#NOTSTRICT[@]}" -gt 0 ] && { echo "STRICT: MENUNGGU KEYFRAME FINAL/LULUS: ${NOTSTRICT[*]}"; exit 2; }
  echo "PREFLIGHT OK"; exit 0
fi
if [ "$STRICT" = "1" ] && [ "${#NOTSTRICT[@]}" -gt 0 ]; then
  echo "MENUNGGU KEYFRAME FINAL/LULUS (REQUIRE_KEYFRAMES=1):"; printf '  %s\n' "${NOTSTRICT[@]}"; exit 2
fi

# --- placeholder berlabel jelas (gradien + nama file yang ditunggu) ---
COLORS=("0x3b1d5e" "0x123a6d" "0x6d1212" "0x6d4a12" "0x124d3a" "0x222222" "0x4a126d" "0x0d0d1a")
make_placeholder(){ # idx out
  local i="$1" out="$2" c="${COLORS[$((i-1))]}"
  ffmpeg -y -v error -f lavfi -i "gradients=s=${W}x${H}:c0=${c}:c1=0x000000:x0=0:y0=0:x1=${W}:y1=${H}:duration=1:speed=0" \
    -frames:v 1 -vf "drawtext=fontfile=$FONT:text='PLACEHOLDER':fontsize=$(fs 84):fontcolor=yellow:borderw=3:bordercolor=black:x=(w-text_w)/2:y=h*0.34,drawtext=fontfile=$FONT:text='MENUNGGU KEYFRAME FINAL':fontsize=$(fs 48):fontcolor=white:borderw=3:bordercolor=black:x=(w-text_w)/2:y=h*0.34+$(fs 110),drawtext=fontfile=$FONT:text='${NAMES[$((i-1))]}.png':fontsize=$(fs 40):fontcolor=white:borderw=2:bordercolor=black:x=(w-text_w)/2:y=h*0.34+$(fs 185),drawtext=fontfile=$FONT:text='SCENE $i / 8':fontsize=$(fs 64):fontcolor=white@0.8:x=(w-text_w)/2:y=h*0.34+$(fs 270)" \
    "$out"
}

# --- klip per scene: gerak hidup zoom/pan halus, beda tiap scene (bukan statis) ---
make_clip(){ # img start end mode out
  local img="$1" dur frames mode="$4" out="$5" z x y
  dur=$(awk "BEGIN{printf \"%.3f\", $3-$2}"); frames=$(awk "BEGIN{printf \"%d\", $dur*$FPS}")
  case "$mode" in
    zoomin)       z="1+0.09*on/$frames";            x="iw/2-(iw/zoom/2)"; y="ih/2-(ih/zoom/2)";;
    zoominstrong) z="1+0.16*on/$frames";            x="iw/2-(iw/zoom/2)"; y="ih/2-(ih/zoom/2)";;
    zoomout)      z="1.12-0.12*on/$frames";         x="iw/2-(iw/zoom/2)"; y="ih/2-(ih/zoom/2)";;
    pulse)        z="1.05+0.025*sin(on/7)";         x="iw/2-(iw/zoom/2)"; y="ih/2-(ih/zoom/2)";;
    panleft)      z="1.10"; x="(iw-iw/zoom)*(1-on/$frames)"; y="ih/2-(ih/zoom/2)";;
    pandown)      z="1.10"; x="iw/2-(iw/zoom/2)";   y="(ih-ih/zoom)*(on/$frames)";;
    push)         z="1+0.06*on/$frames";            x="iw/2-(iw/zoom/2)+18*sin(on/9)"; y="ih/2-(ih/zoom/2)";;
    shake)        z="1.06+0.05*on/$frames";         x="iw/2-(iw/zoom/2)+10*sin(on*1.7)"; y="ih/2-(ih/zoom/2)+8*cos(on*2.3)";;
    *)            z="1+0.07*on/$frames";            x="iw/2-(iw/zoom/2)"; y="ih/2-(ih/zoom/2)";;
  esac
  # crop tengah 9:16 dulu (keyframe apa pun rasionya), upscale 1,5x agar zoompan halus
  ffmpeg -y -v error -loop 1 -i "$img" -vf \
    "crop='min(iw,ih*9/16)':'min(ih,iw*16/9)',scale=$((W*3/2)):$((H*3/2)):flags=lanczos,zoompan=z='$z':x='$x':y='$y':d=$frames:s=${W}x${H}:fps=$FPS,setsar=1,format=yuv420p" \
    -t "$dur" -c:v libx264 -preset "${PRESET:-medium}" -crf 19 "$out"
}

: > work/list.txt
for i in 1 2 3 4 5 6 7 8; do
  img="${IMGS[$((i-1))]}"
  if [ -z "$img" ]; then img="work/placeholder-s$i.png"; make_placeholder "$i" "$img"; fi
  make_clip "$img" "${STARTS[$((i-1))]}" "${ENDS[$((i-1))]}" "${MODES[$((i-1))]}" "work/s$i.mp4"
  echo "file 's$i.mp4'" >> work/list.txt
done
ffmpeg -y -v error -f concat -safe 0 -i work/list.txt -c copy work/video-naked.mp4

# --- teks layar: persis VO storyboard, lead baca 0,30 dtk (timing.tsv = waktu tampil) ---
# Safe area Shorts 1080x1920: atas >=120, subtitle di y=h-430 (di atas UI bawah),
# margin kiri/kanan >=60. Jawaban benar TIDAK pernah ditampilkan.
DT="fontfile=$FONT:fontcolor=white:borderw=$(fs 4):bordercolor=black:box=1:boxcolor=black@0.55:boxborderw=$(fs 16):x=(w-text_w)/2"
VF="drawtext=$DT:text='50 + 50 × 0 = ?':fontsize=$(fs 96):y=$(fs 130):enable='between(t,0,14.960)',"
VF+="drawtext=$DT:text='KOIN BUDI HILANG?':fontsize=$(fs 72):fontcolor=yellow:y=$(fs 270):enable='between(t,0,3.311)',"
VF+="drawtext=$DT:text='Tim 0':fontsize=$(fs 60):boxcolor=red@0.80:x=$(fs 60):y=$(fs 610):enable='between(t,5.446,14.960)',"
VF+="drawtext=$DT:text='Tim 50':fontsize=$(fs 60):boxcolor=0xB8860B@0.85:x=w-text_w-$(fs 60):y=$(fs 610):enable='between(t,7.664,14.960)',"
# countdown raksasa mengikuti VO: tiga 15,260 dua 16,142 satu 16,814 (lead 0,30)
VF+="drawtext=$DT:text='3':fontsize=$(fs 380):y=h*0.36:enable='between(t,14.960,15.842)',"
VF+="drawtext=$DT:text='2':fontsize=$(fs 380):y=h*0.36:enable='between(t,15.842,16.514)',"
VF+="drawtext=$DT:text='1':fontsize=$(fs 380):y=h*0.36:enable='between(t,16.514,17.364)',"
while IFS=$'\t' read -r cstart cend cfile; do
  case "$cstart" in ''|'#'*) continue;; esac
  VF+="drawtext=$DT:textfile=cues/$cfile:fontsize=$(fs 58):line_spacing=$(fs 10):y=h-$(fs 430):enable='between(t,$cstart,$cend)',"
done < timing.tsv
if [ ! -f "$VO" ]; then
  VF+="drawtext=$DT:text='PREVIEW TANPA VO':fontsize=$(fs 44):fontcolor=yellow:boxcolor=red@0.75:y=h-$(fs 250):enable='between(t,0,$TOTAL)',"
fi
VF="${VF%,}"

# --- audio: musik/SFX sintesis orisinal (make_audio.py, bebas lisensi) ---
python3 make_audio.py "$TOTAL" work/sfx-bed.wav

OUT="output/budi-ep04-50koin-PREVIEW-TANPA-VO.mp4"
if [ -f "$VO" ]; then
  OUT="output/budi-ep04-50koin.mp4"
  # VO asli di atas bed (bed diturunkan); durasi 21,0 dtk mengikuti VO terukur 20,971 dtk.
  ffmpeg -y -v error -i work/video-naked.mp4 -i "$VO" -i work/sfx-bed.wav \
    -filter_complex "[0:v]$VF[v];[2:a]volume=0.28[bed];[1:a]volume=0.82,apad=whole_dur=$TOTAL[vo];[vo][bed]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.85[a]" \
    -map "[v]" -map "[a]" -t "$TOTAL" -r $FPS -c:v libx264 -preset "${PRESET:-medium}" -crf 19 \
    -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart "$OUT"
else
  ffmpeg -y -v error -i work/video-naked.mp4 -i work/sfx-bed.wav \
    -filter_complex "[0:v]$VF[v];[1:a]volume=0.90[a]" \
    -map "[v]" -map "[a]" -t "$TOTAL" -r $FPS -c:v libx264 -preset "${PRESET:-medium}" -crf 19 \
    -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart "$OUT"
fi
echo "RENDER OK $OUT (keyframe hilang: ${#MISSING[@]}, VO: $([ -f "$VO" ] && echo ada || echo 'TIDAK ADA - PREVIEW'))"
ls -lh "$OUT"
