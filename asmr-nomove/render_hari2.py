# ShadowLull live hari2 dapur-kayu-malam - resep v6 PERBAIKAN TIM4 (2026-12-15):
# eksterior jendela MALAM biru gelap (mask semua bukaan incl tengah), kabut/berkas siang
# diredam statis, mask api mengikuti lengkung tungku nol celah hitam, hujan manik+runner
# alami anti-barcode, periode napas membagi 60, fase api beda hari lain (anti-berulang).
# Api NO MOVE plate beku + lidah api normal; presipitasi hanya di kaca (mask keras);
# perut anjing+kucing hidup (mask torso); subscribe+lonceng pojok kanan berkedip lembut.
# Encode: 1280x720 25fps 60dtk, GOP 50 (keyframe tepat 2 dtk), 3000k/max3000k/buf6000k, AAC48k.
# Suara racikan beda dari hari1 (offset segmen/gate/level hujan/EQ/mastering di CHAIN bawah).
import base64, json, math, os, random, re, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

D = os.path.dirname(os.path.abspath(__file__)); os.chdir(D)
for f in ["base-hari2.jpg.b64","api-asli.mp4.b64","suara-api-utama.mp3.b64","suara-kretek.mp3.b64","suara-hujan-lembut.mp3.b64"]:
    if os.path.exists(f):
        open(f[:-4], "wb").write(base64.b64decode(open(f).read()))
for need in ["base-hari2.jpg", "api-asli.mp4", "suara-api-utama.mp3", "suara-kretek.mp3", "suara-hujan-lembut.mp3"]:
    if not os.path.exists(need):
        sys.exit(f"STOP: {need} hilang, tidak render buta.")

FPS, DUR, W, H = 25, 60, 1280, 720
base = Image.open("base-hari2.jpg").convert("RGB").resize((W, H), Image.LANCZOS)
base_np = np.asarray(base, dtype=np.float32)
# Base dapur PAGI -> grade MALAM statis: gelapkan, desaturasi, dinginkan jendela.
_lum = base_np.mean(axis=2, keepdims=True)
base_np = (_lum + (base_np - _lum) * 0.55) * np.array([0.40, 0.46, 0.60], dtype=np.float32)
base_np = np.clip(base_np, 0, 255)
# EKSTERIOR MALAM: semua bukaan jendela (kiri+tengah terbuka+kanan) biru malam gelap,
# daun luar nyaris siluet. Statis (plate), bingkai kayu tidak ikut digelapkan.
EXT = [[(34, 4), (142, 4), (144, 352), (40, 358)], [(168, 0), (316, 0), (312, 344), (172, 352)],
       [(330, 16), (432, 14), (434, 318), (336, 320)]]
_ext = Image.new("L", (W, H), 0)
for _p in EXT: ImageDraw.Draw(_ext).polygon(_p, fill=255)
_ext_a = np.asarray(_ext.filter(ImageFilter.GaussianBlur(1.5)), dtype=np.float32)[:, :, None] / 255.0
_lum2 = base_np.mean(axis=2, keepdims=True)
_night = (_lum2 + (base_np - _lum2) * 0.20) * np.array([0.22, 0.32, 0.58], dtype=np.float32)
_night = 255.0 * np.clip(_night / 255.0, 0, 1) ** 1.1
base_np = np.clip(base_np * (1 - _ext_a) + _night * _ext_a, 0, 255)
# Berkas cahaya siang + blob kabut tengah diredam statis (bukan bercak terang diam).
_beam = Image.new("L", (W, H), 0)
ImageDraw.Draw(_beam).polygon([(170, 40), (330, 30), (580, 440), (280, 480)], fill=255)
_beam_a = np.asarray(_beam.filter(ImageFilter.GaussianBlur(28)), dtype=np.float32)[:, :, None] / 255.0
_lum3 = base_np.mean(axis=2, keepdims=True)
base_np = np.clip((base_np * (1 - 0.38 * _beam_a) + _lum3 * 0.38 * _beam_a) * (1 - 0.28 * _beam_a), 0, 255)
# Glow hangat STATIS di sekitar perapian (plate, tidak bergerak).
_gy, _gx = np.mgrid[0:H, 0:W].astype(np.float32)
(_gcx, _gcy), _gr, _gcol = ((935, 440), 340, (38, 18, 4))
_fall = np.exp(-(((_gx - _gcx) / _gr) ** 2 + ((_gy - _gcy) / (_gr * 0.8)) ** 2))[:, :, None]
base_np = np.clip(base_np + _fall * np.array(_gcol, dtype=np.float32), 0, 255)

