#!/usr/bin/env python3
"""Suara SEAMLESS jernih ShadowLull HARI2 — bersih, bening, merdu, stereo.

Racikan mastering-dulu hari2 (beda hari1, catatan footage besok
2026-12-15): stereo-offset 23 (hari1: 7), side -14 dB (hari1: -12),
hujan -22 dB di bawah api (hari1: -20), ambang 9,5 cap 7,5 dB
(lebih lembut), target -23 LUFS (hari1: -22,5), offset segmen beda.
Seamless crossfade 2 dtk equal-power tetap persis resep anti-jeda.

Perbaikan jeda loop 60 dtk (resep CROSSFADE-LOOP-ANTI-JEDA.md,
perintah Jo 2026-12-15 "pasang sekarang"):
1. Crossfade 2,0 dtk EQUAL-POWER (sin/cos) di PCM, bobot sama L/R
   (linked-stereo). Linear dilarang: dip -3 dB sistematis di tengah.
2. TANPA fade di ujung file. Fade 50 ms lama = lubang level
   -20 s/d -30 dB tiap putaran, penyebab jeda kasar.
3. Loopify di PCM sebelum encode: material S=62 dtk bed penuh,
   Y = [xfade_eq(S[60:62] -> S[0:2]), S[2:60]] = tepat 60,0 dtk
   (2.880.000 sampel @48 kHz). Sambungan 60->0 adalah sampel
   berurutan asli S[59,999..] -> S[60], bukan lompatan.
4. Antiphase diperbaiki: stereo dari mid/side terkendali
   (L=mid+side*g, R=mid-side*g, side dari offset 7 dtk sumber sama,
   TANPA roll/wrap yang memutus side di tengah file), bukan kanal
   R offset penuh tak berkorelasi. Mono fold = mid persis.
   Gate QC: korelasi L/R >= 0,5, side/mid <= -6 dB,
   rugi mono fold >= -1,5 dB. Gagal = berhenti, tidak kirim file.
5. Mastering bypass-first (standar jernih Jo): tanpa HPSS/dehiss/
   lowpass/EQ potong/kompresor bed di api; letusan keras saja
   dijinakkan surgical (cap 8 dB, ambang 10 dB, linked-stereo);
   hujan sedikit super lembut -20 dB di bawah api, lowpass hanya
   di lapisan hujan. Gain loudness LINEAR di PCM ke -22,5 LUFS.
6. PCM final ditulis raw f32le; encode AAC HANYA SEKALI di mux
   akhir render_seamless_v6.py. Tidak ada encode-decode per segmen,
   tidak ada m4a antara.

Sumber CC0: api RyanKingArt 717579, hujan ckjzam 457153.
Sumber api hanya 60,8 dtk dan hujan 44,3 dtk: bed panjang dibangun
dari segmen offset beda disambung equal-power 2 dtk di PCM
(Resep A/B dokumen crossfade), kepala pelan sumber dibuang.
"""
import json, re, subprocess
import numpy as np

SR = 48000
XF = 2.0          # crossfade detik, equal-power
DUR = 60.0        # durasi loop final
LUFS_TARGET = -23.0
TP_MAX = -3.5


