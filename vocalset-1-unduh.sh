#!/usr/bin/env bash
# vocalset-1-unduh.sh — Unduh VocalSet (CC BY 4.0) + siapkan dataset RVC 40 kHz mono
# Dirancang untuk GitHub Actions (ubuntu-latest). JANGAN jalankan unduhan 2,1 GB di lokal/VPS.
#
# Sumber (safety-check 2026-12-15):
#   VocalSet: A Singing Voice Dataset — Wilkins, Seetharaman, Wahl, Pardo (ISMIR 2018)
#   DOI: https://zenodo.org/doi/10.5281/zenodo.1193957  (versi 1.0)
#   Lisensi: CC BY 4.0 (wajib atribusi, boleh komersial, boleh turunan/model)
#   File: VocalSet.zip 2,1 GB, MD5 c44f60d34b8724b9a6f6d15e0a3158a9
#   Isi: 10,1 jam, 20 penyanyi profesional (9 wanita f1-f9, 11 pria), ~3.560 WAV
#        a cappella: scales, arpeggios, long tones, excerpts, 17 teknik vokal.
#
# Pilihan penyanyi: default SINGER=auto -> skrip menginventaris semua f1-f9,
#   menghitung durasi "bersih" (teknik non-ekstrem), memilih yang terbanyak.
#   Kandidat utama/fallback: f8 (mezzo-soprano, rentang paling dekat vokal
#   dangdut wanita; f5 juga mezzo, sisanya soprano). Paksa pilihan: SINGER=f8
#
# Contoh step GitHub Actions (workflow dibuat/dispatch terpisah, bukan di sini):
#   - run: sudo apt-get update && sudo apt-get install -y ffmpeg unzip
#   - run: bash vocalset-1-unduh.sh
#     env: { SINGER: auto }
#   - uses: actions/upload-artifact@v4
#     with: { name: dataset-rvc-vocalset, path: "out/*.zip" }
set -euo pipefail

SINGER="${SINGER:-auto}"                 # auto | f1..f9
WORK="${WORK:-$PWD/vocalset-work}"
OUT="${OUT:-$PWD/out}"
URL="https://zenodo.org/records/1193957/files/VocalSet.zip?download=1"
MD5_EXPECTED="c44f60d34b8724b9a6f6d15e0a3158a9"
SEG_SECONDS="${SEG_SECONDS:-10}"         # potong maks 10 dtk (standar RVC 3-10 dtk)
MIN_SECONDS="${MIN_SECONDS:-2}"          # buang potongan < 2 dtk

for bin in curl unzip ffmpeg ffprobe python3 md5sum; do
  command -v "$bin" >/dev/null || { echo "ERROR: $bin tidak ada. Di GH Actions: sudo apt-get install -y ffmpeg unzip" >&2; exit 1; }
done
mkdir -p "$WORK" "$OUT"
cd "$WORK"

# --- 1. Unduh (resume + retry) lalu verifikasi MD5 sebelum ekstrak apa pun ---
if [ ! -f VocalSet.zip ] || ! echo "$MD5_EXPECTED  VocalSet.zip" | md5sum -c - >/dev/null 2>&1; then
  echo ">> Unduh VocalSet.zip (~2,1 GB) dari Zenodo..."
  curl -L --fail --retry 5 --retry-delay 10 -C - -o VocalSet.zip "$URL"
fi
echo "$MD5_EXPECTED  VocalSet.zip" | md5sum -c -
ls -lh VocalSet.zip

# --- 2. Safety: tolak path traversal / file eksekutabel di dalam zip ---
if unzip -Z1 VocalSet.zip | grep -Eq '(^/|\.\./|\.(sh|exe|dll|so|bat|ps1)$)'; then
  echo "ERROR: isi zip mencurigakan, berhenti." >&2; exit 1
fi
rm -rf raw && mkdir raw
unzip -q VocalSet.zip -d raw
echo ">> Total WAV: $(find raw -iname '*.wav' | wc -l)"

# --- 3. Inventaris f1-f9, ranking durasi bersih, pilih 1, prep RVC 40k mono ---
SINGER="$SINGER" SEG_SECONDS="$SEG_SECONDS" MIN_SECONDS="$MIN_SECONDS" OUT="$OUT" python3 - <<'PY'
import csv, os, re, subprocess, sys
from collections import defaultdict
from pathlib import Path

# Teknik yang DIBUANG untuk RVC (berisik/ekstrem, merusak timbre model):
EXCLUDE = ("breathy", "vocal_fry", "vocal fry", "fry", "inhaled",
           "lip_trill", "lip trill", "trillo", "trill", "spoken", "belt")
singer_re = re.compile(r"(?:female|f)\s?([1-9])\b", re.I)

