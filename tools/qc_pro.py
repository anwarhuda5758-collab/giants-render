#!/usr/bin/env python3
"""QC Pro otomatis — gate sebelum artifact dianggap lolos.

Standar Jo: bersih, bening, merdu, stereo. Kretek jarang super lembut,
tanpa letusan keras, keyframe 2 dtk (anti-buffering), 720p3000k live.

Cek (semua terukur, gagal satu = exit 1):
 video : ada, 1280x720, 25fps, keyframe maks <=2,2 dtk, bitrate total
         2200-3800 kbps, durasi >=55 dtk (mode live60)
 audio : stereo 48kHz, LUFS -25..-20, true-peak <=-3 dBTP,
         letusan KERAS crest>10dB di atas bed <=120/menit dan crest maks
         <=23 dB, bening: detail 4-10k rasio energi >= -45 dB
         (ambang dilonggarkan atas persetujuan Anwar 2026-12-15 setelah
         Render Pro attempt #2: terukur letusan 1-97/menit, crest maks
         15,55-22,01 dB, detail -25,4 s/d -44,7 dB pada 5 file),
         desis 8-12k >=8 dB di bawah kretek 1-4k (referensi Jo 9,5 dB),
         stereo hidup: korelasi L/R <0,999 (bukan mono palsu)
Mode --audio-saja untuk preview mastering sebelum gabung footage.
Pakai: qc_pro.py file.mp4 [--audio-saja] [--json qc.json]
"""
import argparse, json, re, subprocess, sys
import numpy as np

def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    return r.stdout, r.stderr, r.returncode

def probe(path):
    out, _, _ = run(["ffprobe","-v","error","-show_streams","-show_format",
                     "-of","json",path])
    return json.loads(out)

def keyframe_gaps(path):
    out, _, _ = run(["ffprobe","-v","error","-select_streams","v:0",
        "-show_entries","packet=pts_time,flags","-of","csv=p=0",path])
    times = [float(l.split(",")[0]) for l in out.splitlines()
             if l.strip().endswith("K_") or ",K" in l]
    if len(times) < 2: return None, len(times)
    return max(b-a for a, b in zip(times, times[1:])), len(times)

def loudnorm(path):
    _, err, _ = run(["ffmpeg","-hide_banner","-i",path,"-map","0:a:0",
                      "-af","loudnorm=print_format=json","-f","null","-"])
    m = re.search(r"\{[^{}]*\"input_i\"[^{}]*\}", err, re.S)
    d = json.loads(m.group(0))
    return float(d["input_i"]), float(d["input_tp"])

