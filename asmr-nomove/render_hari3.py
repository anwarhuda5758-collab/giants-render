# ShadowLull live hari3 rumah-batu-malam - resep v6 PERBAIKAN TIM4 (2026-12-15):
# kucing diperkecil 0,68x (panjang +-62% anjing, skala benar) + isi ulang karpet/lantai
# bekasnya, salju acak bervariasi anti-pola, interior perapian gelap ke tepi,
# periode napas membagi 60, fase api beda hari lain (anti-berulang).
# Api NO MOVE plate beku + lidah api normal; presipitasi hanya di kaca (mask keras);
# perut anjing+kucing hidup (mask torso); subscribe+lonceng pojok kanan berkedip lembut.
# Encode: 1280x720 25fps 60dtk, GOP 50 (keyframe tepat 2 dtk), 3000k/max3000k/buf6000k, AAC48k.
# Suara racikan beda dari hari1 (offset segmen/gate/level hujan/EQ/mastering di CHAIN bawah).
import base64, json, math, os, random, re, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

D = os.path.dirname(os.path.abspath(__file__)); os.chdir(D)
for f in ["base-hari3.jpg.b64","api-asli.mp4.b64","suara-api-utama.mp3.b64","suara-kretek.mp3.b64","suara-hujan-lembut.mp3.b64"]:
    if os.path.exists(f):
        open(f[:-4], "wb").write(base64.b64decode(open(f).read()))
for need in ["base-hari3.jpg", "api-asli.mp4", "suara-api-utama.mp3", "suara-kretek.mp3", "suara-hujan-lembut.mp3"]:
    if not os.path.exists(need):
        sys.exit(f"STOP: {need} hilang, tidak render buta.")

FPS, DUR, W, H = 25, 60, 1280, 720
base = Image.open("base-hari3.jpg").convert("RGB").resize((W, H), Image.LANCZOS)
base_np = np.asarray(base, dtype=np.float32)
# Base sudah malam, tanpa grade malam.
# Glow hangat STATIS di sekitar perapian (plate, tidak bergerak).
_gy, _gx = np.mgrid[0:H, 0:W].astype(np.float32)
(_gcx, _gcy), _gr, _gcol = ((355, 420), 430, (20, 9, 2))
_fall = np.exp(-(((_gx - _gcx) / _gr) ** 2 + ((_gy - _gcy) / (_gr * 0.8)) ** 2))[:, :, None]
base_np = np.clip(base_np + _fall * np.array(_gcol, dtype=np.float32), 0, 255)

# KUCING SKALA BENAR: base kucing sebesar anjing -> perkecil 0,68x menempel lantai
# dekat anjing, bekasnya diisi klon karpet (bawah) + lantai gelap (atas), semua statis.
_img = Image.fromarray(np.clip(base_np, 0, 255).astype(np.uint8))
_CBOX = (688, 518, 1178, 652)
_cat = _img.crop(_CBOX)
_cmask = Image.new("L", _cat.size, 0)
ImageDraw.Draw(_cmask).polygon([(8, 64), (42, 30), (128, 11), (300, 6), (418, 17), (460, 40),
    (488, 76), (472, 106), (402, 126), (300, 133), (170, 131), (58, 121), (16, 96)], fill=255)
_cmask = _cmask.filter(ImageFilter.GaussianBlur(2))
# Isi bekas kucing: tekstur karpet bersih kanan-bawah di-tile cermin + gradasi
# gelap/blur ke atas (jauh), mask feather lebar agar tepi menyatu lantai/karpet.
_patch = _img.crop((820, 652, 1280, 720)).resize((540, 74), Image.LANCZOS)
_fill = Image.new("RGB", (540, 165))
_fill.paste(_patch, (0, 91)); _fill.paste(_patch.transpose(Image.FLIP_TOP_BOTTOM), (0, 17))
_fill.paste(_patch, (0, -57))
_fa = np.asarray(_fill, dtype=np.float32)
_fa *= np.linspace(0.20, 1.02, 165, dtype=np.float32)[:, None, None]
_gy2, _gx2 = np.mgrid[0:165, 0:540].astype(np.float32)
_fa *= (1 - 0.30 * np.clip((_gx2 - 320) / 220, 0, 1) * np.clip((95 - _gy2) / 95, 0, 1))[:, :, None]
_blur = np.asarray(Image.fromarray(np.clip(_fa, 0, 255).astype(np.uint8)).filter(
    ImageFilter.GaussianBlur(3.5)), dtype=np.float32)
