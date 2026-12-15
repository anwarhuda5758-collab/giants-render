import base64, json, math, os, random, re, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

# HARI 7 ShadowLull: Kabin Natal Hangat. Resep v6 NO MOVE.
# Base kabin-natal-bagus (AI, disclosure wajib): pohon Natal+lampu+kado
# kiri, jendela salju tengah, perapian batu kanan, anjing+kucing tidur
# mata tertutup. Dekor Natal beda nyata dari hari lain.
# Koordinat terukur grid 1280x720: kaca panes x292-348/372-460/484-584
# y12-494, mullion x348-372 & 460-484 DIAM; mulut perapian x845-1140
# y290-500 -> tile api FX854 FY288 FW282 FH212; anjing torso cx540 cy578
# rx92 ry40, kucing cx810 cy594 rx66 ry32; pohon x5-275, mug x912-972.
# Api footage asli Mixkit 2707 crop interior 500:375:335:250, plate beku
# + lidah api hidup, fase loop digeser +125 frame dari Hari 6.
# Salju HANYA di kaca (mask keras panes, nol bocor ke kayu/mullion),
# kecepatan periodik tepat 60dtk. Perut kembang-kempis sinus subpiksel.
D = os.path.dirname(os.path.abspath(__file__)); os.chdir(D)
for f in ["base-hari7.jpg.b64","api-asli.mp4.b64","suara-api-utama.mp3.b64","suara-kretek.mp3.b64","suara-hujan-lembut.mp3.b64"]:
    if os.path.exists(f):
        open(f[:-4], "wb").write(base64.b64decode(open(f).read()))
for need in ["base-hari7.jpg", "api-asli.mp4", "suara-api-utama.mp3", "suara-kretek.mp3", "suara-hujan-lembut.mp3"]:
    if not os.path.exists(need):
        sys.exit(f"STOP: {need} hilang, tidak render buta.")

FPS, DUR, W, H = 25, 60, 1280, 720
base = Image.open("base-hari7.jpg").convert("RGB").resize((W, H), Image.LANCZOS)
base_np = np.asarray(base, dtype=np.float32)

FX, FY, FW, FH = 854, 288, 282, 212
subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", "api-asli.mp4",
  "-vf", f"setpts=1.062*PTS,crop=500:375:335:250,scale={FW}:{FH}:flags=lanczos,fps={FPS}",
  "-frames:v", "300", "-c:v", "rawvideo", "-pix_fmt", "rgb24", "-f", "rawvideo", "api.raw"], check=True)
raw = np.fromfile("api.raw", dtype=np.uint8)
n = len(raw) // (FW * FH * 3); raw = raw[:n * FW * FH * 3].reshape(n, FH, FW, 3)
assert n >= 300, f"frame api kurang: {n}"
raw = raw[:300]  # uint8 hemat memori; konversi float per frame saja

def grade(a):
    lum = a.mean(axis=2, keepdims=True)
    a = lum + (a - lum) * 0.72
    return a * np.array([0.55, 0.44, 0.37], dtype=np.float32)  # gelap menyatu kabin malam

def warp_frame(j):  # counter zoom-in kamera sumber ~16%/11,3dtk = NO MOVE
    s_ = 1.0 + 0.16 * (j / 299.0); cx, cy = FW * 0.50, FH * 0.52
    img = Image.fromarray(raw[j]).transform((FW, FH), Image.AFFINE,
        (s_, 0, cx * (1 - s_), 0, s_, cy * (1 - s_)), resample=Image.BILINEAR)
    return np.asarray(img, dtype=np.float32)
_samples = np.stack([warp_frame(j) for j in range(0, 300, 3)])
plate = np.empty(raw.shape[1:], dtype=np.float32)
for _y in range(0, raw.shape[1], 90):
    plate[_y:_y+90] = np.percentile(_samples[:, _y:_y+90], 15, axis=0)
