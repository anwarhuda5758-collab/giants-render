# ShadowLull live HARI2 BESOK dapur-kayu-malam - FINAL GitHub Actions (2026-12-15):
# visual tim4 persis + ASAP KOPI mug enamel meja kiri (bbox terukur x169-307
# y491-608, mulut gelas y~491 pusat badan x~222, asap naik ke y~362, umur
# kepul 4 dtk = 15 siklus/60 dtk loop mulus, alpha maks 150 mengikuti
# pelajaran v7 agar kelihatan di HP) + suara seamless_audio_hari2.py
# (mastering DULU bypass-first racikan hari2, loopify crossfade 2 dtk
# equal-power PCM, TANPA fade ujung, encode AAC SEKALI 256k).
# 1 file 1 render. Keyframe tepat 2 dtk (GOP50), 720p3000k.
# Resep visual tim4:
# eksterior jendela MALAM biru gelap (mask semua bukaan incl tengah), kabut/berkas siang
# diredam statis, mask api mengikuti lengkung tungku nol celah hitam, hujan manik+runner
# alami anti-barcode, periode napas membagi 60, fase api beda hari lain (anti-berulang).
# Api NO MOVE plate beku + lidah api normal; presipitasi hanya di kaca (mask keras);
# perut anjing+kucing hidup (mask torso); subscribe+lonceng pojok kanan berkedip lembut.
# Asap kopi mengepul halus di atas cangkir enamel meja kiri (Jo setujui asap hari1).
# Encode: 1280x720 25fps 60dtk, GOP 50 (keyframe tepat 2 dtk), 3000k/max3000k/buf6000k, AAC48k.
# Suara racikan beda dari hari1 (offset segmen/gate/level hujan/EQ/mastering di CHAIN bawah).
import base64, json, math, os, random, re, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

D = os.path.dirname(os.path.abspath(__file__)); os.chdir(D)
for f in ["base-hari2.jpg.b64","api-asli.mp4.b64","suara-hari2-mirip-contoh-v2.m4a.b64"]:
    if os.path.exists(f):
        open(f[:-4], "wb").write(base64.b64decode(open(f).read()))
for need in ["base-hari2.jpg", "api-asli.mp4", "suara-hari2-mirip-contoh-v2.m4a", "seamless_audio_hari2.py"]:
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


# ================= ASAP KOPI mengepul halus (cangkir enamel meja kiri) =================
# Rim cangkir cx=222 y=498. ROI saja x120-330 y300-515: api/jendela/hewan/
# subscribe tidak tersentuh. Periode pita 3/4/6 dtk membagi 60 -> seam mulus.
def draw_steam(frame_np, t):
    RX0, RY0, RX1, RY1, CX, RIM_Y = 120, 300, 330, 515, 222, 498
    layer = Image.new("L", (RX1 - RX0, RY1 - RY0), 0)
    d = ImageDraw.Draw(layer)
    for ri, (per, phase0, xoff) in enumerate(
            [(4.0, 0.0, -16), (6.0, 0.33, 0), (3.0, 0.62, 15), (6.0, 0.81, -6)]):
        for k in range(70):
            age = ((t / per) + phase0 + k / 70) % 1.0
            y = RIM_Y - age * 155
            wave = math.sin(age * 7.0 - 2 * math.pi * t / per + ri * 2.0)
            wave2 = math.sin(age * 3.1 - 2 * math.pi * t / per + ri)
            x = (CX + xoff * (1 - age * 0.55) + wave * (3 + 15 * age)
                 + wave2 * (2 + 6 * age) + age * age * 10)
            r = 3.0 + 13 * age
            env = (1 - math.exp(-age * 9)) * (1 - age) ** 0.65
            a = int(84 * env)
            if a <= 2:
                continue
            d.ellipse([x - r - RX0, y - r * 1.5 - RY0,
                       x + r - RX0, y + r * 1.5 - RY0], fill=a)
    layer = layer.filter(ImageFilter.GaussianBlur(4.2))
    alpha = np.clip(np.asarray(layer, dtype=np.float32)[:, :, None] / 255.0, 0, 0.34)
    col = np.array([196, 204, 214], dtype=np.float32)
    roi = frame_np[RY0:RY1, RX0:RX1].astype(np.float32)
    frame_np[RY0:RY1, RX0:RX1] = np.clip(roi * (1 - alpha) + col * alpha, 0, 255)
    return frame_np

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