# ================= API NO MOVE, mask lengkung lubang perapian terukur =================
FX, FY, FW, FH = (840, 372, 188, 124)
subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", "api-asli.mp4",
  "-vf", f"setpts=1.062*PTS,crop=620:410:365:232,scale={FW}:{FH},fps={FPS}",
  "-frames:v", "300", "-c:v", "rawvideo", "-pix_fmt", "rgb24", "-f", "rawvideo", "api.raw"], check=True)
raw = np.fromfile("api.raw", dtype=np.uint8)
n = len(raw) // (FW * FH * 3); raw = raw[:n * FW * FH * 3].reshape(n, FH, FW, 3)
assert n >= 300, f"frame api kurang: {n}"
raw = raw[:300].astype(np.float32)

def grade(a):
    lum = a.mean(axis=2, keepdims=True)
    a = lum + (a - lum) * 0.62
    return a * np.array([0.42, 0.34, 0.28], dtype=np.float32)

plate = grade(np.percentile(raw[::3], 15, axis=0))  # kayu/bara/interior BEKU
raw = raw * np.array([0.98, 0.88, 0.76], dtype=np.float32)
yy, xx = np.mgrid[0:FH, 0:FW].astype(np.float32)
shadow = (0.45 + 0.55 * np.exp(-(((xx - FW * 0.52) / (FW * 0.42)) ** 2
                                 + ((yy - FH * 0.62) / (FH * 0.55)) ** 2)))[:, :, None]
plate = plate * shadow
_edge = 0.52 + 0.48 * np.exp(-(((xx - FW * 0.55) / (FW * 0.46)) ** 2 + ((yy - FH * 0.58) / (FH * 0.62)) ** 2))
plate = plate * _edge[:, :, None]  # interior tungku gelap ke tepi, bukan kotak bata terang
mask_img = Image.new("L", (FW, FH), 0)
ImageDraw.Draw(mask_img).polygon([(5, 54), (20, 26), (56, 11), (96, 6), (136, 11), (168, 26), (183, 54), (185, 121), (3, 121)], fill=255)
mask = np.asarray(mask_img.filter(ImageFilter.GaussianBlur(1.2)), dtype=np.float32) / 255.0
mask = mask[:, :, None]

LOOP, XF, FIRE_OFF = 250, 50, 137  # fase api beda hari lain  # loop 10 dtk, crossfade 2 dtk, seam kontinu
def fire_frame(i):
    j = (i + FIRE_OFF) % LOOP
    if j < LOOP - XF:
        src = raw[j + XF]
    else:
        a = (j - (LOOP - XF) + 1) / (XF + 1)
        src = raw[j + XF] * (1 - a) + raw[j - (LOOP - XF)] * a
    src = src * shadow
    lum = src.max(axis=2, keepdims=True)
    alpha = np.clip((lum - 80) / 110, 0, 1) ** 1.15  # hanya lidah api hidup
    return plate * (1 - alpha) + src * alpha

# ================= PRESIPITASI: jendela DIAM, hanya di kaca (mask keras) =================
panes = [[(40, 6), (126, 6), (126, 38), (40, 36)], [(44, 60), (130, 58), (132, 190), (46, 192)], [(50, 216), (138, 214), (140, 346), (54, 348)], [(332, 22), (426, 18), (428, 80), (334, 82)], [(334, 98), (428, 96), (430, 196), (336, 198)], [(338, 216), (430, 214), (432, 314), (340, 316)]]
precip_mask = Image.new("L", (W, H), 0)
_rd = ImageDraw.Draw(precip_mask)
for poly in panes:
    _rd.polygon(poly, fill=255)
precip_mask_np = np.asarray(precip_mask) > 0  # tanpa blur = nol bocor ke bingkai


# Hujan di kaca ALAMI (anti-barcode): manik persisten + runner lambat berekor pudar.
# Semua periode membagi 60 dtk -> seam loop mulus. Mask keras: nol piksel di bingkai.
rng = random.Random(20261215)
beads, runners = [], []
for _ in range(150):
    poly = rng.choice(panes)
    xs = [p[0] for p in poly]; ys = [p[1] for p in poly]
    beads.append((rng.uniform(min(xs), max(xs)), rng.uniform(min(ys), max(ys)),
                  rng.choice([0.8, 1.0, 1.2, 1.5, 1.9, 2.4]), rng.randint(7, 30),
                  rng.uniform(0, 6.283), 60.0 / rng.randint(8, 20)))
