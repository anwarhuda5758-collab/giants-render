# GitHub Actions PRO — Render Paralel + QC + Mastering Jernih

Standar Jo: bersih, bening, merdu, stereo. Mastering dulu, baru gabung
footage. Render 1 file 1 job, paralel matrix.

## Isi
- `render-pro.yml.txt` — workflow matrix (tempel sekali oleh owner sebagai
  `.github/workflows/render-pro.yml` via web UI; Muse GitHub App tanpa
  izin Workflows). Input `daftar` JSON: 1 file 1 job, max-parallel 6,
  fail-fast false, cache pip + cache apt ffmpeg, artifact per file
  `render-pro-<file>` (MP4 + QC JSON), ringkasan QC di Step Summary,
  permissions contents:read, tanpa secret.
- `render-pro.sh` — jalanin script render 1 file lalu QC Pro gate.
  Gagal QC = job merah, artifact tetap ter-upload untuk diperiksa.
- `tools/mastering_jernih.py` — mastering bypass-first: tanpa separasi,
  tanpa dehiss, tanpa lowpass di api; letusan keras saja dijinakkan
  surgical; stereo asli dijaga; hujan sedikit super lembut opsional.
- `tools/qc_pro.py` — QC otomatis: 1280x720 25fps, keyframe <=2,2 dtk,
  bitrate 2200-3800 kbps, stereo 48kHz, LUFS -25..-20, true-peak
  <=-3 dBTP, letusan keras crest>10dB 0/menit, crest maks <=9,5 dB,
  desis >=8 dB di bawah kretek, detail bening 4-10k >=-18 dB,
  korelasi stereo <0,999. Dikalibrasi ke preview jernih yang disetujui
  Jo 2026-12-15 (lolos semua: LUFS -22,51, crest maks 8,53 dB).
- `tools/requirements.txt` — numpy + Pillow terpin (PyPI resmi).

## Keamanan
Hanya action resmi GitHub (checkout/cache/setup-python/upload-artifact).
Tidak ada install dari sumber tak dikenal, tidak ada secret/Stream Key.
Paket pip terpin versi; cek virus sebelum install apa pun di mesin lokal.

## Cara pakai
1. Owner tempel `render-pro.yml.txt` jadi `.github/workflows/render-pro.yml`.
2. Actions → Render Pro Paralel → Run workflow → daftar JSON default
   hari2-7, atau ganti daftar file/script lain.
3. Unduh artifact per file, baca QC JSON. Preview disetujui Jo dulu
   sebelum naik live/upload.