_w = np.clip((110 - _gy2) / 110, 0, 1)[:, :, None] * 0.75
_fa = _fa * (1 - _w) + _blur * _w
_mfull = Image.new("L", (W, H), 0)
ImageDraw.Draw(_mfull).polygon([(x + _CBOX[0], y + _CBOX[1]) for x, y in
    [(2, 66), (36, 26), (128, 6), (300, 2), (424, 13), (466, 38), (492, 76),
     (478, 110), (408, 132), (300, 138), (170, 136), (52, 126), (10, 98)]], fill=255)
_mreg = _mfull.crop((660, 500, 1200, 665)).filter(ImageFilter.GaussianBlur(7))
_ma = np.clip(np.asarray(_mreg, dtype=np.float32) / 255 * 1.7, 0, 1)[:, :, None]
_reg = np.asarray(_img.crop((660, 500, 1200, 665)), dtype=np.float32)
_reg = _reg * (1 - _ma) + _fa * _ma
_img.paste(Image.fromarray(np.clip(_reg, 0, 255).astype(np.uint8)), (660, 500))
_CSC = 0.68
_cat_s = _cat.resize((round(_cat.width * _CSC), round(_cat.height * _CSC)), Image.LANCZOS)
_cmask_s = _cmask.resize(_cat_s.size, Image.LANCZOS)
_CPOS = (_CBOX[0], _CBOX[3] - _cat_s.height)
_sh = Image.new("L", (W, H), 0)
ImageDraw.Draw(_sh).ellipse([_CPOS[0] + 18, _CBOX[3] - 16, _CPOS[0] + _cat_s.width - 8, _CBOX[3] + 8], fill=110)
_sh_a = np.asarray(_sh.filter(ImageFilter.GaussianBlur(7)), dtype=np.float32)[:, :, None] / 255.0
base_np = np.clip(np.asarray(_img, dtype=np.float32) * (1 - 0.45 * _sh_a), 0, 255)
_img = Image.fromarray(base_np.astype(np.uint8))
_img.paste(_cat_s, _CPOS, _cmask_s)
base_np = np.asarray(_img, dtype=np.float32)
print("QC skala kucing/anjing panjang", round(_cat_s.width / 580, 2), "kucing_px", _cat_s.width)
# ================= API NO MOVE, mask lengkung lubang perapian terukur =================
FX, FY, FW, FH = (182, 262, 348, 276)
subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", "api-asli.mp4",
  "-vf", f"setpts=1.062*PTS,crop=540:430:300:212,scale={FW}:{FH},fps={FPS}",
  "-frames:v", "300", "-c:v", "rawvideo", "-pix_fmt", "rgb24", "-f", "rawvideo", "api.raw"], check=True)
raw = np.fromfile("api.raw", dtype=np.uint8)
n = len(raw) // (FW * FH * 3); raw = raw[:n * FW * FH * 3].reshape(n, FH, FW, 3)
assert n >= 300, f"frame api kurang: {n}"
raw = raw[:300].astype(np.float32)

def grade(a):
    lum = a.mean(axis=2, keepdims=True)
    a = lum + (a - lum) * 0.7
    return a * np.array([0.55, 0.44, 0.36], dtype=np.float32)

plate = grade(np.percentile(raw[::3], 15, axis=0))  # kayu/bara/interior BEKU
raw = raw * np.array([0.90, 0.80, 0.68], dtype=np.float32)  # anti clipping putih
yy, xx = np.mgrid[0:FH, 0:FW].astype(np.float32)
shadow = (0.45 + 0.55 * np.exp(-(((xx - FW * 0.52) / (FW * 0.42)) ** 2
                                 + ((yy - FH * 0.62) / (FH * 0.55)) ** 2)))[:, :, None]
plate = plate * shadow
_edge = 0.24 + 0.76 * np.exp(-(((xx - FW * 0.44) / (FW * 0.48)) ** 2 + ((yy - FH * 0.58) / (FH * 0.62)) ** 2))
plate = plate * _edge[:, :, None]  # dinding bata dalam gelap gradasi, bukan persegi terang
mask_img = Image.new("L", (FW, FH), 0)
ImageDraw.Draw(mask_img).polygon([(14, 120), (30, 72), (70, 38), (130, 16), (190, 8), (250, 16), (305, 42), (334, 80), (340, 268), (10, 268)], fill=255)
mask = np.asarray(mask_img.filter(ImageFilter.GaussianBlur(2)), dtype=np.float32) / 255.0
mask = mask[:, :, None]

