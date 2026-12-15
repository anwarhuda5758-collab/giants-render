# ShadowLull live7 HARI4 Kabin salju jendela - resep v6 NO MOVE, koordinat terukur base ini.
# Api: plate beku (persentil gelap) + hanya lidah api hidup, posisi terkunci.
# Partikel salju jatuh lembut hanya di kaca (mask keras), jendela diam.
# Perut anjing+kucing: warp mask torso saja. Subscribe merah+lonceng pojok kanan.
# 1280x720 25fps 60dtk, keyframe tepat 2dtk (GOP50), video 3000k, AAC 48k.
# Suara racikan BEDA dari hari1 v6 dan hari sebelah: offset/gate/level/EQ di bawah.
# Mastering sebelum live: loudnorm 2-pass + limiter + anti-desis (desis dibuang).
import base64, json, math, os, random, re, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

D = os.path.dirname(os.path.abspath(__file__)); os.chdir(D)

import glob as _g
for _pat in ["suara-angin-salju.mp3.b64"]:
    _ps=sorted(_g.glob(_pat+".part*"))
    if _ps and not os.path.exists(_pat):
        open(_pat,"wb").write(b"".join(open(_p,"rb").read() for _p in _ps))
# Hanya decode b64 milik hari ini + aset repo yang belum ter-decode.
# JANGAN decode base.jpg.b64 (itu base hari1 perpustakaan, terkunci).
for f in ["base-hari4.jpg.b64", "suara-angin-salju.mp3.b64"]:
    if os.path.exists(f):
        open(f[:-4], "wb").write(base64.b64decode(open(f).read()))
for f in ["api-asli.mp4", "suara-api-utama.mp3", "suara-kretek.mp3"]:
    if not os.path.exists(f) and os.path.exists(f + ".b64"):
        open(f, "wb").write(base64.b64decode(open(f + ".b64").read()))
for need in ["base-hari4.jpg", "api-asli.mp4", "suara-api-utama.mp3",
             "suara-kretek.mp3", "suara-angin-salju.mp3"]:
    if not os.path.exists(need):
        sys.exit(f"STOP: {need} hilang, tidak render buta.")

FPS, DUR, W, H = 25, 60, 1280, 720
base = Image.open("base-hari4.jpg").convert("RGB").resize((W, H), Image.LANCZOS)
base_np = np.asarray(base, dtype=np.float32)

# ---- API NO MOVE: mulut perapian terukur x862-1134 y272-508 ----
FX, FY, FW, FH = 862, 272, 272, 236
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
ImageDraw.Draw(mask_img).polygon([(14,10),(42,4),(212,4),(256,10),(264,58),(260,118),(266,178),(262,228),(10,228),(6,168),(12,108),(8,48)], fill=255)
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
panes = [[(292,10),(453,16),(453,492),(292,494)],[(491,26),(577,30),(577,489),(491,491)]]
glass_mask = Image.new("L", (W, H), 0)
gd = ImageDraw.Draw(glass_mask)
for poly in panes:
    gd.polygon(poly, fill=255)
glass_np = np.asarray(glass_mask) > 0


# Salju jatuh LEMBUT hanya di kaca: keping kecil melayang turun + drift angin
# miring searah streak base, goyang sinus. Kecepatan terkuantisasi agar posisi
# di t=60 persis t=0 (seam loop mulus). Bukan hujan: tanpa garis jatuh cepat.
rng = random.Random(20261215)
flakes = []
for _ in range(340):
    poly = rng.choice(panes)
    xs = [p[0] for p in poly]; ys = [p[1] for p in poly]
    top, bot, left, right = min(ys), max(ys), min(xs), max(xs)
    span = (bot - top) + 24
    nfall = rng.choice([3, 4, 4, 5, 6])          # span per 60 dtk -> 26-52 px/dtk
    width = (right - left) + 16
    ndrift = rng.choice([2, 3, 3, 4])            # drift kanan per 60 dtk
    flakes.append(dict(x0=rng.uniform(left, right), y0=rng.uniform(top, bot),
                       top=top, span=span, left=left, width=width,
                       vy=nfall * span / 60.0, vx=ndrift * width / 60.0,
                       r=rng.uniform(1.0, 3.1), al=rng.randint(32, 98),
                       sway=rng.uniform(2.0, 5.0), cyc=rng.choice([9, 12, 15]),
                       ph=rng.uniform(0, 6.283)))

def draw_particles(frame_np, t):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for f in flakes:
        y = f["top"] - 12 + ((f["y0"] - f["top"] + 12 + f["vy"] * t) % f["span"])
        x = f["left"] - 8 + ((f["x0"] - f["left"] + 8 + f["vx"] * t) % f["width"])
        x += f["sway"] * math.sin(2 * math.pi * f["cyc"] * t / 60.0 + f["ph"])
        r = f["r"]
        d.ellipse([x - r, y - r * 0.82, x + r, y + r * 0.82],
                  fill=(232, 240, 250, f["al"]))
    layer = layer.filter(ImageFilter.GaussianBlur(0.8))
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

# torso terukur: anjing cx(540, 562), kucing cx(795, 590)
DOG_P, CAT_P = 60/13, 60/17
def compose(i):
    t = i / FPS
    frame = base_np.copy()
    comp = fire_frame(i)
    region = frame[FY:FY + FH, FX:FX + FW]
    frame[FY:FY + FH, FX:FX + FW] = region * (1 - mask) + comp * mask
    frame = draw_particles(frame, t)
    frame = belly(frame, 540, 562, 78, 34, 4.5,
                  0.5 + 0.5 * math.sin(2 * math.pi * t / DOG_P + 0.4))
    frame = belly(frame, 795, 590, 62, 30, 3.0,
                  0.5 + 0.5 * math.sin(2 * math.pi * t / CAT_P + 2.1))
    frame = np.clip(frame, 0, 255).astype(np.uint8)
    return draw_subscribe(Image.fromarray(frame), t)