def decode(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-map", "0:a:0",
                          "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).astype(np.float64)


def eq_weights(n):
    """Bobot equal-power: w_out=cos, w_in=sin, daya total konstan."""
    t = (np.arange(n) + 0.5) / n
    return np.cos(t * np.pi / 2), np.sin(t * np.pi / 2)


def join_equal_power(segs, xf=XF):
    """Sambung segmen (n, ch) overlap xf detik equal-power."""
    f = int(xf * SR)
    w_out, w_in = eq_weights(f)
    out = segs[0].copy()
    for seg in segs[1:]:
        assert len(seg) > f and len(out) > f
        zone = out[-f:] * w_out[:, None] + seg[:f] * w_in[:, None]
        out = np.vstack([out[:-f], zone, seg[f:]])
    return out


def build_bed(x, need_s, seg_s, offsets_s):
    """Bed panjang dari segmen offset beda, sambung equal-power 2 dtk.
    Segmen tidak boleh wrap ujung sumber (wrap = putus di tengah)."""
    seg_n = int(seg_s * SR)
    segs = []
    total = 0
    i = 0
    while total < need_s * SR:
        off = int(offsets_s[i % len(offsets_s)] * SR)
        assert off + seg_n <= len(x), \
            f"segmen offset {offsets_s[i % len(offsets_s)]}s+{seg_s}s melebihi sumber {len(x)/SR:.1f}s"
        segs.append(x[off:off + seg_n])
        total = seg_n + i * (seg_n - int(XF * SR))
        i += 1
        assert i <= 8, "terlalu banyak segmen"
    bed = join_equal_power(segs)
    return bed[:int(need_s * SR)]


def rolling_median(a, win):
    pad = win // 2
    ap = np.pad(a, (pad, pad), mode="edge")
    return np.median(np.lib.stride_tricks.sliding_window_view(ap, win), axis=1)


def surgical_duck(x, cap_db=8.0, ambang_db=10.0, max_gr=14.0):
    """Jinakkan HANYA letusan crest > ambang sampai plafon cap di atas
    bed lokal (lookahead 3 ms, linked-stereo). Di bawah ambang gain
    persis 1,0 — bed tidak disentuh (bypass-first jernih)."""
    hop = SR // 500  # blok 2 ms
    n = len(x) // hop
    seg = x[:n * hop].reshape(n, hop, 2)
    env_db = 20 * np.log10(np.abs(seg).max(axis=(1, 2)) + 1e-9)
    bed = rolling_median(env_db, 1001)
    crest = env_db - bed
    excess = np.where(crest > ambang_db, crest - cap_db, 0.0)
    gr = -np.minimum(max_gr, excess)
    la = 2
    gr_la = np.minimum.reduce([np.roll(gr, -k) for k in range(la + 1)])
    gr_la[-la:] = gr[-la:]
    out = np.empty_like(gr_la)
    prev, alpha = 0.0, 1 - np.exp(-2.0 / 70.0)
    for i, g in enumerate(gr_la):
        prev = g if g < prev else prev + (g - prev) * alpha
        out[i] = prev
    gain = np.repeat(10 ** (out / 20), hop)
    k = 48
    gain = np.convolve(np.pad(gain, (k // 2, k // 2), mode="edge"),
                       np.ones(k) / k, mode="valid")[:len(gain)]
    y = x[:len(gain)] * gain[:, None]
    info = {
        "blok_tersentuh_di_atas_0p5db_persen": round(float((out < -0.5).mean() * 100), 2),
        "gain_reduction_maks_db": round(float(-out.min()), 1),
        "blok_tidak_disentuh_persen": round(float((out >= -0.05).mean() * 100), 1),
    }
    return y, info


def lowpass_only(x, freq):
    """Lowpass HANYA lapisan hujan, tidak pernah untuk api."""
    p = subprocess.run(["ffmpeg", "-v", "error", "-f", "f32le", "-ar", str(SR),
                        "-ac", "2", "-i", "-", "-af", f"lowpass=f={freq}",
                        "-f", "f32le", "-"],
                       input=x.astype(np.float32).tobytes(),
                       capture_output=True, check=True)
    return np.frombuffer(p.stdout, dtype=np.float32).reshape(-1, 2).astype(np.float64)


def band_db(x, lo, hi):
    m = x.mean(1)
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
        c, last = 0, -999
        for i, v in enumerate(crest > thr):
            if v and i - last > 30:
                c += 1
                last = i
        return c

    L, R = x[:, 0], x[:, 1]
    mid, side = (L + R) / 2, (L - R) / 2
    rms = lambda a: float(np.sqrt((a ** 2).mean()))
    mono_loss = 20 * np.log10(rms(mid) / ((rms(L) + rms(R)) / 2) + 1e-12)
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
            20 * np.log10(rms(side) / (rms(mid) + 1e-12) + 1e-12)), 1),
        "mono_fold_rugi_db": round(float(mono_loss), 2),
    }


def loopify(s, dur=DUR, xf=XF):
    """S = dur+xf detik bed penuh -> Y tepat dur detik, seam kontinu.
    TANPA fade ujung."""
    n, f = int(dur * SR), int(xf * SR)
    assert len(s) == n + f, f"material {len(s)} sampel, harus {n + f}"
    w_out, w_in = eq_weights(f)
    y = np.empty((n, 2), dtype=np.float64)
    y[:f] = s[n:n + f] * w_out[:, None] + s[:f] * w_in[:, None]
    y[f:] = s[f:n]
    return y


