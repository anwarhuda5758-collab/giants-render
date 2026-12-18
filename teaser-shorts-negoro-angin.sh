#!/usr/bin/env bash
# teaser-shorts-negoro-angin.sh — CONTOH teaser Shorts vertikal 1080x1920, 35 detik.
# Audio: Negoro Angin dari 12 lagu ASLI belum pitch, detik 58-93, mastering loudnorm
# dua pass -14 LUFS/TP-1,5 TANPA pitch shift. Visual: footage sawah anti-loop,
# 5 segmen x 7 detik (mulai 5/125/245/365/60), mirror + zoom/crop bergantian,
# crop vertikal penuh tanpa pita hitam, visualizer showcqt kuning-emas transparan.
# Teks: 0-3 NEGORO ANGIN FULL ALBUM, 3-30 12 LAGU JAWA TERBARU 2026,
# 30-35 FULLNYA DI SENJA DANGDUT LAWAS. Contoh untuk dicek Anwar, JANGAN upload dulu.
set -euo pipefail
OUTPUT_DIR="${OUTPUT_DIR:-output}"; WORK_DIR="${WORK_DIR:-work-teaser-shorts}"
SRC="$WORK_DIR/footage-sawah.mp4"; AUDIO="$WORK_DIR/12-lagu-asli.mp3"
OUT="$OUTPUT_DIR/teaser-shorts-negoro-angin.mp4"
export WORK_DIR SRC AUDIO OUT
FOOTAGE_ID="1MNT5Wza09l56ZE2TmcyeQbuY5eENdibD"; FOOTAGE_SIZE=292282716; FOOTAGE_SHA256="3decdeac3c9aac0e8fdf6ad99f9cd6e490f907b51b546e0cd196d0576c8d7799"
AUDIO_ID="13vBi8Sc_SWKs4yoYrOlz3Ibr-m2ZzW85"; AUDIO_SIZE=70352561; AUDIO_SHA256="d167ce508ba0ce51fc3df5b5bddb90d8763287e0d03b4d6a59dd3ce13beb021b"
mkdir -p "$OUTPUT_DIR" "$WORK_DIR"
log() { echo "[teaser-shorts] $*"; }
bash -n "$0" || { echo "sintaks rusak" >&2; exit 1; }
for cmd in ffmpeg ffprobe curl python3; do command -v "$cmd" >/dev/null || { echo "$cmd tidak ada" >&2; exit 1; }; done
FILTERS="$(ffmpeg -hide_banner -filters 2>/dev/null)"
for f in scale crop fps setsar format overlay colorkey colorchannelmixer asplit volume highpass bass treble showcqt hflip trim setpts concat loudnorm aresample afade drawtext; do grep -qw "$f" <<<"$FILTERS" || { echo "filter $f tidak tersedia" >&2; exit 1; }; done
ENCODERS="$(ffmpeg -hide_banner -encoders 2>/dev/null)"
for e in libx264 aac; do grep -qw "$e" <<<"$ENCODERS" || { echo "encoder $e tidak tersedia" >&2; exit 1; }; done
# Font teks besar: cari yang ada di runner, gagal terlihat bila tidak ada satu pun.
FONT=""
for cand in /usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf \
            /usr/share/fonts/truetype/noto/NotoSans-Bold.ttf \
            /usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf; do
  [ -f "$cand" ] && { FONT="$cand"; break; }
