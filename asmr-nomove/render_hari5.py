# ShadowLull live7 HARI5 Kabin hujan deras di kaca - resep v6 NO MOVE, koordinat terukur base ini.
# Api: plate beku (persentil gelap) + hanya lidah api hidup, posisi terkunci.
# Hujan deras hanya di kaca (mask keras), jendela diam.
# Perut anjing+kucing: warp mask torso saja. Subscribe merah+lonceng pojok kanan.
# 1280x720 25fps 60dtk, keyframe tepat 2dtk (GOP50), video 3000k, AAC 48k.
# Suara racikan BEDA dari hari1 v6 dan hari sebelah: offset/gate/level/EQ di bawah.
# Mastering sebelum live: loudnorm 2-pass + limiter + anti-desis (desis dibuang).
import base64, json, math, os, random, re, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

D = os.path.dirname(os.path.abspath(__file__)); os.chdir(D)
# Hanya decode b64 milik hari ini + aset repo yang belum ter-decode.
# JANGAN decode base.jpg.b64 (itu base hari1 perpustakaan, terkunci).
for f in ["base-hari5.jpg.b64"]:
    if os.path.exists(f):
        open(f[:-4], "wb").write(base64.b64decode(open(f).read()))
for f in ["api-asli.mp4", "suara-api-utama.mp3", "suara-kretek.mp3", "suara-hujan-lembut.mp3"]:
    if not os.path.exists(f) and os.path.exists(f + ".b64"):
        open(f, "wb").write(base64.b64decode(open(f + ".b64").read()))
for need in ["base-hari5.jpg", "api-asli.mp4", "suara-api-utama.mp3",
             "suara-kretek.mp3", "suara-hujan-lembut.mp3"]:
    if not os.path.exists(need):
        sys.exit(f"STOP: {need} hilang, tidak render buta.")

FPS, DUR, W, H = 25, 60, 1280, 720
base = Image.open("base-hari5.jpg").convert("RGB").resize((W, H), Image.LANCZOS)
base_np = np.asarray(base, dtype=np.float32)

# ---- API NO MOVE: mulut perapian terukur x860-1134 y270-508 ----
FX, FY, FW, FH = 860, 270, 274, 238
subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", "api-asli.mp4",
  "-vf", f"setpts=1.062*PTS,crop=540:470:330:205,scale={FW}:{FH},fps={FPS}",
  "-frames:v", "300", "-c:v", "rawvideo", "-pix_fmt", "rgb24", "-f", "rawvideo", "api.raw"], check=True)
raw = np.fromfile("api.raw", dtype=np.uint8)
n = len(raw) // (FW * FH * 3); raw = raw[:n * FW * FH * 3].reshape(n, FH, FW, 3)
assert n >= 300, f"frame api kurang: {n}"
raw = raw[:300].astype(np.float32)

def grade(a):
    lum = a.mean(axis=2, keepdims=True)
    a = lum + (a - lum) * 0.72
    return a * np.array([0.62, 0.50, 0.42], dtype=np.float32)

plate = grade(np.percentile(raw[::3], 15, axis=0))  # kayu/bara/interior BEKU
raw = raw * np.array([0.98, 0.88, 0.76], dtype=np.float32)
yy, xx = np.mgrid[0:FH, 0:FW].astype(np.float32)
shadow = (0.45 + 0.55 * np.exp(-(((xx - FW * 0.52) / (FW * 0.42)) ** 2
                                 + ((yy - FH * 0.62) / (FH * 0.55)) ** 2)))[:, :, None]
plate = plate * shadow
mask_img = Image.new("L", (FW, FH), 0)
ImageDraw.Draw(mask_img).polygon([(16,10),(44,4),(214,4),(258,10),(266,60),(262,120),(268,180),(264,230),(12,230),(8,170),(14,110),(10,50)], fill=255)
mask = np.asarray(mask_img.filter(ImageFilter.GaussianBlur(2)), dtype=np.float32) / 255.0
mask = mask[:, :, None]