del _samples
plate = grade(plate)
yy, xx = np.mgrid[0:FH, 0:FW].astype(np.float32)
shadow = (0.45 + 0.55 * np.exp(-(((xx - FW * 0.52) / (FW * 0.42)) ** 2
                                 + ((yy - FH * 0.62) / (FH * 0.55)) ** 2)))[:, :, None]
plate = plate * shadow
mask_img = Image.new("L", (FW, FH), 0)
ImageDraw.Draw(mask_img).polygon(
    [(16, 20), (46, 8), (140, 6), (236, 8), (266, 20), (268, 198), (14, 198)], fill=255)
mask = (np.asarray(mask_img.filter(ImageFilter.GaussianBlur(5)), dtype=np.float32) / 255.0)[:, :, None]

LOOP, XF = 250, 50
def fire_frame(i):
    j = (i + 125) % LOOP  # fase beda dari Hari 6
    if j < LOOP - XF:
        src = warp_frame(j + XF)
    else:
        a = (j - (LOOP - XF) + 1) / (XF + 1)
        src = warp_frame(j + XF) * (1 - a) + warp_frame(j - (LOOP - XF)) * a
    src = src * shadow * np.array([0.98, 0.88, 0.76], dtype=np.float32)
    lum = src.max(axis=2, keepdims=True)
    alpha = np.clip((lum - 70) / 120.0, 0, 1) ** 1.15
    return plate * (1 - alpha) + src * alpha

# Salju hanya di kaca: 3 panes keras, mullion/kayu diam mutlak.
PANES = [(292, 348, 12, 494), (372, 460, 12, 494), (484, 584, 12, 494)]
snow_mask = np.zeros((H, W), dtype=bool)
for x0, x1, y0, y1 in PANES:
    snow_mask[y0:y1, x0:x1] = True
rng = random.Random(20261225)
flakes = []
for _ in range(340):
    x0, x1, y0, y1 = rng.choice(PANES)
    span = (y1 - y0) + 28
    flakes.append([rng.uniform(x0, x1), rng.uniform(y0, y1),
                   span / 60.0 * rng.randint(7, 15),  # 60-127px/dtk, periodik 60dtk
                   rng.uniform(0.9, 2.2), rng.randint(45, 105), rng.uniform(0, 6.28), (x0, x1, y0, y1)])
def draw_snow(frame_np, t):
    layer = Image.new("L", (W, H), 0); d = ImageDraw.Draw(layer)
    for x, y0, sp, r, al, ph, (px0, px1, py0, py1) in flakes:
        span = (py1 - py0) + 28
        y = py0 - 14 + ((y0 - py0 + sp * t) % span)
        xx_ = x + 4 * math.sin(2 * math.pi * t / 10.0 + ph)
        if px0 + 2 < xx_ < px1 - 2:
            d.ellipse([xx_ - r, y - r, xx_ + r, y + r], fill=al)
    la = np.asarray(layer.filter(ImageFilter.GaussianBlur(0.7)), dtype=np.float32) / 255.0
    alpha = (la * snow_mask)[:, :, None]  # clip keras sesudah blur = nol bocor
    return frame_np * (1 - alpha) + np.array([205, 224, 245], dtype=np.float32) * alpha

# Kerlip lampu pohon sangat lembut (piksel hangat terang x<285 saja).
_tree = base_np[:, :285]
_warm = np.clip((_tree[:, :, 0] - 130) / 110, 0, 1) * np.clip((_tree[:, :, 0] - _tree[:, :, 2] - 45) / 90, 0, 1)
TREE = np.zeros((H, W), dtype=np.float32)
TREE[:, :285] = np.asarray(Image.fromarray((_warm * 255).astype(np.uint8)).filter(
    ImageFilter.GaussianBlur(2)), dtype=np.float32) / 255.0

