# Pindah Semua ke GitHub Actions Pro — Aturan Jo (2026-12-15)

RAM mesin lokal mepet (7,8 GB, tersedia ±125 MB saat diperiksa).
Keputusan Jo: pindah semua ke GitHub Actions Pro sekarang.

## Yang WAJIB di GitHub Actions (runner Jo, repo giants-render)
- Render video apa pun (footage, loop, Shorts, album, 60 dtk s/d berjam-jam).
- Mastering suara berat / lama (mastering dulu, preview audio, baru gabung footage).
- Encode ulang, upscale, QC frame-per-frame yang memakai ffmpeg/python berat.
- Scan virus ClamAV file/skill baru (tetap: cek virus dulu sebelum install apa pun).

## Yang boleh di mesin lokal (ringan saja)
- Tulis/edit teks, naskah, script, dokumen; baca hasil/QC JSON; kirim preview.
- Cek ringan: `ffprobe`, dengar preview, ukur file kecil sekali jalan.
- DILARANG lokal: render ffmpeg, mastering batch, loop 5 jam, proses python
  gambar per-frame. Kalau ragu berat atau tidak: anggap berat, kirim ke GitHub.

## VPS cerah-toba-28
- Hanya kirim live (encoder RTMP) + jaga sinyal. Bukan tempat render/mastering.
- Pengecualian darurat buffering live saja (re-encode keyframe), seperti
  perbaikan v6 KF2 — bukan izin render umum.

## Cara jalan (1 file 1 job, paralel)
1. Siapkan script per file di repo (contoh `render-live7-hari2.sh`,
   `mastering-pro.sh`), aset sumber ikut terpush (pecah `.part`/`.b64`
   bila besar), dependensi terpin di `tools/requirements.txt`
   (numpy/Pillow dari PyPI resmi, hanya di runner GitHub).
2. Dispatch workflow `Render` yang sudah ada (input `script`) sekali per
   file — 6 file = 6 dispatch, jalan paralel di mesin GitHub berbeda.
   Atau workflow `Render Pro Paralel` (matrix 1 klik) setelah owner
   menempel `render-pro.yml.txt` jadi `.github/workflows/render-pro.yml`
   sekali via web UI (Muse GitHub App tanpa izin Workflows).
3. Unduh artifact, baca QC (keyframe 2 dtk, 720p3000k, bersih bening
   merdu stereo, letusan keras 0/menit), kirim preview ke Jo.
   Upload/live hanya setelah Jo setujui preview.

## Keamanan
- Hanya action resmi GitHub, permissions contents:read, tanpa secret,
  tanpa Stream Key di repo/workflow/log.
- Tidak install apa pun di mesin lokal dari paket ini. Cek virus dulu
  sebelum install skill/tool baru, tanpa kecuali.
