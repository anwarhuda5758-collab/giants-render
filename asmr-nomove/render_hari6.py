import base64, json, math, os, re, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

# HARI 6 ShadowLull: Api Dekat / Fireplace Hero. Resep v6 NO MOVE.
# Visual perapian asli Mixkit 2707, crop ketat mulut perapian terukur grid
# 1280x720: bata x185-945 y245-665 -> crop 864:486:128:222 (api besar,
# ubin+karangan Natal atas, pohon/foto kanan, lilin kiri TERBUANG agar
# beda nyata dari Hari 7 Kabin Natal). JUJUR: base ini TIDAK ada hewan,
# tidak ada jendela -> fokus api hero + subscribe, tanpa hewan tempelan.
# Plate persentil-gelap BEKU (bata/kayu/bara diam terkunci), hanya lidah
# api terang hidup di atasnya. Loop 10dtk crossfade 2dtk, seam kontinu.
D = os.path.dirname(os.path.abspath(__file__)); os.chdir(D)

# gabung potongan b64 besar (push GitHub kena 413 utuh)
import glob as _g
for _pat in ["perapian-asli.mp4.b64"]:
    _ps=sorted(_g.glob(_pat+".part*"))
    if _ps and not os.path.exists(_pat):
        open(_pat,"wb").write(b"".join(open(_p,"rb").read() for _p in _ps))
for f in ["perapian-asli.mp4.b64","suara-api-utama.mp3.b64","suara-kretek.mp3.b64"]:
    if os.path.exists(f):
        open(f[:-4], "wb").write(base64.b64decode(open(f).read()))
for need in ["perapian-asli.mp4", "suara-api-utama.mp3", "suara-kretek.mp3"]:
    if not os.path.exists(need):
        sys.exit(f"STOP: {need} hilang, tidak render buta.")

FPS, DUR, W, H = 25, 60, 1280, 720
# setpts 1.062: 11,3dtk -> 12,0dtk (300 frame) utk loop 250 frame mulus.
subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", "perapian-asli.mp4",
  "-vf", f"setpts=1.062*PTS,crop=760:427:110:252,scale={W}:{H}:flags=lanczos,fps={FPS}",
  "-frames:v", "300", "-c:v", "rawvideo", "-pix_fmt", "rgb24", "-f", "rawvideo", "api.raw"], check=True)
raw = np.fromfile("api.raw", dtype=np.uint8)
n = len(raw) // (W * H * 3); raw = raw[:n * W * H * 3].reshape(n, H, W, 3)
assert n >= 300, f"frame api kurang: {n}"
raw = raw[:300]  # uint8 hemat memori; konversi float per frame saja

def grade(a):
    lum = a.mean(axis=2, keepdims=True)
    a = lum + (a - lum) * 0.88                      # desaturasi tipis, bersih
    return a * np.array([0.94, 0.86, 0.76], dtype=np.float32)  # hero tetap terang hangat

# Kamera sumber zoom-in ~16% selama 11,3dtk (terukur frame0 vs frame11):
# counter-zoom per frame agar posisi api/bata DIAM terkunci (NO MOVE).
def warp_frame(j):
    s_ = 1.0 + 0.16 * (j / 299.0); cx, cy = 600.0, 380.0
    img = Image.fromarray(raw[j]).transform((W, H), Image.AFFINE,
        (s_, 0, cx * (1 - s_), 0, s_, cy * (1 - s_)), resample=Image.BILINEAR)
    return np.asarray(img, dtype=np.float32)
# Plate TAJAM satu frame asli (persentil full-frame belang streak karena
# zoom kamera): bata/kayu real beku, wilayah api diganti interior gelap
# blur, lidah api hidup counter-zoom di atasnya.
_mx = np.zeros((H, W), dtype=np.float32)
for _j in range(0, 300, 10):
    _mx = np.maximum(_mx, warp_frame(_j).max(axis=2))
_fmask = np.asarray(Image.fromarray(
    (np.clip((_mx - 150) / 60.0, 0, 1) * 255).astype(np.uint8)).filter(
    ImageFilter.GaussianBlur(12)), dtype=np.float32) / 255.0
_base = raw[40].astype(np.float32)
_dark = np.asarray(Image.fromarray(np.clip(
    _base * np.array([0.42, 0.30, 0.22], dtype=np.float32), 0, 255).astype(np.uint8)).filter(
    ImageFilter.GaussianBlur(18)), dtype=np.float32)
plate = grade(_base * (1 - _fmask[:, :, None]) + _dark * _fmask[:, :, None])
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
shadow = (0.55 + 0.45 * np.exp(-(((xx - W * 0.50) / (W * 0.55)) ** 2
                                 + ((yy - H * 0.58) / (H * 0.62)) ** 2)))[:, :, None]