for _ in range(38):
    poly = rng.choice(panes)
    xs = [p[0] for p in poly]; ys = [p[1] for p in poly]
    top, bot = min(ys), max(ys)
    span = (bot - top) + 30
    runners.append(dict(x=rng.uniform(min(xs), max(xs)), y0=rng.uniform(top, bot),
                        top=top, span=span, vy=rng.randint(2, 7) * span / 60.0,
                        trail=rng.uniform(14, 38), al=rng.randint(22, 58),
                        wd=rng.choice([1, 1, 2]), ph=rng.uniform(0, 6.283),
                        wob=rng.uniform(0.5, 2.0), r=rng.uniform(1.5, 2.6)))

def draw_precip(frame_np, t):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for x, y, r, al, ph, per in beads:
        a = int(al * (0.85 + 0.15 * math.sin(2 * math.pi * t / per + ph)))
        d.ellipse([x - r, y - r, x + r, y + r], fill=(190, 214, 238, a))
        d.ellipse([x - r * 0.35, y - r * 0.45, x + r * 0.1, y - r * 0.05],
                  fill=(235, 245, 255, min(255, a + 10)))
    for f in runners:
        y = f["top"] - 15 + ((f["y0"] - f["top"] + 15 + f["vy"] * t) % f["span"])
        x = f["x"] + f["wob"] * math.sin(2 * math.pi * t / 5.0 + f["ph"])
        for k in range(5):
            y1 = y - f["trail"] * k / 5; y0 = y - f["trail"] * (k + 1) / 5
            d.line([x, y0, x, y1], fill=(188, 214, 240, int(f["al"] * (1 - k / 5) * 0.55)),
                   width=f["wd"])
        r = f["r"]
        d.ellipse([x - r, y - r, x + r, y + r], fill=(205, 226, 248, f["al"]))
    layer = layer.filter(ImageFilter.GaussianBlur(0.6))
    la = np.asarray(layer, dtype=np.float32)
    alpha = (la[:, :, 3:4] / 255.0) * precip_mask_np[:, :, None]
    return frame_np * (1 - alpha) + la[:, :, :3] * alpha

# ================= NAPAS PERUT sinus halus subpiksel, torso saja =================
def belly(frame_np, cx, cy, rx, ry, amp_px, phase):
    x0, x1 = int(cx - rx), int(cx + rx)
    y0, y1 = int(cy - ry), int(cy + ry)
    reg = frame_np[y0:y1, x0:x1]
    h, w = reg.shape[:2]
    gy, gx = np.mgrid[0:h, 0:w].astype(np.float32)
    weight = np.clip(1 - (((gx - w / 2) / (w / 2)) ** 2 + ((gy - h / 2) / (h / 2)) ** 2), 0, 1)
    weight = weight ** 1.5
    src_y = np.clip(gy - amp_px * phase * weight, 0, h - 1.001)
    yi = src_y.astype(np.int32); frac = (src_y - yi)[:, :, None]
    warped = reg[yi, np.arange(w)[None, :]] * (1 - frac) + reg[yi + 1, np.arange(w)[None, :]] * frac
    frame_np[y0:y1, x0:x1] = warped
    return frame_np

try:
    FONT_SUB = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 17)
except Exception:
    FONT_SUB = ImageFont.load_default()
def draw_subscribe(img, t):
    alpha = int(255 * (0.75 + 0.20 * math.sin(2 * math.pi * t / 3.0)))
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    x1, y1, x0, y0 = W - 24, H - 24, W - 24 - 168, H - 24 - 38
    d.rounded_rectangle([x0, y0, x1 - 44, y1], radius=10, fill=(204, 0, 0, alpha))
    d.text(((x0 + x1 - 44) / 2, (y0 + y1) / 2), "SUBSCRIBE", font=FONT_SUB,
           fill=(255, 255, 255, alpha), anchor="mm")
    cx, cy, r = x1 - 20, (y0 + y1) // 2, 17
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(255, 255, 255, alpha))
    d.polygon([(cx - 7, cy + 5), (cx - 4, cy - 6), (cx + 4, cy - 6), (cx + 7, cy + 5)], fill=(60, 60, 60, alpha))
    d.ellipse([cx - 3, cy - 10, cx + 3, cy - 5], fill=(60, 60, 60, alpha))
    d.ellipse([cx - 3, cy + 6, cx + 3, cy + 11], fill=(60, 60, 60, alpha))
    out = img.convert("RGBA"); out.alpha_composite(layer)
    return np.asarray(out.convert("RGB"))

