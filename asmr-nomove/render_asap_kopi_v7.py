#!/usr/bin/env python3
"""ShadowLull live v7 ASAP KOPI — visual v6 seamless + asap kopi mengepul.
Jo: ada gambar gelas kopi di live, kasih asap karena panas.

Visual: PERSIS v6 yang jalan live (perpustakaan hujan, api NO MOVE
terkunci, jendela diam hujan hanya di kaca, anjing+kucing perut
kembang kempis, zoom hewan, subscribe+lonceng berkedip lembut).
Suara: DIGANTI total ke seamless_audio.py (mastering jernih
bypass-first + loopify crossfade 2 dtk equal-power di PCM, tanpa
fade ujung, antiphase mid/side terkendali). Rantai lama v6
(lowpass/highshelf/afftdn/loudnorm/fade 0,3 dtk) DIBUANG.
Encode SEKALI: rawvideo + PCM f32le -> 1 ffmpeg -> libx264
1280x720 25fps GOP50 keyframe tepat 2 dtk, 3000k/max3000k/buf6000k
+ AAC 256k stereo 48 kHz. AAC tidak pernah di-encode dua kali.
"""
import base64, json, math, os, random, re, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

D = os.path.dirname(os.path.abspath(__file__)); os.chdir(D)
for f in os.listdir(D):
    if f.endswith(".b64"):
        open(f[:-4], "wb").write(base64.b64decode(open(f).read()))
for need in ["base.jpg", "api-asli.mp4", "suara-api-jernih-ryankingart-717579.mp3", "suara-hujan-jauh-ckjzam-457153.mp3", "seamless_audio.py"]:
    if not os.path.exists(need):
        sys.exit(f"STOP: {need} hilang, tidak render buta.")

FPS, DUR, W, H = 25, 60, 1280, 720
base = Image.open("base.jpg").convert("RGB").resize((W, H), Image.LANCZOS)
base_np = np.asarray(base, dtype=np.float32)

# ================= API NO MOVE, mask lengkung lubang perapian =================
# Lubang perapian base terukur: x612-844, lengkung atas y360, lantai y564.
FX, FY, FW, FH = 612, 356, 232, 208
# Crop footage asli memuat ujung api + kayu utuh (tidak terpotong rata di atas).
# setpts 1.062: 11,3 dtk -> 12,0 dtk (300 frame) untuk loop 250 frame mulus.
subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", "api-asli.mp4",
  "-vf", f"setpts=1.062*PTS,crop=540:470:330:205,scale={FW}:{FH},fps={FPS}",
  "-frames:v", "300", "-c:v", "rawvideo", "-pix_fmt", "rgb24", "-f", "rawvideo", "api.raw"], check=True)
raw = np.fromfile("api.raw", dtype=np.uint8)
n = len(raw) // (FW * FH * 3); raw = raw[:n * FW * FH * 3].reshape(n, FH, FW, 3)
assert n >= 300, f"frame api kurang: {n}"
raw = raw[:300].astype(np.float32)

def grade(a):
    # Interior footage terlalu pink/terang vs perapian base gelap: gelapkan,
    # desaturasi, hangatkan. Sama untuk plate dan lidah api agar menyatu.
    lum = a.mean(axis=2, keepdims=True)
    a = lum + (a - lum) * 0.72
    a = a * np.array([0.62, 0.50, 0.42], dtype=np.float32)
    return a

# Plate dari persentil gelap: lidah api hilang, kayu/bara/bata interior BEKU.
plate = grade(np.percentile(raw[::3], 15, axis=0))
raw = raw * np.array([0.98, 0.88, 0.76], dtype=np.float32)  # api tetap terang
# Bayangan interior: gelap di tepi kiri/kanan/atas lubang, terang di tengah api.
yy, xx = np.mgrid[0:FH, 0:FW].astype(np.float32)
shadow = (0.45 + 0.55 * np.exp(-(((xx - FW * 0.52) / (FW * 0.42)) ** 2
                                 + ((yy - FH * 0.62) / (FH * 0.55)) ** 2)))[:, :, None]
plate = plate * shadow

# Mask poligon lengkung mulut perapian (relatif FX,FY), feather 2 px.
mask_img = Image.new("L", (FW, FH), 0)
ImageDraw.Draw(mask_img).polygon(
    [(8, 26), (24, 12), (62, 5), (120, 4), (178, 6), (212, 13), (226, 26),
     (228, 202), (6, 202)], fill=255)