plate = plate * shadow

LOOP, XF = 250, 50
def fire_frame(i):
    j = i % LOOP
    if j < LOOP - XF:
        src = warp_frame(j + XF)
    else:
        a = (j - (LOOP - XF) + 1) / (XF + 1)
        src = warp_frame(j + XF) * (1 - a) + warp_frame(j - (LOOP - XF)) * a
    src = src * shadow * np.array([1.0, 0.95, 0.88], dtype=np.float32)
    lum = src.max(axis=2, keepdims=True)
    # ambang tinggi: hanya inti lidah api kuning-putih hidup; bata oranye
    # (lum lebih rendah) tetap plate beku -> posisi api NO MOVE.
    alpha = np.clip((lum - 145) / 95.0, 0, 1) ** 1.2
    return plate * (1 - alpha) + src * alpha

try:
    FONT_SUB = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 17)
except Exception:
    FONT_SUB = ImageFont.load_default()
def draw_subscribe(img, t):
    alpha = int(255 * (0.75 + 0.20 * math.sin(2 * math.pi * t / 3.0)))  # kedip lembut 3dtk
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(layer)
    x1, y1, x0, y0 = W - 24, H - 24, W - 24 - 168, H - 24 - 38
    d.rounded_rectangle([x0, y0, x1 - 44, y1], radius=10, fill=(204, 0, 0, alpha))
    d.text(((x0 + x1 - 44) / 2, (y0 + y1) / 2), "SUBSCRIBE", font=FONT_SUB,
           fill=(255, 255, 255, alpha), anchor="mm")
    cx, cy, r = x1 - 20, (y0 + y1) // 2, 17
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(255, 255, 255, alpha))
    d.polygon([(cx - 7, cy + 5), (cx - 4, cy - 6), (cx + 4, cy - 6), (cx + 7, cy + 5)], fill=(60, 60, 60, alpha))
    d.ellipse([cx - 3, cy - 10, cx + 3, cy - 5], fill=(60, 60, 60, alpha))
    d.ellipse([cx - 3, cy + 6, cx + 3, cy + 11], fill=(60, 60, 60, alpha))
    base = img.convert("RGBA"); base.alpha_composite(layer)
    return np.asarray(base.convert("RGB"))

def compose(i):
    frame = np.clip(fire_frame(i), 0, 255).astype(np.uint8)
    return draw_subscribe(Image.fromarray(frame), i / FPS)

def diff(a, b, box):
    y0, y1, x0, x1 = box
    return float(np.abs(a[y0:y1, x0:x1].astype(np.float32) - b[y0:y1, x0:x1].astype(np.float32)).mean())
def qc(q):
    a, b = q[0], q[FPS * 30]
    print("QC bata-kiri diff vs30dtk (kecil=NO MOVE)", diff(a, b, (80, 520, 30, 230)))
    print("QC bata-kanan diff vs30dtk", diff(a, b, (80, 520, 1030, 1240)))
    print("QC api-tengah antar-frame (hidup>0)", diff(q[0], q[1], (60, 560, 430, 850)))
    print("QC api batas-loop antar-frame", diff(q[FPS * 10 - 1], q[FPS * 10], (60, 560, 430, 850)))
    print("QC api seam60-0", diff(q[FPS * DUR - 1], q[0], (60, 560, 430, 850)))
    print("QC lantai-hearth diff vs30dtk", diff(a, b, (640, 700, 100, 700)))

if os.environ.get("STILL"):
    q = {}
    for i in (0, 1, 125, 249, 250, 750, 1499):
        q[i] = compose(i); Image.fromarray(q[i]).save(f"still-hari6-{i}.jpg", quality=92)
    qc(q); print("still ok"); sys.exit(0)

# ===== SUARA HARI 6 (mastering 2-pass loudnorm, BEDA dari Hari 1 terkunci) =====
# Api dekat: TANPA hujan/jangkrik. Bed offset 74dtk (potongan lain dari
# 185dtk), lebih dekat/hangat: vol0.95 LP6800 lowshelf+2.5. Kretek offset
# 11dtk, gate thr0.17 (lebih jarang dari Hari1 0.14) vol0.055 LP5200
# super lembut. Desis dibuang: highshelf7.5k-10 LP7600 afftdn. -21.5 LUFS.
CHAIN = ("[0:a]volume=0.95,lowpass=f=6800,lowshelf=f=180:g=2.5[a0];"
         "[1:a]volume=0.028,agate=threshold=0.17:ratio=6:attack=12:release=500,"
         "lowpass=f=5200,equalizer=f=4500:t=q:w=1:g=-6[a1];"
         "[a0][a1]amix=inputs=2:normalize=0,"
         "highpass=f=65,afftdn=nr=9:nf=-48,lowshelf=f=200:g=2,"
         "equalizer=f=3200:t=q:w=1:g=-2,equalizer=f=5500:t=q:w=1.2:g=-2,"
         "highshelf=f=7500:g=-3,lowpass=f=10000,"
         "acompressor=threshold=-24dB:ratio=4:attack=5:release=900,"
         "alimiter=limit=0.25:level=false:attack=8:release=200")