DOG = (625, 565, 80, 38, 5.0, 60/13, 0.0)  # cx, cy, rx, ry, amp_px, periode_dtk, fase
CAT = (875, 642, 70, 30, 3.4, 60/18, 1.3)
def compose(i):
    t = i / FPS
    frame = base_np.copy()
    comp = fire_frame(i)
    region = frame[FY:FY + FH, FX:FX + FW]
    frame[FY:FY + FH, FX:FX + FW] = region * (1 - mask) + comp * mask
    frame = draw_precip(frame, t)
    for cx, cy, rx, ry, amp, period, ph in (DOG, CAT):
        frame = belly(frame, cx, cy, rx, ry, amp,
                      0.5 + 0.5 * math.sin(2 * math.pi * t / period + ph))
    frame = np.clip(frame, 0, 255).astype(np.uint8)
    return draw_subscribe(Image.fromarray(frame), t)

if os.environ.get("STILL"):
    _q = {}
    for i in (0, 1, 125, 750, 1499):
        _q[i] = compose(i).astype(np.float32)
        Image.fromarray(_q[i].astype(np.uint8)).save(f"still-hari2-{i}.jpg", quality=92)
    _extm = _ext_a[:, :, 0] > 0.5
    print("QC eksterior-jendela mean RGB (malam: gelap, B>G>R)", _q[750][_extm].mean(axis=0).round(1))
    print("QC bingkai diff 0vs750 (harus 0,0)", float(np.abs(_q[0][100:300, 146:164] - _q[750][100:300, 146:164]).mean()))
    print("QC latar diff 0vs750 (harus 0,0)", float(np.abs(_q[0][70:190, 560:770] - _q[750][70:190, 560:770]).mean()))
    print("QC kaca antar-frame (harus >0 kecil)", float(np.abs(_q[0][60:190, 46:130] - _q[1][60:190, 46:130]).mean()))
    print("still ok"); sys.exit(0)

# ================= SUARA racikan hari2 (beda hari1: offset/gate/hujan/EQ) =================
# Kretek jarang-jarang super lembut (gate), hujan sedikit super lembut DI BAWAH kretek,
# desis dibuang (lowpass+EQ+highshelf), mastering alat kita: afftdn+kompresor+limiter+loudnorm 2-pass.
CHAIN = '[0:a]volume=0.80,lowpass=f=7000,equalizer=f=250:t=q:w=1:g=1[a0];[1:a]volume=0.035,agate=threshold=0.17:ratio=7:attack=10:release=650,lowpass=f=5500,equalizer=f=4200:t=q:w=1:g=-5[a1];[2:a]volume=0.36,highpass=f=350,lowpass=f=2900,equalizer=f=4800:t=q:w=1:g=-9[a2];[a0][a1][a2]amix=inputs=3:normalize=0,highpass=f=75,afftdn=nr=8:nf=-50,lowshelf=f=180:g=2,equalizer=f=3000:t=q:w=1:g=-2.5,equalizer=f=5200:t=q:w=1.2:g=-6,highshelf=f=7200:g=-9,lowpass=f=7800,acompressor=threshold=-27dB:ratio=2.2:attack=40:release=1000,alimiter=limit=0.38:level=false:attack=8:release=220'
API_SS, KRETEK_SS, HUJAN_SS = 3.5, 9.5, 14.0
def audio_inputs():
    return ["-ss", str(API_SS), "-t", "62", "-i", "suara-api-utama.mp3",
            "-stream_loop", "-1", "-ss", str(KRETEK_SS), "-t", "62", "-i", "suara-kretek.mp3",
            "-stream_loop", "-1", "-ss", str(HUJAN_SS), "-t", "62", "-i", "suara-hujan-lembut.mp3"]
def run(args):
    return subprocess.run(args, capture_output=True, text=True)
r = run(["ffmpeg", "-hide_banner"] + audio_inputs() +
        ["-filter_complex", CHAIN + ",loudnorm=I=-23:TP=-5.5:LRA=5:print_format=json[a]",
         "-map", "[a]", "-f", "null", "-"])
m = re.search(r"\{\s*\"input_i\".*?\}", r.stderr, re.S)
if not m:
    sys.exit("STOP: ukur loudnorm pass1 gagal\n" + r.stderr[-800:])
meas = json.loads(m.group(0)); print("QC ukur pass1", meas, flush=True)
ln = (f"loudnorm=I=-23:TP=-5.5:LRA=5:measured_I={meas['input_i']}:measured_TP={meas['input_tp']}"
      f":measured_LRA={meas['input_lra']}:measured_thresh={meas['input_thresh']}"
      f":offset={meas['target_offset']}:linear=true")
subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y"] + audio_inputs() +
               ["-filter_complex",
                CHAIN + f",{ln},alimiter=limit=0.48:level=false:attack=5:release=150,"
                        "aresample=48000,atrim=0:60,afade=t=in:d=0.3,afade=t=out:st=59.7:d=0.3[a]",
                "-map", "[a]", "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "suara-hari2.m4a"], check=True)

out = "asmr-live-hari2-DAPUR-KAYU-MALAM-NOMOVE-kretek-jarang-60dtk.mp4"
p = subprocess.Popen(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "rawvideo",
  "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-i", f"suara-hari2.m4a",
  "-t", str(DUR), "-c:v", "libx264", "-pix_fmt", "yuv420p", "-preset", "slow",
  "-tune", "stillimage", "-g", "50", "-keyint_min", "50", "-sc_threshold", "0",
  "-b:v", "3000k", "-maxrate", "3000k", "-bufsize", "6000k",
  "-c:a", "copy", "-movflags", "+faststart", out], stdin=subprocess.PIPE)

QC = {'frame_v': (0, 350, 300, 322), 'frame_h': (196, 212, 44, 140), 'glass': (60, 190, 46, 130), 'bg': (70, 190, 560, 770), 'floor': (688, 716, 300, 520), 'fire': (372, 496, 840, 1028), 'dog': (527, 603, 545, 705), 'cat': (612, 672, 805, 945), 'dog_peak': 29, 'dog_valley': 86}
qc_frames = {}
want = (0, 1, QC["dog_peak"], QC["dog_valley"], FPS * 10 - 1, FPS * 10, FPS * 30, FPS * DUR - 1)
for i in range(FPS * DUR):
    fr = compose(i)
    if i in want:
        qc_frames[i] = fr.astype(np.float32)
        Image.fromarray(fr).save(f"qc-hari2-{i}.jpg", quality=90)
    p.stdin.write(fr.tobytes())
p.stdin.close(); rc = p.wait()
assert rc == 0 and os.path.getsize(out) > 1000000, f"render gagal rc={rc}"

def diff(a, b, box):
    y0, y1, x0, x1 = box
    return float(np.abs(a[y0:y1, x0:x1] - b[y0:y1, x0:x1]).mean())
a, b = qc_frames[0], qc_frames[FPS * 30]
print("QC bingkai-vertikal diff (harap ~0)", diff(a, b, QC["frame_v"]))
print("QC bingkai-horizontal diff (harap ~0)", diff(a, b, QC["frame_h"]))
print("QC presipitasi-kaca diff vs30dtk (harap >0)", diff(a, b, QC["glass"]))
print("QC presipitasi antar-frame (harap >0 kecil)", diff(qc_frames[0], qc_frames[1], QC["glass"]))
print("QC latar diff (harap ~0)", diff(a, b, QC["bg"]))
print("QC api batas-loop antar-frame", diff(qc_frames[FPS * 10 - 1], qc_frames[FPS * 10], QC["fire"]))
print("QC api seam60-0", diff(qc_frames[FPS * DUR - 1], qc_frames[0], QC["fire"]))
print("QC lantai-karpet diff (harap ~0)", diff(a, b, QC["floor"]))
print("QC perut-anjing puncak-lembah diff (harap jelas >0)",
      diff(qc_frames[QC["dog_peak"]], qc_frames[QC["dog_valley"]], QC["dog"]))
print("QC perut-kucing vs30dtk diff (harap >0)", diff(a, b, QC["cat"]))
r = run(["ffmpeg", "-hide_banner", "-i", out, "-vn", "-af", "loudnorm=print_format=json", "-f", "null", "-"])
print("QC final loudnorm", re.search(r"\{\s*\"input_i\".*?\}", r.stderr, re.S).group(0))
for name, f in [("kretek-1-4k", "highpass=f=1000,lowpass=f=4000"),
                ("desis-8-12k", "highpass=f=8000,lowpass=f=12000")]:
    r = run(["ffmpeg", "-hide_banner", "-i", out, "-vn", "-af", f + ",volumedetect", "-f", "null", "-"])
    print("QC", name, re.findall(r"(?:mean|max)_volume: [-\d.]+ dB", r.stderr))
r = run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
         "stream=width,height,r_frame_rate,codec_name", "-of", "csv", out])
print("QC stream", r.stdout.strip())
print(out, os.path.getsize(out), "fire locked", FX, FY, FW, FH)