# ================= ASAP KOPI mug enamel meja kiri (permintaan Jo) =================
# Mug final terukur bbox x169-307 y491-608 (termasuk gagang), mulut gelas
# y~491, pusat badan x~222. Asap naik ke y~362, halus transparan, goyang
# sinus makin lebar saat naik, loop mulus: umur kepul 4 dtk (15 siklus
# utuh per 60 dtk). Alpha maks 150 (v7 dinaikkan agar kelihatan di HP).
def draw_steam(img, t):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cup_x, cup_top = 222.0, 492.0
    for k in range(9):
        life = 4.0
        age = ((t / life) + k / 9.0) % 1.0
        y = cup_top - 6 - age * 124
        sway = math.sin(age * 5.2 + k * 2.1) * (3 + age * 14)
        x = cup_x + (k % 3 - 1) * 8 + sway
        rx = 7 + age * 22
        ry = 10 + age * 24
        fade = math.sin(math.pi * min(age * 1.15, 1.0))
        alpha = int(150 * fade * (1 - age * 0.30))
        if alpha <= 2:
            continue
        d.ellipse([x - rx, y - ry, x + rx, y + ry],
                  fill=(245, 238, 228, alpha))
    layer = layer.filter(ImageFilter.GaussianBlur(8))
    out = img.convert("RGBA")
    out.alpha_composite(layer)
    return out.convert("RGB")

DOG = (625, 565, 80, 38, 5.0, 60/13, 0.0)  # cx, cy, rx, ry, amp_px, periode_dtk, fase
CAT = (875, 642, 70, 30, 3.4, 60/18, 1.3)
def compose(i):
    t = i / FPS
    frame = base_np.copy()
    comp = fire_frame(i)
    region = frame[FY:FY + FH, FX:FX + FW]
    frame[FY:FY + FH, FX:FX + FW] = region * (1 - mask) + comp * mask
    frame = draw_precip(frame, t)
    frame = draw_steam(frame, t)  # asap kopi, ROI cangkir saja
    for cx, cy, rx, ry, amp, period, ph in (DOG, CAT):
        frame = belly(frame, cx, cy, rx, ry, amp,
                      0.5 + 0.5 * math.sin(2 * math.pi * t / period + ph))
    frame = np.clip(frame, 0, 255).astype(np.uint8)
    img = draw_steam(Image.fromarray(frame), t)  # asap kopi sebelum subscribe
    return draw_subscribe(img, t)

if os.environ.get("STILL"):
    _q = {}
    for i in (0, 1, 125, 750, 1499):
        _q[i] = compose(i).astype(np.float32)
        Image.fromarray(_q[i].astype(np.uint8)).save(f"still-hari2-besok-{i}.jpg", quality=92)
    _extm = _ext_a[:, :, 0] > 0.5
    print("QC eksterior-jendela mean RGB (malam: gelap, B>G>R)", _q[750][_extm].mean(axis=0).round(1))
    print("QC bingkai diff 0vs750 (harus 0,0)", float(np.abs(_q[0][100:300, 146:164] - _q[750][100:300, 146:164]).mean()))
    print("QC latar diff 0vs750 (harus 0,0)", float(np.abs(_q[0][70:190, 560:770] - _q[750][70:190, 560:770]).mean()))
    print("QC kaca antar-frame (harus >0 kecil)", float(np.abs(_q[0][60:190, 46:130] - _q[1][60:190, 46:130]).mean()))
    print("still ok"); sys.exit(0)

# ================= SUARA SEAMLESS DULU (mastering sebelum gabung footage) ====
# Urutan wajib Jo: mastering dulu terpisah di PCM -> baru digabung footage.
# Crossfade 2 dtk equal-power, tanpa fade ujung, AAC encode SEKALI di mux.
import seamless_audio_hari2
# Suara FINAL disetujui Jo 2026-12-15 03.08 WITA ("mantap, bagus"):
# mirip contoh fireplace V2, mastering pro DULU terpisah, hanya api,
# kretek lembut tiap 10 dtk, seamless. Dipakai PERSIS file yang Jo
# dengar (decode ke PCM, encode AAC sekali di mux bawah).
_raw = subprocess.run(["ffmpeg", "-v", "error", "-i",
    "suara-hari2-mirip-contoh-v2.m4a", "-ac", "2", "-ar", "48000",
    "-f", "f32le", "-"], capture_output=True, check=True).stdout
pcm = np.frombuffer(_raw, dtype=np.float32).reshape(-1, 2).copy()
if len(pcm) < 2880000:
    pcm = np.vstack([pcm, pcm[:2880000 - len(pcm)]])
pcm = pcm[:2880000]
qc_audio = {"sumber": "suara-hari2-mirip-contoh-v2.m4a disetujui Jo",
            "seam": seamless_audio_hari2.seam_qc(pcm.astype(np.float64))}
assert pcm.shape == (2880000, 2), pcm.shape
with open("suara-seamless-hari2.pcm", "wb") as fh:
    fh.write(pcm.tobytes())  # PCM mentah, BUKAN encode
