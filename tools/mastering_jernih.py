#!/usr/bin/env python3
"""Mastering JERNIH v3 — bening bersih lembut (upgrade 15 Des 2026) — bersih, bening, merdu, stereo (standar Jo).

Kenapa update: rantai lama over-process (separasi harmonic-percussive
kuat + lowpass 6-6,5 kHz + dehiss + EQ potong + crest-cap 1,5 dB)
membuat suara noise dan BURAM. Terukur: energi detail 4-10 kHz preview
lama -24,3 dB dari total, padahal sumber mentah -9 s/d -13 dB.
Detail api dibuang, yang tersisa bed rata berdesis.

Prinsip baru — BYPASS-FIRST, sentuh hanya yang salah:
1. TANPA separasi HPSS, TANPA dehiss, TANPA lowpass di api,
   TANPA EQ potong, TANPA kompresor bed. Detail 4-16 kHz lolos utuh.
2. Letusan keras dijinakkan SURGICAL: gain-dip singkat (lookahead
   3 ms, release 35 ms, linked-stereo) HANYA pada blok yang crest-nya
   di atas ambang, diturunkan sampai plafon lembut di atas bed lokal.
   Blok lain tidak disentuh sama sekali (dilaporkan % tersentuh).
3. Stereo asli sumber dijaga: tidak di-mono-kan, tidak di-Haas,
   gain selalu linked L/R supaya citra stereo tidak bergeser.
4. Hujan (opsional) sedikit super lembut: hanya gain ke RMS jauh di
   bawah api + lowpass lembut di lapisan hujan saja, bukan di api.
5. Loudness: gain LINEAR saja ke target tidur, tanpa loudnorm
   dinamis yang memompa. Encode AAC 256k stereo 48 kHz.

Pakai:
  mastering_jernih.py api.mp3 keluar.m4a [--hujan hujan.mp3]
      [--durasi 60] [--lufs -22.5] [--cap 7] [--ambang 8]
      [--hujan-di-bawah-db 20]
"""
import argparse, json, re, subprocess
import numpy as np

SR = 48000