done
[ -n "$FONT" ] || { echo "ERROR font bold untuk drawtext tidak ditemukan di runner" >&2; exit 1; }
export FONT
ffmpeg -version | awk "NR==1"
log "Cek awal OK: teaser Shorts 1080x1920 35s, 5 segmen anti-loop, showcqt emas, font $FONT"
dl_range() { # file id size sha256 label
  if [ -s "$1" ] && [ "$(stat -c%s "$1")" = "$3" ] && echo "$4  $1" | sha256sum -c - >/dev/null 2>&1; then log "$5 sudah ada, sha256 cocok"; return 0; fi
  log "Unduh $5 per potongan Range 4MiB dari Drive..."
  local chunk=4194304 start=0 end want ok try
  : > "$1.tmp"
  while [ "$start" -lt "$3" ]; do
    end=$((start + chunk - 1)); [ "$end" -ge "$3" ] && end=$(($3 - 1))
    want=$((end - start + 1)); ok=0
    for try in 1 2 3 4 5; do
      if curl -sL --fail -r "$start-$end" -o "$WORK_DIR/dl.chunk" "https://drive.usercontent.google.com/download?id=$2&export=download&confirm=t" && [ "$(stat -c%s "$WORK_DIR/dl.chunk")" = "$want" ]; then ok=1; break; fi
      log "Potongan $5 $start-$end gagal (percobaan $try), ulang..."; sleep $((try * 10))
    done
    [ "$ok" = "1" ] || { echo "ERROR unduh potongan $5 $start-$end (quota/izin Drive?)" >&2; exit 1; }
    cat "$WORK_DIR/dl.chunk" >> "$1.tmp"; start=$((end + 1))
  done
  mv "$1.tmp" "$1"
  [ "$(stat -c%s "$1")" = "$3" ] || { echo "ERROR ukuran $5 tidak cocok: $(stat -c%s "$1") != $3" >&2; exit 1; }
  echo "$4  $1" | sha256sum -c - || { echo "ERROR sha256 $5 tidak cocok" >&2; exit 1; }
  log "$5 OK: $3 byte sha256 cocok"
}
dl_range "$SRC" "$FOOTAGE_ID" "$FOOTAGE_SIZE" "$FOOTAGE_SHA256" "footage-sawah.mp4"
MAGIC="$(head -c 12 "$SRC" | tail -c 8)"; case "$MAGIC" in *ftyp*) ;; *) echo "ERROR footage bukan MP4: $MAGIC" >&2; exit 1;; esac
dl_range "$AUDIO" "$AUDIO_ID" "$AUDIO_SIZE" "$AUDIO_SHA256" "12-lagu-asli.mp3"
dur() { ffprobe -v error -show_entries format=duration -of csv=p=0 "$1"; }
VDUR="$(dur "$SRC")"; ADUR="$(dur "$AUDIO")"
log "Footage ${VDUR}s, audio 12 lagu asli ${ADUR}s"
python3 -c "import sys; sys.exit(0 if 490 < float('$VDUR') < 505 and 3500 < float('$ADUR') < 3530 else 1)" || { echo "ERROR durasi input di luar dugaan: footage $VDUR audio $ADUR" >&2; exit 1; }
python3 - <<'PYEOF'
import json, os, re, subprocess, sys
SRC=os.environ["SRC"]; AUDIO=os.environ["AUDIO"]; OUT=os.environ["OUT"]; FONT=os.environ["FONT"]
# Mastering loudnorm dua pass pada potongan 58-93s, TANPA pitch shift
print("[teaser-shorts] Analisis loudnorm potongan Negoro Angin 58-93s...", flush=True)
r=subprocess.run(["ffmpeg","-hide_banner","-ss","58","-t","35","-i",AUDIO,"-vn",
                  "-af","loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json","-f","null","-"],
                 capture_output=True,text=True)
m=re.search(r"\{[^{}]*\"input_i\"[^{}]*\}", r.stderr, re.S)
if not m:
    print(r.stderr[-3000:]); sys.exit("ERROR analisis loudnorm gagal")
meas=json.loads(m.group(0))
print("[teaser-shorts] Loudnorm terukur:", meas, flush=True)
loud=(f"loudnorm=I=-14:TP=-1.5:LRA=11:measured_I={meas['input_i']}:measured_TP={meas['input_tp']}"
      f":measured_LRA={meas['input_lra']}:measured_thresh={meas['input_thresh']}:offset={meas['target_offset']}:linear=true")
# 5 segmen x 7s anti-loop: mulai beda, mirror segmen genap, zoom/crop bergantian.
# Sumber vertikal 720x1280; skala dasar 1080x1920 (1,5x) lalu zoom di atasnya.
segs=[(5,   1080,1920,0,0,     False),
      (125, 1242,2208,81,144,  True),
      (245, 1404,2496,162,288, False),
      (365, 1152,2048,36,64,   True),
      (60,  1296,2304,108,192, False)]
cmd=["ffmpeg","-y","-v","error","-stats"]
for start,w,h,x,y,mirror in segs:
    cmd+=["-ss",str(start),"-t","7","-i",SRC]
cmd+=["-ss","58","-t","35","-i",AUDIO]
parts=[]
for i,(start,w,h,x,y,mirror) in enumerate(segs):
    flip="hflip," if mirror else ""
    parts.append(f"[{i}:v]trim=0:7,setpts=PTS-STARTPTS,{flip}scale={w}:{h},crop=1080:1920:{x}:{y},fps=30,setsar=1[s{i}]")