def seam_qc(y):
    """Ukur seam wrap 60->0 + zona crossfade vs bed (gerbang dokumen)."""
    def rms_db(a):
        return float(20 * np.log10(np.sqrt((a ** 2).mean()) + 1e-12))
    hop = SR // 10  # jendela bed 100 ms
    n = len(y) // hop
    bed_rms = np.array([rms_db(y[i * hop:(i + 1) * hop]) for i in range(n)])
    bed_med = float(np.median(bed_rms))
    hasil = {"bed_rms_median_dbfs": round(bed_med, 2)}
    for ms in (25, 50, 100):
        w = int(SR * ms / 1000)
        wrap = np.vstack([y[-w:], y[:w]])
        hasil[f"seam_rms_pm{ms}ms_db_dari_bed"] = round(rms_db(wrap) - bed_med, 2)
    # profil zona crossfade 0-2 dtk, jendela 50 ms
    w = SR // 20
    zona = np.array([rms_db(y[i * w:(i + 1) * w]) for i in range(int(XF * SR) // w)])
    hasil["zona_xfade_median_db_dari_bed"] = round(float(np.median(zona) - bed_med), 2)
    hasil["zona_xfade_dip_terdalam_db_dari_bed"] = round(float(zona.min() - bed_med), 2)
    # lompatan sampel di seam vs delta alami interior
    delta = np.abs(np.diff(y, axis=0)).max(axis=1)
    hasil["lompatan_sampel_seam"] = round(float(np.abs(y[0] - y[-1]).max()), 4)
    hasil["delta_interior_p99"] = round(float(np.percentile(delta, 99)), 4)
    hasil["delta_interior_maks"] = round(float(delta.max()), 4)
    return hasil


def loudness_pcm(x):
    """Ukur LUFS/TP di PCM (null, bukan encode) untuk gain linear."""
    p = subprocess.run(["ffmpeg", "-hide_banner", "-f", "f32le", "-ar", str(SR),
                        "-ac", "2", "-i", "-", "-af", "loudnorm=print_format=json",
                        "-f", "null", "-"],
                       input=x.astype(np.float32).tobytes(),
                       capture_output=True)
    err = p.stderr.decode("utf-8", "replace")
    d = json.loads(re.search(r"\{[^{}]*\"input_i\"[^{}]*\}", err, re.S).group(0))
    return float(d["input_i"]), float(d["input_tp"]), float(d["input_lra"])


def build(api_path, hujan_path):
    """-> (pcm float32 tepat 60,0 dtk siap encode AAC sekali, qc dict)"""
    api_src = decode(api_path)
    mono_src = api_src.mean(axis=1, keepdims=True)  # sumber mono, jujur
    # Bed mono 100 dtk: segmen 40 dtk offset 5/17/11 (beda hari1),
    # join eq-power 2 dtk. Kepala pelan sumber (offset<3) tidak dipakai.
    # Bed lebih panjang dari kebutuhan supaya titik seam bisa dipilih
    # yang paling rata dan side offset 23 tanpa wrap.
    bed = build_bed(mono_src, need_s=100, seg_s=40, offsets_s=[5, 17, 11])[:, 0]
    # Stereo mid/side 77 dtk; side dari offset +23 dtk TANPA wrap
    # (racikan hari2): side memakai bed[23:100] asli, tidak ada putus
    # roll di tengah file.
    mid = bed[:77 * SR]
    side = (bed[:77 * SR] - bed[23 * SR:100 * SR]) / 2
    g = 10 ** (-14 / 20) * 2  # side/mid target -14 dB (racikan hari2)
    api = np.column_stack([mid + side * g, mid - side * g])
    api, duck = surgical_duck(api, cap_db=7.5, ambang_db=9.5)
    assert len(api) == 77 * SR

    hujan_src = decode(hujan_path)
    hujan = build_bed(hujan_src, need_s=77, seg_s=34, offsets_s=[4, 8, 2])
    hujan, _ = surgical_duck(hujan, cap_db=6.0, ambang_db=7.0)
    hujan = lowpass_only(hujan, 7000)[:77 * SR]
    rms = lambda a: float(np.sqrt((a ** 2).mean()))
    g_hujan = rms(api) * 10 ** (-22 / 20) / (rms(hujan) + 1e-12)  # hari2: -22 dB
    s_full = api + hujan * g_hujan

    # Pilih titik mulai material S=62 dtk yang seam-nya paling rata:
    # kretek yang kebetulan tepat di titik seam membuat RMS seam naik
    # +3 dB (aksen tiap menit) — digeser, bukan ditambal fade.
    terbaik = None
    for t0 in np.arange(0, 15.01, 0.25):
        s = s_full[int(t0 * SR):int(t0 * SR) + 62 * SR]
        y_c = loopify(s)
        sm = seam_qc(y_c)
        skor = (sum(max(0.0, abs(sm[f"seam_rms_pm{ms}ms_db_dari_bed"]) - 1.0)
                    for ms in (25, 50, 100))
                + max(0.0, -sm["zona_xfade_dip_terdalam_db_dari_bed"] - 3.5)
                + abs(sm["zona_xfade_median_db_dari_bed"]))
        if terbaik is None or skor < terbaik[0]:
            terbaik = (skor, float(t0), y_c)
    _, t0_pilih, y = terbaik
    assert len(y) == int(DUR * SR) == 2880000

    # Gain loudness LINEAR di PCM, sekali. TP dijaga linear, bukan limiter.
    i0, tp0, _ = loudness_pcm(y)
    trim = LUFS_TARGET - i0
    if tp0 + trim > TP_MAX:
        trim = TP_MAX - tp0
    y = y * 10 ** (trim / 20)
    lufs, tp, lra = loudness_pcm(y)

    qc = {
        "standar": "bersih bening merdu stereo, seamless equal-power 2dtk, tanpa fade ujung",
        "sampel_pcm": len(y), "durasi_pcm_dtk": len(y) / SR,
        "crossfade_dtk": XF, "kurva": "equal-power sin/cos linked-stereo",
        "titik_mulai_material_dtk": t0_pilih,
        "fade_ujung": "TIDAK ADA",
        "trim_linear_db": round(trim, 2), "lufs_pcm": lufs,
        "true_peak_pcm_dbtp": tp, "lra_pcm": lra,
        **duck, "sesudah": stats(y), "seam": seam_qc(y),
    }
    # Gerbang keras: gagal satu = berhenti sebelum encode.
    st, sm = qc["sesudah"], qc["seam"]
    gagal = []
    if st["stereo_korelasi"] < 0.5:
        gagal.append(f"antiphase: korelasi {st['stereo_korelasi']} < 0,5")
    if st["stereo_side_di_bawah_mid_db"] > -6:
        gagal.append(f"antiphase: side/mid {st['stereo_side_di_bawah_mid_db']} dB > -6")
    if st["mono_fold_rugi_db"] < -1.5:
        gagal.append(f"antiphase: mono fold rugi {st['mono_fold_rugi_db']} dB < -1,5")
    for ms in (25, 50, 100):
        v = sm[f"seam_rms_pm{ms}ms_db_dari_bed"]
        if abs(v) > 2:
            gagal.append(f"seam RMS ±{ms}ms {v} dB dari bed (batas ±2)")
    if abs(sm["zona_xfade_median_db_dari_bed"]) > 1:
        gagal.append(f"zona xfade median {sm['zona_xfade_median_db_dari_bed']} dB (batas ±1)")
    if sm["zona_xfade_dip_terdalam_db_dari_bed"] < -4.5:
        gagal.append(f"zona xfade dip {sm['zona_xfade_dip_terdalam_db_dari_bed']} dB (batas -4,5)")
    if sm["lompatan_sampel_seam"] > max(0.08, 4 * sm["delta_interior_p99"]):
        gagal.append(f"lompatan seam {sm['lompatan_sampel_seam']} terlalu besar")
    if st["letusan_di_atas_10db_per_menit"] != 0:
        gagal.append(f"letusan keras {st['letusan_di_atas_10db_per_menit']}/menit")
    qc["gerbang_gagal"] = gagal
    print(json.dumps(qc, indent=1), flush=True)
    if gagal:
        raise SystemExit("STOP QC seamless gagal: " + "; ".join(gagal))
    return y.astype(np.float32), qc