def belly(frame_np, cx, cy, rx, ry, amp_px, phase):
    x0, x1, y0, y1 = int(cx - rx), int(cx + rx), int(cy - ry), int(cy + ry)
    reg = frame_np[y0:y1, x0:x1]; h, w = reg.shape[:2]
    gy, gx = np.mgrid[0:h, 0:w].astype(np.float32)
    weight = np.clip(1 - (((gx - w / 2) / (w / 2)) ** 2 + ((gy - h / 2) / (h / 2)) ** 2), 0, 1) ** 1.5
    src_y = np.clip(gy - amp_px * phase * weight, 0, h - 1.001)
    yi = src_y.astype(np.int32); frac = (src_y - yi)[:, :, None]
    frame_np[y0:y1, x0:x1] = (reg[yi, np.arange(w)[None, :]] * (1 - frac)
                              + reg[yi + 1, np.arange(w)[None, :]] * frac)
    return frame_np

try:
    FONT_SUB = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 17)
except Exception:
    FONT_SUB = ImageFont.load_default()
def draw_subscribe(img, t):
    alpha = int(255 * (0.75 + 0.20 * math.sin(2 * math.pi * t / 3.0)))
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
    base_rgba = img.convert("RGBA"); base_rgba.alpha_composite(layer)
    return np.asarray(base_rgba.convert("RGB"))

def compose(i):
    t = i / FPS
    frame = base_np.copy()
    comp = fire_frame(i)
    region = frame[FY:FY + FH, FX:FX + FW]
    frame[FY:FY + FH, FX:FX + FW] = region * (1 - mask) + comp * mask
    frame = draw_snow(frame, t)
    twk = 0.5 + 0.5 * math.sin(2 * math.pi * t / 6.0)  # kerlip pelan 6dtk
    frame += (TREE * (4 + 9 * twk))[:, :, None] * np.array([1.0, 0.72, 0.38], dtype=np.float32)
    frame = belly(frame, 540, 578, 92, 40, 5.0, 0.5 + 0.5 * math.sin(2 * math.pi * t / 5.0))
    frame = belly(frame, 810, 594, 66, 32, 3.4, 0.5 + 0.5 * math.sin(2 * math.pi * t / (10 / 3) + 1.9))
    return draw_subscribe(Image.fromarray(np.clip(frame, 0, 255).astype(np.uint8)), t)

def diff(a, b, box):
    y0, y1, x0, x1 = box
    return float(np.abs(a[y0:y1, x0:x1].astype(np.float32) - b[y0:y1, x0:x1].astype(np.float32)).mean())
def qc(q):
    a, b = q[0], q[FPS * 30]
    print("QC mullion diff vs30dtk (harus 0)", diff(a, b, (20, 490, 350, 370)))
    print("QC mullion2 diff vs30dtk (harus 0)", diff(a, b, (20, 490, 462, 482)))
    print("QC dinding-kayu diff vs30dtk (harus 0)", diff(a, b, (20, 240, 620, 780)))
    print("QC salju-kaca diff vs30dtk (hidup>0)", diff(a, b, (20, 490, 484, 584)))
    print("QC salju antar-frame", diff(q[0], q[1], (20, 490, 484, 584)))
    print("QC api antar-frame (hidup>0)", diff(q[0], q[1], (300, 490, 880, 1110)))
    print("QC api seam60-0", diff(q[FPS * DUR - 1], q[0], (300, 490, 880, 1110)))
    print("QC perut-anjing puncak(f31)-lembah(f93) diff", diff(q[31], q[93], (538, 618, 448, 632)))
    print("QC perut-kucing puncak(f79)-lembah(f121) diff", diff(q[79], q[121], (562, 626, 744, 876)))
    print("QC pohon-kerlip f0-f37 diff (kecil>0)", diff(q[0], q[37], (80, 560, 10, 275)))
    print("QC karpet diff vs30dtk", diff(a, b, (650, 700, 300, 700)))

if os.environ.get("STILL"):
    q = {}
    for i in (0, 1, 31, 37, 79, 93, 121, 750, 1499):
        q[i] = compose(i); Image.fromarray(q[i]).save(f"still-hari7-{i}.jpg", quality=92)
    qc(q); print("still ok"); sys.exit(0)