parts.append("".join(f"[s{i}]" for i in range(len(segs)))+f"concat=n={len(segs)}:v=1:a=0[bg]")
parts.append(f"[5:a]{loud},aresample=48000,afade=t=in:st=0:d=0.3,afade=t=out:st=34:d=1,asplit=2[aout][avis]")
parts.append("[avis]highpass=f=80,bass=g=-6,treble=g=6,volume=9dB,showcqt=s=540x180:fps=30:bar_h=180:axis_h=0:sono_h=0:axis=0:bar_v=25:bar_g=1.5:tc=0.3:count=6:basefreq=50:endfreq=12000:cscheme=1|0.85|0.2|1|0.85|0.2,scale=1080:180:flags=neighbor,format=rgba,colorkey=0x000000:0.15:0.1,colorchannelmixer=aa=0.9[viz]")
parts.append("[bg][viz]overlay=x=0:y=1580:shortest=1[bgv]")
def dt(text,size,y,t0,t1):
    return (f"drawtext=fontfile={FONT}:text='{text}':fontsize={size}:fontcolor=white:"
            f"borderw=6:bordercolor=black:box=1:boxcolor=black@0.35:boxborderw=24:"
            f"x=(w-text_w)/2:y={y}:enable='between(t\\,{t0}\\,{t1})'")
texts=[dt("NEGORO ANGIN",88,170,0,3), dt("FULL ALBUM",88,285,0,3),
       dt("12 LAGU JAWA",88,170,3,30), dt("TERBARU 2026",88,285,3,30),
       dt("FULLNYA DI",72,190,30,35), dt("SENJA DANGDUT LAWAS",68,300,30,35)]
parts.append("[bgv]"+",".join(texts)+",format=yuv420p,setsar=1[vout]")
cmd+=["-filter_complex",";".join(parts),"-map","[vout]","-map","[aout]",
      "-c:v","libx264","-preset","veryfast","-crf","20","-maxrate","2800k","-bufsize","5600k",
      "-r","30","-g","60","-c:a","aac","-b:a","192k","-ar","48000","-ac","2",
      "-t","35","-frames:v","1050","-movflags","+faststart",OUT]
print("[teaser-shorts] Render teaser BATAS KERAS 35s frames 1050 CRF20 maxrate2800k...", flush=True)
subprocess.run(cmd,check=True)
PYEOF
[ -s "$OUT" ] || { echo "ERROR hasil teaser tidak ada" >&2; exit 1; }
OW="$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$OUT")"
OH="$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$OUT")"
OFPS="$(ffprobe -v error -select_streams v:0 -show_entries stream=avg_frame_rate -of csv=p=0 "$OUT")"
ODUR="$(dur "$OUT")"; OSIZE="$(stat -c%s "$OUT")"
OA="$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$OUT" | awk "NR==1" || true)"
[ "$OW" = "1080" ] && [ "$OH" = "1920" ] || { echo "ERROR hasil bukan 1080x1920: ${OW}x${OH}" >&2; exit 1; }
[ -n "$OA" ] || { echo "ERROR hasil tidak ada audio" >&2; exit 1; }
python3 -c "import sys; d=float('$ODUR'); s=int('$OSIZE'); print(f'[teaser-shorts] QC durasi {d:.2f}s ukuran {s} byte fps $OFPS'); sys.exit(0 if 34 < d < 36 and s < 20000000 else 1)" || { echo "ERROR durasi/ukuran teaser di luar target 35s/<20MB" >&2; exit 1; }
log "Cek loudness hasil mastering..."
ffmpeg -hide_banner -i "$OUT" -vn -af loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json -f null - 2> "$WORK_DIR/loudnorm-out.txt" || true
python3 - <<'PYEOF2'
import json, os, re, sys
t=open(os.path.join(os.environ["WORK_DIR"],"loudnorm-out.txt")).read()
m=re.search(r"\{[^{}]*\"input_i\"[^{}]*\}", t, re.S)
if not m: sys.exit("ERROR QC loudnorm tidak terbaca")
d=json.loads(m.group(0)); i=float(d["input_i"]); tp=float(d["input_tp"])
print(f"[teaser-shorts] QC loudness hasil: {i:.2f} LUFS, true peak {tp:.2f} dBTP")
sys.exit(0 if -15.5 <= i <= -12.5 and tp <= -1.0 else 1)
PYEOF2
ls -lh "$OUT"
log "SELESAI TEASER: $OUT"