mask = np.asarray(mask_img.filter(ImageFilter.GaussianBlur(2)), dtype=np.float32) / 255.0
mask = mask[:, :, None]

LOOP, XF = 250, 50  # loop 10 dtk, crossfade 2 dtk
def fire_frame(i):
    j = i % LOOP
    if j < LOOP - XF:
        src = raw[j + XF]
    else:
        # Blend ekor segmen ke kepala; frame sesudah loop = raw[XF] persis,
        # jadi sambungan kontinu, tidak ada jump cut.
        a = (j - (LOOP - XF) + 1) / (XF + 1)
        src = raw[j + XF] * (1 - a) + raw[j - (LOOP - XF)] * a
    src = src * shadow
    lum = src.max(axis=2, keepdims=True)
    alpha = np.clip((lum - 70) / 120.0, 0, 1) ** 1.15  # hanya lidah api hidup
    return plate * (1 - alpha) + src * alpha

# ================= HUJAN DERAS: jendela DIAM, hujan hanya di kaca =================
# Poligon kaca terukur dari base, di-inset dari bingkai/mullion/lengkung.
panes = [
    [(10, 92), (20, 48), (44, 16), (78, 6), (93, 6), (93, 124), (66, 118), (10, 104)],
    [(127, 44), (148, 60), (174, 98), (187, 144), (188, 163), (127, 145)],
    [(7, 145), (93, 153), (93, 332), (7, 332)],
    [(127, 182), (187, 191), (187, 335), (127, 335)],
    [(7, 352), (93, 352), (93, 500), (14, 528)],
    [(127, 354), (187, 354), (187, 490), (127, 496)],
]
rain_mask = Image.new("L", (W, H), 0)
rd = ImageDraw.Draw(rain_mask)
for poly in panes:
    rd.polygon(poly, fill=255)
rain_mask_np = np.asarray(rain_mask) > 0  # mask KERAS, tanpa blur = nol bocor ke kayu

rng = random.Random(20261214)
drops = []
for _ in range(520):  # hujan deras
    poly = rng.choice(panes)
    xs = [p[0] for p in poly]; ys = [p[1] for p in poly]
    drops.append([rng.uniform(min(xs), max(xs)), rng.uniform(min(ys), max(ys)),
                  rng.uniform(520, 920), rng.uniform(18, 46),
                  rng.randint(38, 95), rng.choice([1, 1, 1, 2]), poly])

def draw_rain(frame_np, t):
    # Partikel persisten jatuh mengalir (posisi fungsi kontinu dari t),
    # digambar ke layer lalu di-clip keras ke poligon kaca.
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for x, y0, sp, ln, al, wd, poly in drops:
        ys = [p[1] for p in poly]; top, bot = min(ys), max(ys)
        span = (bot - top) + ln + 20
        y = top - ln - 10 + ((y0 - top + sp * t) % span)
        d.line([x, y, x - ln * 0.08, y + ln], fill=(185, 212, 238, al), width=wd)
    la = np.asarray(layer, dtype=np.float32)
    alpha = (la[:, :, 3:4] / 255.0) * rain_mask_np[:, :, None]
    return frame_np * (1 - alpha) + la[:, :, :3] * alpha

# ================= NAPAS PERUT sinus halus subpiksel =================
def belly(frame_np, cx, cy, rx, ry, amp_px, phase):
    # Warp vertikal subpiksel (bilinear), amplitudo sinus kontinu tiap frame.
    # Bobot elips hanya torso; tepi/bawah diam, karpet tidak terseret.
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


# Tombol subscribe merah + lonceng kecil pojok kanan bawah, berkedip lembut
try:
    FONT_SUB = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 17)
except Exception:
    FONT_SUB = ImageFont.load_default()