LOOP, XF, FIRE_OFF = 250, 50, 83  # fase api beda hari lain  # loop 10 dtk, crossfade 2 dtk, seam kontinu
def fire_frame(i):
    j = (i + FIRE_OFF) % LOOP
    if j < LOOP - XF:
        src = raw[j + XF]
    else:
        a = (j - (LOOP - XF) + 1) / (XF + 1)
        src = raw[j + XF] * (1 - a) + raw[j - (LOOP - XF)] * a
    src = src * shadow
    lum = src.max(axis=2, keepdims=True)
    alpha = np.clip((lum - 75) / 115, 0, 1) ** 1.15  # hanya lidah api hidup
    return plate * (1 - alpha) + src * alpha

# ================= PRESIPITASI: jendela DIAM, hanya di kaca (mask keras) =================
panes = [[(952, 398), (954, 300), (960, 240), (984, 200), (1020, 180), (1062, 178), (1094, 198), (1112, 240), (1114, 398)]]
precip_mask = Image.new("L", (W, H), 0)
_rd = ImageDraw.Draw(precip_mask)
for poly in panes:
    _rd.polygon(poly, fill=255)
precip_mask_np = np.asarray(precip_mask) > 0  # tanpa blur = nol bocor ke bingkai


# Salju di kaca ACAK (anti-pola): ukuran/terang/kecepatan/goyang bervariasi, blur
# kedalaman, periode membagi 60 dtk. Mask keras lengkung kaca: nol bocor bingkai.
rng = random.Random(20261216)
flakes = []
for _ in range(120):
    poly = rng.choice(panes)
    xs = [p[0] for p in poly]; ys = [p[1] for p in poly]
    top, bot = min(ys), max(ys); span = (bot - top) + 24
    flakes.append(dict(x=rng.uniform(min(xs), max(xs)), y0=rng.uniform(top, bot),
                       top=top, span=span, vy=rng.randint(5, 13) * span / 60.0,
                       r=rng.choice([0.7, 0.9, 1.1, 1.4, 1.8, 2.3, 3.0]),
                       al=rng.randint(18, 68), sway=rng.uniform(2, 9),
                       per=60.0 / rng.randint(6, 14), ph=rng.uniform(0, 6.283)))

def draw_precip(frame_np, t):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for f in flakes:
        y = f["top"] - 12 + ((f["y0"] - f["top"] + 12 + f["vy"] * t) % f["span"])
        x = f["x"] + f["sway"] * math.sin(2 * math.pi * t / f["per"] + f["ph"])
        r = f["r"]
        d.ellipse([x - r, y - r, x + r, y + r], fill=(235, 242, 252, f["al"]))
    layer = layer.filter(ImageFilter.GaussianBlur(0.8))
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

DOG = (440, 592, 150, 48, 6.0, 60/13, 0.4)  # cx, cy, rx, ry, amp_px, periode_dtk, fase
CAT = (812, 605, 82, 30, 3.2, 60/17, 2.1)  # torso kucing hasil perkecil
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
        Image.fromarray(_q[i].astype(np.uint8)).save(f"still-hari3-{i}.jpg", quality=92)
    print("QC bingkai diff 0vs750 (harus 0,0)", float(np.abs(_q[0][200:400, 884:940] - _q[750][200:400, 884:940]).mean()))
    print("QC latar diff 0vs750 (harus 0,0)", float(np.abs(_q[0][50:210, 680:900] - _q[750][50:210, 680:900]).mean()))
    print("QC kaca antar-frame (harus >0 kecil)", float(np.abs(_q[0][190:390, 962:1106] - _q[1][190:390, 962:1106]).mean()))
    print("still ok"); sys.exit(0)

