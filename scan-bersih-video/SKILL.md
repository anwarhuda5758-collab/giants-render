---
name: bersih-video-otomatis
description: Bersihkan video otomatis — potong bagian hening/jeda panjang dan normalisasi volume suara agar jernih dan rata, siap posting Reels/TikTok/Shorts. Dipakai saat pengguna mengirim video dan meminta dibersihkan, dipotong heningnya, atau suaranya dijernihkan/diratakan.
---

# Bersih Video Otomatis

Video mentah sering punya jeda hening dan volume naik-turun. Skill ini memotong bagian hening dan meratakan volume ke standar platform (-14 LUFS) dalam sekali jalan.

## Cara pakai

Pengguna mengirim berkas video atau tautan, lalu jalankan:

```
python3 scripts/bersih_video.py <berkas-atau-tautan> [--out hasil.mp4] [--ambang -35] [--jeda 0.6]
```

- `--ambang`: batas keheningan dalam dB (bawaan -35; naikkan ke -30 bila ruangan berisik).
- `--jeda`: jeda hening terpendek yang dipotong, detik (bawaan 0.6).
- `--tanpa-potong`: hanya normalisasi volume. `--tanpa-audio`: hanya potong hening.

## Alur kerja agen

1. Terima video/tautan dari pengguna; unduh bila tautan (yt-dlp).
2. Jalankan skrip; laporkan durasi sebelum → sesudah dan berapa jeda terpotong.
3. Kirim hasil ke pengguna beserta tautan unduh bila tersedia.
4. Bila hasil potongan terasa terlalu rapat, ulangi dengan `--jeda 1.0`.


## Kredit
skill github by: abdmurad