def draw_subscribe(img, t):
    # alpha sinus lembut 0.55..0.95 periode 3 detik, tidak mengganggu tidur
    alpha = int(255 * (0.75 + 0.20 * math.sin(2 * math.pi * t / 3.0)))
    layer = Image.new("RGBA", (W, H), (0,0,0,0))
    d = ImageDraw.Draw(layer)
    x1, y1, x0, y0 = W-24, H-24, W-24-168, H-24-38
    d.rounded_rectangle([x0,y0,x1-44,y1], radius=10, fill=(204,0,0,alpha))
    d.text(((x0+x1-44)/2, (y0+y1)/2), "SUBSCRIBE", font=FONT_SUB, fill=(255,255,255,alpha), anchor="mm")
    # lonceng kecil lingkaran putih di kanan tombol
    cx, cy, r = x1-20, (y0+y1)//2, 17
    d.ellipse([cx-r,cy-r,cx+r,cy+r], fill=(255,255,255,alpha))
    # badan lonceng sederhana
    d.polygon([(cx-7,cy+5),(cx-4,cy-6),(cx+4,cy-6),(cx+7,cy+5)], fill=(60,60,60,alpha))
    d.ellipse([cx-3,cy-10,cx+3,cy-5], fill=(60,60,60,alpha))
    d.ellipse([cx-3,cy+6,cx+3,cy+11], fill=(60,60,60,alpha))
    base = img.convert("RGBA")
    base.alpha_composite(layer)
    return np.asarray(base.convert("RGB"))


# ================= ASAP KOPI MENGEPUL HALUS (permintaan Jo) =================
# Gelas kopi final (sesudah zoom 1,33x) terukur bbox x253-319 y491-540,
# mulut gelas y~491, pusat x~286. Asap naik dari mulut gelas ke y~375,
# halus transparan, bergoyang sinus, loop mulus: umur kepul 4 dtk
# (60/4=15 siklus utuh) jadi frame 0 dan frame sesudah 60 dtk kontinu.
def draw_steam(img, t):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cup_x, cup_top = 286.0, 492.0
    # 3 untaian utama + kepul kecil bergantian
    for k in range(9):
        life = 4.0
        age = ((t / life) + k / 9.0) % 1.0
        # posisi naik makin tinggi, goyang makin lebar saat naik
        y = cup_top - 6 - age * 112
        sway = math.sin(age * 5.2 + k * 2.1 + t * 0.0) * (3 + age * 13)
        x = cup_x + (k % 3 - 1) * 7 + sway
        rx = 6 + age * 20
        ry = 9 + age * 22
        fade = math.sin(math.pi * min(age * 1.15, 1.0))  # lahir & hilang lembut
        alpha = int(118 * fade * (1 - age * 0.30))
        if alpha <= 2:
            continue
        d.ellipse([x - rx, y - ry, x + rx, y + ry],
                  fill=(245, 238, 228, alpha))
    # blur kuat = asap lembut menyatu, bukan gumpalan keras/tempelan
    layer = layer.filter(ImageFilter.GaussianBlur(7))
    base = img.convert("RGBA")
    base.alpha_composite(layer)
    return base.convert("RGB")

def compose(i):
    t = i / FPS
    frame = base_np.copy()
    comp = fire_frame(i)
    region = frame[FY:FY + FH, FX:FX + FW]
    frame[FY:FY + FH, FX:FX + FW] = region * (1 - mask) + comp * mask
    frame = draw_rain(frame, t)
    # anjing torso x480-650 y588-664; kucing x760-880 y604-660 (lebih kecil)
    frame = belly(frame, 565, 626, 85, 38, 5.0, 0.5 + 0.5 * math.sin(2 * math.pi * t / 4.2))
    frame = belly(frame, 820, 632, 60, 28, 3.2, 0.5 + 0.5 * math.sin(2 * math.pi * t / 3.1 + 1.7))
    frame = np.clip(frame, 0, 255).astype(np.uint8)
    # ZOOM hewan: crop 960x540 di (0,170) -> 1280x720 (1,33x). Jendela hujan
    # kiri utuh, api no-move utuh, anjing+kucing lebih besar di bawah.
    zoom = Image.fromarray(frame[170:710, 0:960]).resize((W, H), Image.LANCZOS)
    zoom = draw_steam(zoom, t)  # asap kopi di atas gelas, sebelum subscribe
    return draw_subscribe(zoom, t)

# ================= SUARA SEAMLESS DULU (mastering sebelum gabung footage) ====
import seamless_audio
pcm, qc_audio = seamless_audio.build(
    "suara-api-jernih-ryankingart-717579.mp3",
    "suara-hujan-jauh-ckjzam-457153.mp3")
assert pcm.shape == (2880000, 2), pcm.shape
with open("suara-seamless.pcm", "wb") as fh:
    fh.write(pcm.tobytes())  # PCM mentah, BUKAN encode
json.dump(qc_audio, open("qc-seamless-audio.json", "w"), indent=1)
print("PCM seamless siap:", pcm.shape, flush=True)