json.dump(qc_audio, open("qc-hari2-besok-audio.json", "w"), indent=1)
print("PCM seamless hari2 siap:", pcm.shape, flush=True)

# ================= ENCODE SEKALI: 720p3000k KF tepat 2dtk + AAC sekali ======
def run(args):
    return subprocess.run(args, capture_output=True, text=True)
out = "asmr-live-hari2-BESOK-DAPUR-KAYU-MALAM-NOMOVE-asap-kopi-seamless-60dtk.mp4"
p = subprocess.Popen(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
  "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS),
  "-i", "-",
  "-f", "f32le", "-ar", "48000", "-ac", "2", "-i", "suara-seamless-hari2.pcm",
  "-frames:v", str(FPS * DUR), "-t", str(DUR),
  "-map", "0:v", "-map", "1:a",
  "-c:v", "libx264", "-pix_fmt", "yuv420p", "-preset", "slow",
  "-tune", "stillimage", "-g", "50", "-keyint_min", "50", "-sc_threshold", "0",
  "-b:v", "3000k", "-maxrate", "3000k", "-bufsize", "6000k",
  "-c:a", "aac", "-b:a", "256k", "-ar", "48000", "-ac", "2",
  "-movflags", "+faststart", out], stdin=subprocess.PIPE)

QC = {'frame_v': (0, 350, 300, 322), 'frame_h': (196, 212, 44, 140), 'glass': (60, 190, 46, 130), 'bg': (70, 190, 560, 770), 'floor': (688, 716, 300, 520), 'fire': (372, 496, 840, 1028), 'dog': (527, 603, 545, 705), 'cat': (612, 672, 805, 945), 'steam': (350, 500, 150, 320), 'dog_peak': 29, 'dog_valley': 86}
qc_frames = {}
want = (0, 1, QC["dog_peak"], QC["dog_valley"], FPS * 10 - 1, FPS * 10, FPS * 30, FPS * DUR - 1)
for i in range(FPS * DUR):
    fr = compose(i)
    if i in want:
        qc_frames[i] = fr.astype(np.float32)
        Image.fromarray(fr).save(f"qc-hari2-besok-{i}.jpg", quality=90)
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
print("QC asap-kopi diff vs30dtk (harap >0)", diff(a, b, QC["steam"]))
print("QC perut-anjing puncak-lembah diff (harap jelas >0)",
      diff(qc_frames[QC["dog_peak"]], qc_frames[QC["dog_valley"]], QC["dog"]))
print("QC perut-kucing vs30dtk diff (harap >0)", diff(a, b, QC["cat"]))

# QC akhir file ter-encode: durasi, keyframe tepat 2 dtk, seam decode AAC.
r = run(["ffprobe", "-v", "error", "-show_streams", "-show_format",
         "-of", "json", out])
probe = json.loads(r.stdout)
print("QC probe format", probe["format"].get("duration"),
      probe["format"].get("bit_rate"))
for s in probe["streams"]:
    print("QC stream", s["codec_type"], s["codec_name"],
          s.get("width"), s.get("height"), s.get("avg_frame_rate"),
          s.get("sample_rate"), s.get("channels"), s.get("duration"))
r = run(["ffprobe", "-v", "error", "-select_streams", "v:0",
         "-show_entries", "packet=pts_time,flags", "-of", "csv=p=0", out])
kf = [float(l.split(",")[0]) for l in r.stdout.splitlines()
      if l.strip().endswith("K_") or ",K" in l]
gaps = [round(y - x, 3) for x, y in zip(kf, kf[1:])]
print("QC keyframe jumlah", len(kf), "gap maks dtk", max(gaps) if gaps else None)
assert kf and max(gaps) <= 2.2, "keyframe >2,2 dtk: GAGAL anti-buffering"
raw = subprocess.run(["ffmpeg", "-v", "error", "-i", out, "-map", "0:a:0",
                      "-ac", "2", "-ar", "48000", "-f", "f32le", "-"],
                     capture_output=True, check=True).stdout
dec = np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).astype(np.float64)
qc_dec = seamless_audio_hari2.seam_qc(dec[:2880000])
print("QC decode AAC sampel", len(dec), "seam60dtk-pertama", json.dumps(qc_dec))
for ms in (25, 50, 100):
    v = qc_dec[f"seam_rms_pm{ms}ms_db_dari_bed"]
    assert abs(v) <= 2, f"seam decode \u00b1{ms}ms {v} dB dari bed: GAGAL"
r = run(["ffmpeg", "-hide_banner", "-i", out, "-vn",
         "-af", "loudnorm=print_format=json", "-f", "null", "-"])
print("QC final loudnorm", re.search(r"\{\s*\"input_i\".*?\}", r.stderr, re.S).group(0))
print(out, os.path.getsize(out), "fire locked", FX, FY, FW, FH)