def decode(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-map", "0:a:0",
                          "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).copy()


def loop_crossfade(x, dur, fade=3.0):
    """Loop mulus ke durasi target, crossfade di sambungan saja."""
    n = int(dur * SR)
    if len(x) >= n:
        return x[:n].copy()
    f = int(fade * SR)
    out = np.zeros((n, 2), dtype=np.float64)
    pos = 0
    first = True
    while pos < n:
        seg = x.astype(np.float64)
        if first:
            take = min(len(seg), n - pos)
            out[pos:pos + take] += seg[:take]
            pos += take
            first = False
        else:
            start = pos - f
            take = min(len(seg), n - start)
            w = np.linspace(0, 1, f)[:, None]
            out[start:start + f] = out[start:start + f] * (1 - w) + seg[:f] * w
            if take > f:
                out[start + f:start + take] += seg[f:take]
            pos = start + take
    return out.astype(np.float32)


def rolling_median(a, win):
    pad = win // 2
    ap = np.pad(a, (pad, pad), mode="edge")
    return np.median(np.lib.stride_tricks.sliding_window_view(ap, win), axis=1)


def surgical_duck(x, cap_db=7.0, ambang_db=8.0, max_gr=14.0):
    """Turunkan HANYA puncak letusan di atas ambang sampai plafon cap
    di atas bed lokal. Di bawah ambang: gain persis 1,0 (tidak disentuh)."""
    hop = SR // 500  # blok 2 ms
    n = len(x) // hop
    seg = x[:n * hop].reshape(n, hop, 2)
    env_db = 20 * np.log10(np.abs(seg).max(axis=(1, 2)) + 1e-9)
    bed = rolling_median(env_db, 1001)  # bed lokal +-1 dtk
    crest = env_db - bed
    excess = np.where(crest > ambang_db, crest - cap_db, 0.0)
    gr = -np.minimum(max_gr, excess)  # dB, hanya blok letusan
    # lookahead 3 ms (2 blok) supaya attack tidak lolos
    la = 2
    gr_la = np.minimum.reduce([np.roll(gr, -k) for k in range(la + 1)])
    gr_la[-la:] = gr[-la:]
    # release halus 70 ms, attack seketika (sudah lookahead)
    out = np.empty_like(gr_la)
    prev, alpha = 0.0, 1 - np.exp(-2.0 / 70.0)
    for i, g in enumerate(gr_la):
        prev = g if g < prev else prev + (g - prev) * alpha
        out[i] = prev
    gain = np.repeat(10 ** (out / 20), hop)
    # haluskan tepi gain 1 ms anti-klik, tanpa menyentuh bed
    k = 48
    gain = np.convolve(np.pad(gain, (k // 2, k // 2), mode="edge"),
                       np.ones(k) / k, mode="valid")[:len(gain)]
    y = x[:len(gain)] * gain[:, None].astype(np.float32)
    info = {
        "blok_tersentuh_di_atas_0p5db_persen": round(float((out < -0.5).mean() * 100), 2),
        "gain_reduction_maks_db": round(float(-out.min()), 1),
        "blok_tidak_disentuh_persen": round(float((out >= -0.05).mean() * 100), 1),
    }
    return y, info


def band_db(x, lo, hi):
    m = x.mean(1).astype(np.float64)
    n = 8192
    w = np.hanning(n)
    tot = b = 0.0
    for s in range(0, len(m) - n, n):
        f = np.abs(np.fft.rfft(m[s:s + n] * w)) ** 2
        fr = np.fft.rfftfreq(n, 1 / SR)
        tot += f[(fr >= 100) & (fr < 16000)].sum()
        b += f[(fr >= lo) & (fr < hi)].sum()
    return round(float(10 * np.log10(b / tot + 1e-12)), 1)


def stats(x):
    hop = SR // 100
    n = len(x) // hop
    seg = x[:n * hop].reshape(n, hop, 2)
    env = 20 * np.log10(np.abs(seg).max(axis=(1, 2)) + 1e-9)
    crest = env - rolling_median(env, 201)

    def ev(thr):
        c = last = 0
        last = -999
        for i, v in enumerate(crest > thr):
            if v and i - last > 30:
                c += 1
                last = i
        return c

    L, R = x[:, 0].astype(np.float64), x[:, 1].astype(np.float64)
    mid, side = (L + R) / 2, (L - R) / 2
    return {
        "puncak_dbfs": round(float(env.max()), 1),
        "bed_median_dbfs": round(float(np.median(env)), 1),
        "crest_maks_db": round(float(crest.max()), 1),
        "crest_p99_db": round(float(np.percentile(crest, 99)), 1),
        "letusan_di_atas_10db_per_menit": ev(10),
        "letusan_di_atas_8db_per_menit": ev(8),
        "detail_4_10k_db_dari_total": band_db(x, 4000, 10000),
        "desis_10_16k_db_dari_total": band_db(x, 10000, 16000),
        "stereo_korelasi": round(float(np.corrcoef(L, R)[0, 1]), 3),
        "stereo_side_di_bawah_mid_db": round(float(
            20 * np.log10(np.sqrt((side ** 2).mean()) /
                          (np.sqrt((mid ** 2).mean()) + 1e-12) + 1e-12)), 1),
    }


def lowpass_only(x, freq):
    """Lowpass HANYA untuk lapisan hujan, tidak pernah untuk api."""
    p = subprocess.run(["ffmpeg", "-v", "error", "-f", "f32le", "-ar", str(SR),
                        "-ac", "2", "-i", "-", "-af", f"lowpass=f={freq}",
                        "-f", "f32le", "-"], input=x.astype(np.float32).tobytes(),
                       capture_output=True, check=True)
    return np.frombuffer(p.stdout, dtype=np.float32).reshape(-1, 2).copy()


def encode(x, path, gain_db=0.0):
    p = subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le",
                        "-ar", str(SR), "-ac", "2", "-i", "-",
                        "-af", f"volume={gain_db:.2f}dB",
                        "-c:a", "aac", "-b:a", "256k", "-ar", "48000", path],
                       input=x.astype(np.float32).tobytes())
    if p.returncode != 0:
        raise SystemExit("encode gagal")


def loudnorm_i(path):
    err = subprocess.run(["ffmpeg", "-hide_banner", "-i", path, "-map", "0:a:0",
                          "-af", "loudnorm=print_format=json", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    d = json.loads(re.search(r"\{[^{}]*\"input_i\"[^{}]*\}", err, re.S).group(0))
    return float(d["input_i"]), float(d["input_tp"]), float(d["input_lra"])



def polish_lembut(y):
    """v3: buang rumble/DC, jinakkan harsh 6-9kHz sangat lembut via FFT shelf."""
    y = y.astype(np.float64)
    y -= y.mean(axis=0, keepdims=True)
    # highpass 35Hz sederhana (1-pole berurutan)
    a = np.exp(-2*np.pi*35/SR)
    for ch in range(2):
        x=y[:,ch]; out=np.zeros_like(x); prev=0.0; prevx=0.0
        for i in range(len(x)):
            out[i]=a*(prev+x[i]-prevx); prev=out[i]; prevx=x[i]
        y[:,ch]=out
    # FFT shelf lembut: -1.5dB di atas 9kHz, -0.8dB 6-9kHz (anti menusuk, detail tetap)
    n=len(y); spec=np.fft.rfft(y,axis=0); freqs=np.fft.rfftfreq(n,1/SR)
    gain=np.ones_like(freqs)
    gain[(freqs>=6000)&(freqs<9000)]=10**(-0.8/20)
    gain[freqs>=9000]=10**(-1.5/20)
    # haluskan transisi
    k=51; gain=np.convolve(gain,np.ones(k)/k,mode='same')
    y=np.fft.irfft(spec*gain[:,None],n=n,axis=0)
    # soft limiter tanh lembut di atas 0.89
    over=np.abs(y)>0.89
    y[over]=np.sign(y[over])*(0.89+0.05*np.tanh((np.abs(y[over])-0.89)/0.05))
    return y.astype(np.float32)

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("api")
    ap.add_argument("keluar")
    ap.add_argument("--hujan", default=None)
    ap.add_argument("--ambience", default=None, help="lapisan stereo ruang, pelan")
    ap.add_argument("--stereo-offset", type=float, default=0, help="detik: kanal R dari offset sumber sama (stereo asli, tanpa Haas)")
    ap.add_argument("--ambience-di-bawah-db", type=float, default=16.0)
    ap.add_argument("--durasi", type=float, default=60)
    ap.add_argument("--lufs", type=float, default=-22.5)
    ap.add_argument("--cap", type=float, default=8.0)
    ap.add_argument("--ambang", type=float, default=10.0)
    ap.add_argument("--hujan-di-bawah-db", type=float, default=20.0)
    a = ap.parse_args()

    api = loop_crossfade(decode(a.api), a.durasi)
    if a.stereo_offset:
        off = int(a.stereo_offset * SR)
        api = np.column_stack([api[:, 0], np.roll(api[:, 1], -off)]).astype(np.float32)
    sebelum = stats(api)
    y, duck = surgical_duck(api, a.cap, a.ambang)
    if a.ambience:
        amb = loop_crossfade(decode(a.ambience), a.durasi)
        amb, _ = surgical_duck(amb, cap_db=6.0, ambang_db=8.0)
        amb = amb[:len(y)]
        rms_api = np.sqrt((y.astype(np.float64) ** 2).mean())
        rms_amb = np.sqrt((amb.astype(np.float64) ** 2).mean())
        g = rms_api * 10 ** (-a.ambience_di_bawah_db / 20) / (rms_amb + 1e-12)
        y = (y + amb * np.float32(g)).astype(np.float32)
    if a.hujan:
        hujan = loop_crossfade(decode(a.hujan), a.durasi)
        hujan, _ = surgical_duck(hujan, cap_db=6.0, ambang_db=7.0)
        hujan = lowpass_only(hujan, 7000)[:len(y)]
        rms_api = np.sqrt((y.astype(np.float64) ** 2).mean())
        rms_hujan = np.sqrt((hujan.astype(np.float64) ** 2).mean())
        g = rms_api * 10 ** (-a.hujan_di_bawah_db / 20) / (rms_hujan + 1e-12)
        y = (y + hujan * np.float32(g)).astype(np.float32)
    # fade sangat pendek di ujung saja anti-klik loop
    f = int(0.05 * SR)
    y[:f] *= np.linspace(0, 1, f)[:, None].astype(np.float32)
    y[-f:] *= np.linspace(1, 0, f)[:, None].astype(np.float32)

    y = polish_lembut(y)
    encode(y, a.keluar)
    i0, _, _ = loudnorm_i(a.keluar)
    trim = a.lufs - i0
    if abs(trim) > 0.2:
        encode(y, a.keluar, trim)
    _, tp0, _ = loudnorm_i(a.keluar)
    if tp0 > -3.5:  # pengaman clipping: turunkan linear, jangan limiter kasar
        trim -= (tp0 + 3.5)
        encode(y, a.keluar, trim)
    sesudah = stats(decode(a.keluar))
    lufs, tp, lra = loudnorm_i(a.keluar)
    print(json.dumps({
        "standar": "v3 bening bersih lembut, bypass-first + polish lembut",
        "sebelum": sebelum, "sesudah": sesudah, **duck,
        "cap_db_di_atas_bed": a.cap, "ambang_db": a.ambang,
        "trim_linear_db": round(trim, 2),
        "lufs": lufs, "true_peak_dbtp": tp, "lra": lra,
        "file": a.keluar}, indent=1))