def duration(p):
    r = subprocess.run(["ffprobe","-v","error","-show_entries","format=duration",
                        "-of","csv=p=0",str(p)], capture_output=True, text=True)
    try: return float(r.stdout.strip())
    except ValueError: return 0.0

files = defaultdict(list)   # fN -> [(path, dur, clean)]
for p in sorted(Path("raw").rglob("*.wav")) + sorted(Path("raw").rglob("*.WAV")):
    m = singer_re.search(str(p).lower())
    if not m: continue
    sid = f"f{m.group(1)}"
    clean = not any(x in str(p).lower() for x in EXCLUDE)
    files[sid].append((p, duration(p), clean))

if not files:
    sys.exit("ERROR: tidak ada WAV f1-f9 ditemukan; cek struktur zip.")

print(f"{'penyanyi':<9}{'file':>6}{'total':>10}{'bersih':>10}")
rank = []
for sid in sorted(files):
    tot = sum(d for _, d, _ in files[sid])
    cln = sum(d for _, d, c in files[sid] if c)
    rank.append((cln, sid))
    print(f"{sid:<9}{len(files[sid]):>6}{tot/60:>8.1f}m{cln/60:>8.1f}m")

want = os.environ.get("SINGER", "auto").lower()
chosen = max(rank)[1] if want == "auto" else want
if chosen not in files:
    sys.exit(f"ERROR: SINGER={chosen} tidak ada di dataset.")
print(f">> Terpilih: {chosen} (mode={want})")

out = Path(os.environ["OUT"]) / f"dataset-rvc-vocalset-{chosen}-40k"
out.mkdir(parents=True, exist_ok=True)
seg, minsec = os.environ["SEG_SECONDS"], os.environ["MIN_SECONDS"]
rows, kept_sec, n = [], 0.0, 0
for p, dur, clean in files[chosen]:
    if not clean or dur < float(minsec):
        continue
    n += 1
    tmp = Path("tmp_clean.wav")
    # Bersihkan: highpass 70Hz, buang senyap awal/akhir, normalisasi -16 LUFS,
    # resample 40 kHz mono 16-bit (format training RVC v2).
    subprocess.run(["ffmpeg","-y","-v","error","-i",str(p),
        "-af","highpass=f=70,silenceremove=start_periods=1:start_threshold=-45dB,"
              "areverse,silenceremove=start_periods=1:start_threshold=-45dB,areverse,"
              "loudnorm=I=-16:TP=-1.5:LRA=11",
        "-ar","40000","-ac","1","-c:a","pcm_s16le",str(tmp)], check=True)
    d = duration(tmp)
    if d < float(minsec):
        continue
    # Potong maks SEG_SECONDS per klip.
    subprocess.run(["ffmpeg","-y","-v","error","-i",str(tmp),
        "-f","segment","-segment_time",seg,"-reset_timestamps","1",
        "-ar","40000","-ac","1","-c:a","pcm_s16le",
        str(out / f"{chosen}_{n:04d}_%03d.wav")], check=True)
    for clip in sorted(out.glob(f"{chosen}_{n:04d}_*.wav")):
        cd = duration(clip)
        if cd < float(minsec):
            clip.unlink(); continue
        kept_sec += cd
        rows.append([clip.name, f"{cd:.2f}", str(p)])

with open(out / "manifest.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["file","durasi_detik","sumber"]); w.writerows(rows)
(out / "ATTRIBUTION.txt").write_text(
    "Dataset turunan dari VocalSet: A Singing Voice Dataset\n"
    "Julia Wilkins, Prem Seetharaman, Alison Wahl, Bryan Pardo (ISMIR 2018)\n"
    "DOI: 10.5281/zenodo.1193957 — Lisensi CC BY 4.0\n"
    "https://creativecommons.org/licenses/by/4.0/\n"
    f"Perubahan: dipilih penyanyi {chosen}, teknik ekstrem dibuang, senyap dipotong,\n"
    "dinormalisasi, dipotong <=10 dtk, diresample 40 kHz mono untuk training RVC.\n")
summary = (f"penyanyi={chosen}\nklip={len(rows)}\ndurasi_bersih_menit={kept_sec/60:.1f}\n"
           f"format=40000Hz mono pcm_s16le\n")
(out / "ringkasan.txt").write_text(summary)
print(summary)
if kept_sec < 600:
    print("PERINGATAN: data bersih <10 menit, RVC berisiko kurang data.", file=sys.stderr)
PY

# --- 4. Paketkan artifact ---
cd "$OUT"
for d in dataset-rvc-vocalset-*-40k; do
  [ -d "$d" ] || continue
  zip -qr "$d.zip" "$d"
  sha256sum "$d.zip" | tee "$d.zip.sha256"
  ls -lh "$d.zip"; cat "$d/ringkasan.txt"
done
echo ">> Selesai. Upload $OUT/*.zip sebagai artifact GitHub Actions."