LOOP, XF = 250, 50  # loop api 10 dtk crossfade 2 dtk, membagi 60 = seam mulus
def fire_frame(i):
    j = i % LOOP
    if j < LOOP - XF:
        src = raw[j + XF]
    else:
        a = (j - (LOOP - XF) + 1) / (XF + 1)
        src = raw[j + XF] * (1 - a) + raw[j - (LOOP - XF)] * a
    src = src * shadow
    lum = src.max(axis=2, keepdims=True)
    alpha = np.clip((lum - 70) / 120.0, 0, 1) ** 1.15  # hanya lidah api hidup
    return plate * (1 - alpha) + src * alpha

# ---- KACA terukur (inset dari bingkai/mullion), mask KERAS nol bocor ----
panes = [[(289,8),(346,10),(346,494),(289,496)],[(362,12),(451,16),(451,492),(362,494)],[(491,26),(577,30),(577,489),(491,491)]]
glass_mask = Image.new("L", (W, H), 0)
gd = ImageDraw.Draw(glass_mask)
for poly in panes:
    gd.polygon(poly, fill=255)
glass_np = np.asarray(glass_mask) > 0


# Hujan DERAS hanya di kaca: garis jatuh cepat miring tipis, rapat.
# Kecepatan terkuantisasi per pane agar t=60 persis t=0 (seam loop mulus).
rng = random.Random(20261216)
drops = []
for _ in range(680):
    poly = rng.choice(panes)
    xs = [p[0] for p in poly]; ys = [p[1] for p in poly]
    top, bot = min(ys), max(ys)
    ln = rng.uniform(22, 54)
    span = (bot - top) + ln + 20
    nfall = rng.randint(70, 115)                 # -> +-620-1010 px/dtk
    drops.append(dict(x=rng.uniform(min(xs), max(xs)), y0=rng.uniform(top, bot),
                      top=top, span=span, vy=nfall * span / 60.0, ln=ln,
                      al=rng.randint(40, 102), wd=rng.choice([1, 1, 1, 2])))

def draw_particles(frame_np, t):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for f in drops:
        y = f["top"] - f["ln"] - 10 + ((f["y0"] - f["top"] + f["ln"] + 10
                                        + f["vy"] * t) % f["span"])
        d.line([f["x"], y, f["x"] - f["ln"] * 0.09, y + f["ln"]],
               fill=(188, 214, 240, f["al"]), width=f["wd"])
    la = np.asarray(layer, dtype=np.float32)
    alpha = (la[:, :, 3:4] / 255.0) * glass_np[:, :, None]
    return frame_np * (1 - alpha) + la[:, :, :3] * alpha


# ---- NAPAS PERUT mask torso saja, periode membagi 60 dtk (seam mulus) ----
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
    d.polygon([(cx - 7, cy + 5), (cx - 4, cy - 6), (cx + 4, cy - 6), (cx + 7, cy + 5)],
              fill=(60, 60, 60, alpha))
    d.ellipse([cx - 3, cy - 10, cx + 3, cy - 5], fill=(60, 60, 60, alpha))
    d.ellipse([cx - 3, cy + 6, cx + 3, cy + 11], fill=(60, 60, 60, alpha))
    out = img.convert("RGBA"); out.alpha_composite(layer)
    return np.asarray(out.convert("RGB"))

# torso terukur: anjing cx(538, 563), kucing cx(793, 591)
DOG_P, CAT_P = 60/12, 60/19
def compose(i):
    t = i / FPS
    frame = base_np.copy()
    comp = fire_frame(i)
    region = frame[FY:FY + FH, FX:FX + FW]
    frame[FY:FY + FH, FX:FX + FW] = region * (1 - mask) + comp * mask
    frame = draw_particles(frame, t)
    frame = belly(frame, 538, 563, 76, 33, 4.2,
                  0.5 + 0.5 * math.sin(2 * math.pi * t / DOG_P + 1.9))
    frame = belly(frame, 793, 591, 60, 29, 2.8,
                  0.5 + 0.5 * math.sin(2 * math.pi * t / CAT_P + 0.7))
    frame = np.clip(frame, 0, 255).astype(np.uint8)
    return draw_subscribe(Image.fromarray(frame), t)