INPUTS = ["-stream_loop", "-1", "-ss", "74", "-t", "62", "-i", "suara-api-utama.mp3",
          "-stream_loop", "-1", "-ss", "11", "-t", "62", "-i", "suara-kretek.mp3"]
def run(args):
    return subprocess.run(args, capture_output=True, text=True)
r = run(["ffmpeg", "-hide_banner", *INPUTS,
         "-filter_complex", CHAIN + ",loudnorm=I=-21.5:TP=-5:LRA=5:print_format=json[a]",
         "-map", "[a]", "-f", "null", "-"])
m = re.search(r"\{\s*\"input_i\".*?\}", r.stderr, re.S)
if not m:
    sys.exit("STOP: ukur loudnorm pass1 gagal\n" + r.stderr[-800:])
meas = json.loads(m.group(0)); print("QC ukur pass1", meas, flush=True)
if all(math.isfinite(float(meas[k])) for k in
       ("input_i", "input_tp", "input_lra", "input_thresh", "target_offset")):
    ln = (f"loudnorm=I=-21.5:TP=-5:LRA=5:measured_I={meas['input_i']}:measured_TP={meas['input_tp']}"
          f":measured_LRA={meas['input_lra']}:measured_thresh={meas['input_thresh']}"
          f":offset={meas['target_offset']}:linear=true")
else:
    print("PERINGATAN: ukur loudnorm tidak finite (audio senyap?), pakai loudnorm 1-pass")
    ln = "loudnorm=I=-21.5:TP=-5:LRA=5"
subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", *INPUTS,
                "-filter_complex",
                CHAIN + f",{ln},alimiter=limit=0.25:level=false:attack=5:release=150,"
                        "aresample=48000,atrim=0:60,afade=t=in:d=0.3,afade=t=out:st=59.7:d=0.3[a]",
                "-map", "[a]", "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "suara-hari6.m4a"], check=True)

out = "asmr-live-hari6-api-dekat-hero-60dtk.mp4"
p = subprocess.Popen(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "rawvideo",
  "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-i", "suara-hari6.m4a",
  "-t", str(DUR), "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", "-preset", "medium",
  "-tune", "stillimage", "-g", "50", "-keyint_min", "50", "-sc_threshold", "0",
  "-b:v", "3000k", "-maxrate", "3000k", "-bufsize", "6000k",
  "-c:a", "copy", "-movflags", "+faststart", out], stdin=subprocess.PIPE)
q = {}
for i in range(FPS * DUR):
    fr = compose(i)
    if i in (0, 1, FPS * 10 - 1, FPS * 10, FPS * 30, FPS * DUR - 1):
        q[i] = fr; Image.fromarray(fr).save(f"qc-hari6-{i}.jpg", quality=90)
    p.stdin.write(fr.tobytes())
p.stdin.close(); rc = p.wait()
assert rc == 0 and os.path.getsize(out) > 1000000, f"render gagal rc={rc}"
qc(q)
r = run(["ffmpeg", "-hide_banner", "-i", out, "-vn", "-af", "loudnorm=print_format=json", "-f", "null", "-"])
print("QC final loudnorm", re.search(r"\{\s*\"input_i\".*?\}", r.stderr, re.S).group(0))
for name, f in [("kretek-1-4k", "highpass=f=1000,lowpass=f=4000"),
                ("desis-8-12k", "highpass=f=8000,lowpass=f=12000")]:
    r = run(["ffmpeg", "-hide_banner", "-i", out, "-vn", "-af", f + ",volumedetect", "-f", "null", "-"])
    print("QC", name, re.findall(r"(?:mean|max)_volume: [-\d.]+ dB", r.stderr))
r = run(["ffprobe", "-v", "error", "-show_entries",
         "stream=codec_type,width,height,r_frame_rate,sample_rate,bit_rate:format=duration",
         "-of", "compact", out])
print(r.stdout); print(out, os.path.getsize(out), "crop 760:427:110:252 NO-HEWAN NO-JENDELA")