# ===== SUARA HARI 7 (mastering 2-pass, BEDA Hari 1 & Hari 6) =====
# Natal tenang: bed offset 128dtk vol0.78 LP6200 (jauh lembut), kretek
# offset 23dtk gate thr0.19 (paling jarang) vol0.03 LP4800 super lembut,
# hujan jauh samar vol0.26 HP350 LP2600 (di bawah Hari1 0.42, salju
# senyap). Tanpa jingle Natal (hak cipta + ganggu tidur). -23.5 LUFS.
CHAIN = ("[0:a]volume=0.78,lowpass=f=6200[a0];"
         "[1:a]volume=0.015,agate=threshold=0.19:ratio=6:attack=12:release=500,"
         "lowpass=f=4800,equalizer=f=4500:t=q:w=1:g=-7[a1];"
         "[2:a]volume=0.26,highpass=f=350,lowpass=f=2600,"
         "equalizer=f=5000:t=q:w=1:g=-9[a2];"
         "[a0][a1][a2]amix=inputs=3:normalize=0,"
         "highpass=f=70,afftdn=nr=9:nf=-48,lowshelf=f=200:g=1,"
         "equalizer=f=3200:t=q:w=1:g=-3,equalizer=f=5500:t=q:w=1.2:g=-2,"
         "highshelf=f=7500:g=-3,lowpass=f=10000,"
         "acompressor=threshold=-24dB:ratio=4:attack=5:release=700,"
         "alimiter=limit=0.25:level=false:attack=8:release=200")
INPUTS = ["-ss", "128", "-t", "62", "-i", "suara-api-utama.mp3",
          "-ss", "23", "-stream_loop", "-1", "-t", "62", "-i", "suara-kretek.mp3",
          "-ss", "31", "-stream_loop", "-1", "-t", "62", "-i", "suara-hujan-lembut.mp3"]
def run(args):
    return subprocess.run(args, capture_output=True, text=True)
r = run(["ffmpeg", "-hide_banner", *INPUTS,
         "-filter_complex", CHAIN + ",loudnorm=I=-23.5:TP=-5:LRA=5:print_format=json[a]",
         "-map", "[a]", "-f", "null", "-"])
m = re.search(r"\{\s*\"input_i\".*?\}", r.stderr, re.S)
if not m:
    sys.exit("STOP: ukur loudnorm pass1 gagal\n" + r.stderr[-800:])
meas = json.loads(m.group(0)); print("QC ukur pass1", meas, flush=True)
ln = (f"loudnorm=I=-23.5:TP=-5:LRA=5:measured_I={meas['input_i']}:measured_TP={meas['input_tp']}"
      f":measured_LRA={meas['input_lra']}:measured_thresh={meas['input_thresh']}"
      f":offset={meas['target_offset']}:linear=true")
subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", *INPUTS,
                "-filter_complex",
                CHAIN + f",{ln},alimiter=limit=0.25:level=false:attack=5:release=150,"
                        "aresample=48000,atrim=0:60,afade=t=in:d=0.3,afade=t=out:st=59.7:d=0.3[a]",
                "-map", "[a]", "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "suara-hari7.m4a"], check=True)

out = "asmr-live-hari7-kabin-natal-hangat-60dtk.mp4"
p = subprocess.Popen(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "rawvideo",
  "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-i", "suara-hari7.m4a",
  "-t", str(DUR), "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", "-preset", "medium",
  "-tune", "stillimage", "-g", "50", "-keyint_min", "50", "-sc_threshold", "0",
  "-b:v", "3000k", "-maxrate", "3000k", "-bufsize", "6000k",
  "-c:a", "copy", "-movflags", "+faststart", out], stdin=subprocess.PIPE)
q = {}
for i in range(FPS * DUR):
    fr = compose(i)
    if i in (0, 1, 31, 37, 79, 93, 121, FPS * 30, FPS * DUR - 1):
        q[i] = fr; Image.fromarray(fr).save(f"qc-hari7-{i}.jpg", quality=90)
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
print(r.stdout); print(out, os.path.getsize(out), "fire locked", FX, FY, FW, FH)
