#!/usr/bin/env python3
"""Bersih Video Otomatis: potong hening + normalisasi volume."""
import argparse, os, re, subprocess, sys, tempfile

def run(cmd):
    print("+", " ".join(cmd)); subprocess.run(cmd, check=True)

def durasi(path):
    out = subprocess.check_output(["ffprobe","-v","error","-show_entries","format=duration",
        "-of","csv=p=0", path]).decode().strip()
    return float(out)

def unduh(url, folder):
    out = os.path.join(folder, "sumber.%(ext)s")
    run([sys.executable, "-m", "yt_dlp","-f","bv*+ba/b","--merge-output-format","mp4","-o",out,url])
    for f in os.listdir(folder):
        if f.startswith("sumber."):
            return os.path.join(folder, f)
    sys.exit("Unduhan gagal.")

def segmen_bersuara(path, ambang, jeda):
    p = subprocess.run(["ffmpeg","-i",path,"-af",
        f"silencedetect=noise={ambang}dB:d={jeda}","-f","null","-"],
        capture_output=True, text=True)
    total = durasi(path); diam = []; mulai = None
    for line in p.stderr.splitlines():
        m = re.search(r"silence_start: ([\d.]+)", line)
        if m: mulai = float(m.group(1))
        m = re.search(r"silence_end: ([\d.]+)", line)
        if m and mulai is not None:
            diam.append((mulai, float(m.group(1)))); mulai = None
    if mulai is not None: diam.append((mulai, total))
    segmen = []; kursor = 0.0
    for a, b in diam:
        if a - kursor > 0.15: segmen.append((kursor, a))
        kursor = max(kursor, b)
    if total - kursor > 0.15: segmen.append((kursor, total))
    return segmen, total

def main():
    ap = argparse.ArgumentParser(description="Potong hening + normalisasi volume video.")
    ap.add_argument("sumber"); ap.add_argument("--out", default="video-bersih.mp4")
    ap.add_argument("--ambang", type=float, default=-35)
    ap.add_argument("--jeda", type=float, default=0.6)
    ap.add_argument("--tanpa-potong", action="store_true")
    ap.add_argument("--tanpa-audio", action="store_true")
    a = ap.parse_args()
    with tempfile.TemporaryDirectory() as tmp:
        src = unduh(a.sumber, tmp) if a.sumber.startswith("http") else a.sumber
        if not os.path.exists(src): sys.exit(f"Berkas tidak ditemukan: {src}")
        audio = [] if a.tanpa_audio else ["-af","loudnorm=I=-14:TP=-1.5:LRA=11"]
        if a.tanpa_potong:
            run(["ffmpeg","-y","-v","error","-i",src,*audio,"-c:v","copy",a.out])
            print(f"Selesai: {a.out} (volume dinormalisasi)"); return
        segmen, total = segmen_bersuara(src, a.ambang, a.jeda)
        if not segmen: sys.exit("Seluruh video terdeteksi hening. Coba --ambang lebih rendah, mis. -45.")
        potongan = []
        for i,(s,e) in enumerate(segmen):
            f = os.path.join(tmp, f"seg{i:03d}.mp4")
            run(["ffmpeg","-y","-v","error","-ss",f"{s:.3f}","-to",f"{e:.3f}","-i",src,
                 "-c:v","libx264","-preset","veryfast","-c:a","aac",f])
            potongan.append(f)
        daftar = os.path.join(tmp,"daftar.txt")
        open(daftar,"w").write("".join(f"file '{f}'\n" for f in potongan))
        run(["ffmpeg","-y","-v","error","-f","concat","-safe","0","-i",daftar,
             *audio,"-c:v","copy","-c:a","aac",a.out])
        baru = durasi(a.out)
        print(f"Selesai: {a.out} | durasi {total:.1f}s -> {baru:.1f}s | {len(segmen)} segmen bersuara")

if __name__ == "__main__":
    main()