def diff(a, b, box):
    y0, y1, x0, x1 = box
    return float(np.abs(a[y0:y1, x0:x1].astype(np.float32)
                        - b[y0:y1, x0:x1].astype(np.float32)).mean())

# frame puncak/lembah napas anjing dalam 10 dtk pertama
ph = [0.5 + 0.5 * math.sin(2 * math.pi * (i / FPS) / DOG_P + 1.9) for i in range(250)]
I_PEAK, I_TROUGH = int(np.argmax(ph)), int(np.argmin(ph))

def qc_print(q):
    a, b = q[0], q[FPS * 30]
    print("QC mullion-jendela diff (harus 0)", diff(a, b, (100, 400, 458, 484)))
    print("QC dinding-kayu diff (harus 0)", diff(a, b, (50, 400, 40, 230)))
    print("QC kaca partikel diff vs30dtk (harus >0)", diff(a, b, (60, 460, 300, 450)))
    print("QC kaca antar-frame (harus >0 kecil)", diff(q[0], q[1], (60, 460, 300, 450)))
    print("QC batu-perapian diff (harus 0)", diff(a, b, (520, 620, 1150, 1270)))
    print("QC api batas-loop antar-frame", diff(q[FPS * 10 - 1], q[FPS * 10],
                                                (FY + 10, FY + FH - 10, FX + 10, FX + FW - 10)))
    print("QC api seam60-0 (harus ~antar-frame)", diff(q[FPS * DUR - 1], q[0],
                                                      (FY + 10, FY + FH - 10, FX + 10, FX + FW - 10)))
    print("QC karpet diff (harus 0)", diff(a, b, (665, 712, 300, 600)))
    print("QC perut-anjing puncak-lembah diff (harus >0)",
          diff(q[I_PEAK], q[I_TROUGH], (563 - 33, 563 + 33,
                                        538 - 76, 538 + 76)))
    print("QC perut-kucing vs30dtk diff (harus >0)",
          diff(a, b, (591 - 29, 591 + 29,
                      793 - 60, 793 + 60)))

if os.environ.get("STILL"):
    idx = sorted({0, 1, I_PEAK, I_TROUGH, FPS * 10 - 1, FPS * 10, 750, 1499})
    q = {}
    for i in idx:
        q[i] = compose(i)
        Image.fromarray(q[i]).save(f"still-hari5-{i}.jpg", quality=92)
    qc_print(q)
    print("still ok hari5 peak/trough", I_PEAK, I_TROUGH); sys.exit(0)

# ---- SUARA racikan hari5 (beda hari1: offset api41/kretek22/hujan29, gate/level/EQ di CHAIN) ----
# Kretek jarang-jarang super lembut (gate ketat), hujan lembut CC0 dnlburnett sedikit super
# lembut DI BAWAH kretek, desis dibuang (lowpass + EQ tinggi turun).
CHAIN = (("[0:a]volume=0.88,lowpass=f=7200,lowshelf=f=220:g=0.8[a0];"
         "[1:a]volume=0.036,agate=threshold=0.16:ratio=7:attack=10:release=550,"
         "lowpass=f=5600,equalizer=f=4800:t=q:w=1:g=-4.5[a1];"
         "[2:a]volume=0.34,highpass=f=350,lowpass=f=2600,"
         "equalizer=f=5000:t=q:w=1:g=-10[a2];"
         "[a0][a1][a2]amix=inputs=3:normalize=0,"
         "highpass=f=75,afftdn=nr=10:nf=-46,lowshelf=f=210:g=1.8,"
         "equalizer=f=3400:t=q:w=1:g=-2.5,equalizer=f=5800:t=q:w=1.2:g=-6,"
         "highshelf=f=7600:g=-7,lowpass=f=8500,"
         "acompressor=threshold=-27dB:ratio=2:attack=30:release=800,"
         "alimiter=limit=0.4:level=false:attack=8:release=180"))