# ================= SUARA racikan hari3 (beda hari1: offset/gate/hujan/EQ) =================
# Kretek jarang-jarang super lembut (gate), hujan sedikit super lembut DI BAWAH kretek,
# desis dibuang (lowpass+EQ+highshelf), mastering alat kita: afftdn+kompresor+limiter+loudnorm 2-pass.
CHAIN = '[0:a]volume=0.88,lowpass=f=8000,equalizer=f=300:t=q:w=1:g=0.5[a0];[1:a]volume=0.032,agate=threshold=0.12:ratio=5:attack=15:release=420,lowpass=f=6500,equalizer=f=4800:t=q:w=1:g=-3[a1];[2:a]volume=0.46,highpass=f=250,lowpass=f=2600,equalizer=f=4500:t=q:w=1:g=-10[a2];[a0][a1][a2]amix=inputs=3:normalize=0,highpass=f=65,afftdn=nr=10:nf=-46,lowshelf=f=220:g=1,equalizer=f=3400:t=q:w=1:g=-1.5,equalizer=f=5800:t=q:w=1.2:g=-4,highshelf=f=7800:g=-7,lowpass=f=8500,acompressor=threshold=-29dB:ratio=1.8:attack=30:release=800,alimiter=limit=0.42:level=false:attack=8:release=180'
API_SS, KRETEK_SS, HUJAN_SS = 6.5, 21.5, 31.0
def audio_inputs():
    return ["-ss", str(API_SS), "-t", "62", "-i", "suara-api-utama.mp3",
            "-stream_loop", "-1", "-ss", str(KRETEK_SS), "-t", "62", "-i", "suara-kretek.mp3",
            "-stream_loop", "-1", "-ss", str(HUJAN_SS), "-t", "62", "-i", "suara-hujan-lembut.mp3"]
def run(args):
    return subprocess.run(args, capture_output=True, text=True)
r = run(["ffmpeg", "-hide_banner"] + audio_inputs() +
        ["-filter_complex", CHAIN + ",loudnorm=I=-22:TP=-5:LRA=5:print_format=json[a]",
         "-map", "[a]", "-f", "null", "-"])
m = re.search(r"\{\s*\"input_i\".*?\}", r.stderr, re.S)
if not m:
    sys.exit("STOP: ukur loudnorm pass1 gagal\n" + r.stderr[-800:])
meas = json.loads(m.group(0)); print("QC ukur pass1", meas, flush=True)
ln = (f"loudnorm=I=-22:TP=-5:LRA=5:measured_I={meas['input_i']}:measured_TP={meas['input_tp']}"
      f":measured_LRA={meas['input_lra']}:measured_thresh={meas['input_thresh']}"
      f":offset={meas['target_offset']}:linear=true")
subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y"] + audio_inputs() +
               ["-filter_complex",
                CHAIN + f",{ln},alimiter=limit=0.52:level=false:attack=5:release=150,"
                        "aresample=48000,atrim=0:60,afade=t=in:d=0.3,afade=t=out:st=59.7:d=0.3[a]",
                "-map", "[a]", "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "suara-hari3.m4a"], check=True)

out = "asmr-live-hari3-RUMAH-BATU-MALAM-NOMOVE-kretek-jarang-60dtk.mp4"
p = subprocess.Popen(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "rawvideo",
  "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-i", f"suara-hari3.m4a",
  "-t", str(DUR), "-c:v", "libx264", "-pix_fmt", "yuv420p", "-preset", "slow",
  "-tune", "stillimage", "-g", "50", "-keyint_min", "50", "-sc_threshold", "0",
  "-b:v", "3000k", "-maxrate", "3000k", "-bufsize", "6000k",
  "-c:a", "copy", "-movflags", "+faststart", out], stdin=subprocess.PIPE)

QC = {'frame_v': (200, 400, 884, 940), 'frame_h': (404, 424, 940, 1130), 'glass': (190, 390, 962, 1106), 'bg': (50, 210, 680, 900), 'floor': (682, 716, 180, 600), 'fire': (262, 538, 182, 530), 'dog': (544, 640, 290, 590), 'cat': (575, 635, 730, 894), 'dog_peak': 32, 'dog_valley': 92}
qc_frames = {}
want = (0, 1, QC["dog_peak"], QC["dog_valley"], FPS * 10 - 1, FPS * 10, FPS * 30, FPS * DUR - 1)
for i in range(FPS * DUR):
    fr = compose(i)
    if i in want:
        qc_frames[i] = fr.astype(np.float32)
        Image.fromarray(fr).save(f"qc-hari3-{i}.jpg", quality=90)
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