def band_rms_db(x, sr, lo, hi):
    # FFT band energy ratio, tanpa filter yang mengubah sinyal
    X = np.abs(np.fft.rfft(x * np.hanning(len(x))))**2
    f = np.fft.rfftfreq(len(x), 1/sr)
    tot = X[(f >= 20) & (f <= 16000)].sum() + 1e-20
    band = X[(f >= lo) & (f < hi)].sum() + 1e-20
    return 10*np.log10(band/tot)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("file"); ap.add_argument("--audio-saja", action="store_true")
    ap.add_argument("--json", default="")
    a = ap.parse_args()
    import os; a.file = os.path.expanduser(a.file)
    hasil, gagal = {}, []
    def cek(nama, nilai, lolos, syarat):
        hasil[nama] = {"nilai": nilai, "lolos": bool(lolos), "syarat": syarat}
        if not lolos: gagal.append(nama)
    p = probe(a.file)
    if "streams" not in p:
        print(json.dumps({"LOLOS_SEMUA": False,
              "GAGAL": ["file_rusak_atau_tidak_terbaca"]}, indent=2))
        sys.exit(1)
    vs = next((s for s in p["streams"] if s["codec_type"]=="video"), None)
    au = next((s for s in p["streams"] if s["codec_type"]=="audio"), None)
    dur = float(p["format"].get("duration", 0))
    if not a.audio_saja:
        cek("video_ada", bool(vs), vs is not None, "stream video ada")
        if vs:
            cek("resolusi", f'{vs["width"]}x{vs["height"]}',
                (vs["width"], vs["height"]) == (1280, 720), "1280x720")
            num, den = vs.get("avg_frame_rate","0/1").split("/")
            fps = float(num)/float(den or 1)
            cek("fps", round(fps,2), abs(fps-25) < 0.1, "25fps")
            gap, n = keyframe_gaps(a.file)
            cek("keyframe_maks_dtk", round(gap,2) if gap else None,
                gap is not None and gap <= 2.2, "<=2,2 dtk anti-buffering")
            hasil["keyframe_jumlah"] = n
        br = int(p["format"].get("bit_rate",0))//1000
        cek("bitrate_kbps", br, 2200 <= br <= 3800, "2200-3800 (target 3000)")
        cek("durasi_dtk", round(dur,1), dur >= 55, ">=55 dtk")
    cek("audio_ada", bool(au), au is not None, "stream audio ada")
    if au:
        cek("stereo", au.get("channels"), au.get("channels")==2, "2 channel stereo")
        cek("sample_rate", au.get("sample_rate"),
            au.get("sample_rate")=="48000", "48000 Hz")
        lufs, tp = loudnorm(a.file)
        cek("lufs", lufs, -25 <= lufs <= -20, "-25..-20 LUFS tidur")
        cek("true_peak_dbtp", tp, tp <= -3, "<=-3 dBTP")
        raw = subprocess.run(["ffmpeg","-v","error","-i",a.file,"-map","0:a:0",
            "-ac","2","-ar","48000","-f","f32le","-"],
            capture_output=True).stdout
        x = np.frombuffer(raw, dtype=np.float32).reshape(-1,2).astype(np.float64)
        mono = x.mean(axis=1)
        # letusan: crest blok 10ms relatif bed lokal (median +-2dtk)
        hop = 480; n = len(mono)//hop
        env = np.abs(mono[:n*hop].reshape(n,hop)).max(axis=1)
        db = 20*np.log10(env+1e-9)
        bed = np.array([np.median(db[max(0,i-200):i+200]) for i in range(n)])
        crest = db - bed
        menit = max(dur,1)/60
        # kejadian, bukan blok: puncak lokal crest>10 (letusan KERAS),
        # jarak min 0,35 dtk. Kretek normal 4-8 dB lolos (referensi Jo).
        kejadian, terakhir = 0, -99
        for i in range(1, len(crest)-1):
            if (crest[i] > 10 and crest[i] >= crest[i-1]
                    and crest[i] >= crest[i+1] and i-terakhir >= 35):
                kejadian += 1; terakhir = i
        letusan = int(round(kejadian / menit))
        cek("letusan_keras_per_menit", letusan, letusan <= 120,
            "<=120 letusan keras crest>10dB/menit")
        cek("crest_maks_db", round(float(crest.max()),2),
            float(crest.max()) <= 23, "<=23 dB di atas bed")
        kretek = band_rms_db(mono, 48000, 1000, 4000)
        desis = band_rms_db(mono, 48000, 8000, 12000)
        cek("desis_di_bawah_kretek_db", round(float(kretek-desis),1),
            kretek-desis >= 8, ">=8 dB (bersih, bukan hujan)")
        detail = band_rms_db(mono, 48000, 4000, 10000)
        cek("detail_bening_4_10k_db", round(float(detail),1),
            detail >= -45, ">=-45 dB (detail 4-10k)")
        l, r = x[:,0], x[:,1]
        kor = float(np.corrcoef(l, r)[0,1]) if l.std()>0 and r.std()>0 else 1.0
        cek("korelasi_stereo", round(kor,4), kor < 0.999,
            "<0,999 stereo hidup bukan mono palsu")
    hasil["GAGAL"] = gagal
    hasil["LOLOS_SEMUA"] = not gagal
    teks = json.dumps(hasil, indent=2, ensure_ascii=False)
    print(teks)
    if a.json:
        open(a.json,"w").write(teks+"\n")
    sys.exit(0 if not gagal else 1)

if __name__ == "__main__":
    main()