AUDIO_IN = ["-stream_loop", "-1", "-ss", "41", "-t", "62", "-i", "suara-api-utama.mp3",
            "-stream_loop", "-1", "-ss", "22", "-t", "62", "-i", "suara-kretek.mp3",
            "-stream_loop", "-1", "-ss", "29", "-t", "62", "-i", "suara-hujan-lembut.mp3"]
def run(args):
    return subprocess.run(args, capture_output=True, text=True)
r = run(["ffmpeg", "-hide_banner"] + AUDIO_IN +
        ["-filter_complex", CHAIN + ",loudnorm=I=-22:TP=-5:LRA=5:print_format=json[a]",
         "-map", "[a]", "-f", "null", "-"])
m = re.search(r"\{\s*\"input_i\".*?\}", r.stderr, re.S)
if not m:
    sys.exit("STOP: ukur loudnorm pass1 gagal\n" + r.stderr[-800:])
meas = json.loads(m.group(0)); print("QC ukur pass1", meas, flush=True)
ln = (f"loudnorm=I=-22:TP=-5:LRA=5:measured_I={meas['input_i']}"
      f":measured_TP={meas['input_tp']}:measured_LRA={meas['input_lra']}"
      f":measured_thresh={meas['input_thresh']}:offset={meas['target_offset']}:linear=true")
subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y"] + AUDIO_IN +
               ["-filter_complex",
                CHAIN + f",{ln},alimiter=limit=0.5:level=false:attack=5:release=150,"
                        "aresample=48000,atrim=0:60,afade=t=in:d=0.3,afade=t=out:st=59.7:d=0.3[a]",
                "-map", "[a]", "-c:a", "aac", "-b:a", "192k", "suara-hari5.m4a"], check=True)

out = "asmr-live-hari5-kabin-hujan-deras-kaca-NOMOVE-60dtk.mp4"
p = subprocess.Popen(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "rawvideo",
  "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-i", "suara-hari5.m4a",
  "-t", str(DUR), "-c:v", "libx264", "-pix_fmt", "yuv420p", "-preset", "slow",
  "-tune", "stillimage", "-g", "50", "-keyint_min", "50", "-sc_threshold", "0",
  "-b:v", "3000k", "-maxrate", "3000k", "-bufsize", "6000k",
  "-c:a", "copy", "-movflags", "+faststart", out], stdin=subprocess.PIPE)
qc_frames = {}
for i in range(FPS * DUR):
    fr = compose(i)
    if i in (0, 1, I_PEAK, I_TROUGH, FPS * 10 - 1, FPS * 10, FPS * 30, FPS * DUR - 1):
        qc_frames[i] = fr
        Image.fromarray(fr).save(f"qc-hari5-{i}.jpg", quality=90)
    p.stdin.write(fr.tobytes())
p.stdin.close(); rc = p.wait()
assert rc == 0 and os.path.getsize(out) > 1000000, f"render gagal rc={rc}"
qc_print(qc_frames)
r = run(["ffmpeg", "-hide_banner", "-i", out, "-vn", "-af", "loudnorm=print_format=json",
         "-f", "null", "-"])
print("QC final loudnorm", re.search(r"\{\s*\"input_i\".*?\}", r.stderr, re.S).group(0))
for name, f in [("kretek-1-4k", "highpass=f=1000,lowpass=f=4000"),
                ("desis-8-12k", "highpass=f=8000,lowpass=f=12000")]:
    r = run(["ffmpeg", "-hide_banner", "-i", out, "-vn", "-af", f + ",volumedetect",
             "-f", "null", "-"])
    print("QC", name, re.findall(r"(?:mean|max)_volume: [-\d.]+ dB", r.stderr))
r = run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
         "packet=flags", "-of", "csv", out])
print("QC keyframe count (harus 30 = tiap 2dtk)", r.stdout.count("K"))
print(out, os.path.getsize(out), "fire locked", FX, FY, FW, FH)