def diff(a, b, box):
    y0, y1, x0, x1 = box
    return float(np.abs(a[y0:y1, x0:x1].astype(np.float32)
                        - b[y0:y1, x0:x1].astype(np.float32)).mean())

# frame puncak/lembah napas anjing dalam 10 dtk pertama
ph = [0.5 + 0.5 * math.sin(2 * math.pi * (i / FPS) / DOG_P + 0.4) for i in range(250)]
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
          diff(q[I_PEAK], q[I_TROUGH], (562 - 34, 562 + 34,
                                        540 - 78, 540 + 78)))
    print("QC perut-kucing vs30dtk diff (harus >0)",
          diff(a, b, (590 - 30, 590 + 30,
                      795 - 62, 795 + 62)))

if os.environ.get("STILL"):
    idx = sorted({0, 1, I_PEAK, I_TROUGH, FPS * 10 - 1, FPS * 10, 750, 1499})
    q = {}
    for i in idx:
        q[i] = compose(i)
        Image.fromarray(q[i]).save(f"still-hari4-{i}.jpg", quality=92)
    qc_print(q)
    print("still ok hari4 peak/trough", I_PEAK, I_TROUGH); sys.exit(0)

# ---- SUARA racikan hari4 (beda hari1: offset api6/kretek13/angin47, gate/level/EQ di CHAIN) ----
# Kretek jarang-jarang super lembut (gate ketat), angin salju asli Takkyi 546869 CC0 sedikit super
# lembut DI BAWAH kretek, desis dibuang (lowpass + EQ tinggi turun).
CHAIN = (("[0:a]volume=0.80,lowpass=f=6800,equalizer=f=250:t=q:w=0.8:g=1[a0];"
         "[1:a]volume=0.016,agate=threshold=0.18:ratio=8:attack=15:release=650,"
         "lowpass=f=5200,equalizer=f=4200:t=q:w=1:g=-5[a1];"
         "[2:a]volume=1.6,highpass=f=180,lowpass=f=900,"
         "equalizer=f=380:t=q:w=0.9:g=2[a2];"
         "[a0][a1][a2]amix=inputs=3:normalize=0,"
         "highpass=f=65,afftdn=nr=8:nf=-50,lowshelf=f=180:g=1.2,"
         "equalizer=f=3000:t=q:w=1:g=-2.5,equalizer=f=5200:t=q:w=1.2:g=-2,"
         "highshelf=f=7200:g=-3,lowpass=f=10000,"
         "acompressor=threshold=-24dB:ratio=4:attack=5:release=1000,"
         "alimiter=limit=0.25:level=false:attack=8:release=220"))
AUDIO_IN = ["-stream_loop", "-1", "-ss", "6", "-t", "62", "-i", "suara-api-utama.mp3",
            "-stream_loop", "-1", "-ss", "13", "-t", "62", "-i", "suara-kretek.mp3",
            "-stream_loop", "-1", "-ss", "47", "-t", "62", "-i", "suara-angin-salju.mp3"]
def run(args):
    return subprocess.run(args, capture_output=True, text=True)
r = run(["ffmpeg", "-hide_banner"] + AUDIO_IN +
        ["-filter_complex", CHAIN + ",loudnorm=I=-23:TP=-5.5:LRA=5:print_format=json[a]",
         "-map", "[a]", "-f", "null", "-"])
m = re.search(r"\{\s*\"input_i\".*?\}", r.stderr, re.S)
if not m:
    sys.exit("STOP: ukur loudnorm pass1 gagal\n" + r.stderr[-800:])
meas = json.loads(m.group(0)); print("QC ukur pass1", meas, flush=True)
ln = (f"loudnorm=I=-23:TP=-5.5:LRA=5:measured_I={meas['input_i']}"
      f":measured_TP={meas['input_tp']}:measured_LRA={meas['input_lra']}"
      f":measured_thresh={meas['input_thresh']}:offset={meas['target_offset']}:linear=true")
subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y"] + AUDIO_IN +
               ["-filter_complex",
                CHAIN + f",{ln},alimiter=limit=0.25:level=false:attack=5:release=150,"
                        "aresample=48000,atrim=0:60,afade=t=in:d=0.3,afade=t=out:st=59.7:d=0.3[a]",
                "-map", "[a]", "-c:a", "aac", "-b:a", "192k", "suara-hari4.m4a"], check=True)

out = "asmr-live-hari4-kabin-salju-jendela-NOMOVE-60dtk.mp4"
p = subprocess.Popen(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "rawvideo",
  "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-i", "suara-hari4.m4a",
  "-t", str(DUR), "-c:v", "libx264", "-pix_fmt", "yuv420p", "-preset", "slow",
  "-tune", "stillimage", "-g", "50", "-keyint_min", "50", "-sc_threshold", "0",
  "-b:v", "3000k", "-maxrate", "3000k", "-bufsize", "6000k",
  "-c:a", "copy", "-movflags", "+faststart", out], stdin=subprocess.PIPE)
qc_frames = {}
for i in range(FPS * DUR):
    fr = compose(i)
    if i in (0, 1, I_PEAK, I_TROUGH, FPS * 10 - 1, FPS * 10, FPS * 30, FPS * DUR - 1):
        qc_frames[i] = fr
        Image.fromarray(fr).save(f"qc-hari4-{i}.jpg", quality=90)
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