if os.environ.get("STILL"):
    for i in (0, 125, 750, 1499):
        Image.fromarray(compose(i)).save(f"still-asap-kopi-{i}.jpg", quality=92)
    print("still ok"); sys.exit(0)

# ================= ENCODE SEKALI: video 720p3000k KF2 + AAC sekali =========
out = "asmr-live-api-NOMOVE-V7-ASAP-KOPI-seamless-jernih-60dtk.mp4"
p = subprocess.Popen(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
  "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS),
  "-i", "-",
  "-f", "f32le", "-ar", "48000", "-ac", "2", "-i", "suara-seamless.pcm",
  "-frames:v", str(FPS * DUR), "-t", str(DUR),
  "-map", "0:v", "-map", "1:a",
  "-c:v", "libx264", "-pix_fmt", "yuv420p", "-preset", "slow",
  "-tune", "stillimage", "-g", "50", "-keyint_min", "50", "-sc_threshold", "0",
  "-b:v", "3000k", "-maxrate", "3000k", "-bufsize", "6000k",
  "-c:a", "aac", "-b:a", "256k", "-ar", "48000", "-ac", "2",
  "-movflags", "+faststart", out], stdin=subprocess.PIPE)

qc_frames = {}
for i in range(FPS * DUR):
    fr = compose(i)
    if i in (0, 1, 26, 79, FPS * 10 - 1, FPS * 10, FPS * 30, FPS * 59, FPS * DUR - 1):
        qc_frames[i] = fr.astype(np.float32)
        Image.fromarray(fr).save(f"qc-asap-kopi-{i}.jpg", quality=90)
    p.stdin.write(fr.tobytes())
p.stdin.close(); rc = p.wait()
assert rc == 0 and os.path.getsize(out) > 1000000, f"render gagal rc={rc}"

def diff(a, b, box):
    y0, y1, x0, x1 = box
    return float(np.abs(a[y0:y1, x0:x1] - b[y0:y1, x0:x1]).mean())
a, b = qc_frames[0], qc_frames[FPS * 30]
print("QC bingkai-mullion diff", diff(a, b, (0, 440, 133, 165)))
print("QC hujan-kaca diff vs30dtk", diff(a, b, (13, 213, 13, 120)))
print("QC latar-rak diff", diff(a, b, (0, 240, 333, 800)))
print("QC api batas-loop antar-frame", diff(qc_frames[FPS * 10 - 1], qc_frames[FPS * 10], (248, 525, 816, 1125)))
print("QC api seam60-0", diff(qc_frames[FPS * DUR - 1], qc_frames[0], (248, 525, 816, 1125)))
print("QC perut-anjing puncak-lembah diff", diff(qc_frames[26].astype(np.float32), qc_frames[79].astype(np.float32), (557, 659, 640, 867)))
print("QC asap-kopi diff vs30dtk", diff(a, b, (360, 500, 225, 350)))
print("QC perut-kucing vs30dtk diff", diff(a, b, (579, 653, 1013, 1173)))

def run(args):
    return subprocess.run(args, capture_output=True, text=True)
# QC akhir file ter-encode: durasi, keyframe, seam hasil decode AAC.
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
# Decode AAC final: ukur seam wrap + sampel (grid frame AAC 1024 membuat
# decode 2.880.512 sampel; durasi kontainer/editlist tepat 60,000 dan
# A/V drift bersama saat stream_loop, tanpa lubang level).
raw = subprocess.run(["ffmpeg", "-v", "error", "-i", out, "-map", "0:a:0",
                      "-ac", "2", "-ar", "48000", "-f", "f32le", "-"],
                     capture_output=True, check=True).stdout
dec = np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).astype(np.float64)
qc_dec = seamless_audio.seam_qc(dec[:2880000])
print("QC decode AAC sampel", len(dec), "seam60dtk-pertama", json.dumps(qc_dec))
for ms in (25, 50, 100):
    v = qc_dec[f"seam_rms_pm{ms}ms_db_dari_bed"]
    assert abs(v) <= 2, f"seam decode ±{ms}ms {v} dB dari bed: GAGAL"
r = run(["ffmpeg", "-hide_banner", "-i", out, "-vn",
         "-af", "loudnorm=print_format=json", "-f", "null", "-"])
print("QC final loudnorm", re.search(r"\{\s*\"input_i\".*?\}", r.stderr, re.S).group(0))
print(out, os.path.getsize(out), "fire locked", FX, FY, FW, FH)
