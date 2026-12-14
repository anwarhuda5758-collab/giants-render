# Hari2 Besok — Dapur Kayu Malam FINAL (2026-12-15)

Render final footage besok hari2 ShadowLull. **1 file 1 render,
GitHub Actions repo `anwarhuda5758-collab/giants-render`.**
Paket ini TIDAK upload YouTube, TIDAK menjadwalkan, TIDAK mengganti
live yang jalan. Hasil render = preview wajib disetujui Jo dulu.
Stream Key tidak disentuh, tidak ada di paket ini.

## Isi paket (push ke repo giants-render, branch main)
- `render-hari2-besok.sh` — wrapper 1 file 1 render.
- `asmr-nomove/render_hari2_besok.py` — visual hari2 tim4 persis
  (dapur kayu malam, api NO MOVE plate beku mask lengkung tungku,
  jendela biru malam diam hujan manik+runner hanya di kaca mask
  keras, anjing+kucing tidur perut kembang kempis mask torso,
  subscribe merah + lonceng berkedip lembut) + **asap kopi**
  mengepul halus dari mug enamel meja kiri (bbox terukur
  x169–307 y491–608, mulut gelas y~491 pusat badan x~222, asap
  naik ke y~362, 9 kepul umur 4 dtk = 15 siklus/60 dtk loop mulus,
  alpha maks 150 mengikuti pelajaran v7 agar kelihatan di HP,
  blur 8px).
- `asmr-nomove/seamless_audio_hari2.py` — **suara mastering DULU**
  terpisah di PCM sebelum digabung footage (urutan wajib Jo):
  bypass-first bersih bening merdu stereo, racikan beda hari1
  (stereo-offset 23, side −14 dB, hujan −22 dB di bawah api,
  ambang 9,5 cap 7,5 dB, target −23 LUFS, offset segmen beda) +
  **loopify crossfade 2,0 dtk equal-power** linked-stereo,
  **tanpa fade ujung**, antiphase mid/side terkendali, gerbang QC
  keras (seam ±25/50/100 ms dalam ±2 dB, korelasi ≥0,5,
  letusan >10 dB 0/menit; gagal = job merah).
- Aset sudah ada di repo `asmr-nomove/` (dicek 2026-12-15):
  `base-hari2.jpg.b64`, `api-asli.mp4.b64`,
  `suara-api-jernih-ryankingart-717579.mp3.b64` (CC0),
  `suara-hujan-jauh-ckjzam-457153.mp3.b64` (CC0). Tidak dipush ulang.

## Encode final
Sekali encode: rawvideo + PCM f32le → 1 ffmpeg → libx264
1280×720 25fps 60 dtk, **GOP50 keyframe tepat 2 dtk**
(`-g 50 -keyint_min 50 -sc_threshold 0`), preset slow,
3000k/max3000k/buf6000k + AAC 256k stereo 48 kHz (AAC tidak
pernah di-encode dua kali). QC di dalam render: bingkai/latar
diff ~0, kaca/asap/perut hewan bergerak, seam api, keyframe
gap ≤2,2 dtk (assert), seam hasil decode AAC ±2 dB (assert),
loudnorm final. Output:
`asmr-live-hari2-BESOK-DAPUR-KAYU-MALAM-NOMOVE-asap-kopi-seamless-60dtk.mp4`
+ frame QC `qc-hari2-besok-*.jpg` + `qc-hari2-besok-audio.json`.

Catatan jujur: bed api keluarga sama hari1 (sumber CC0 lain
ditolak terukur, lihat catatan footage besok); racikan
stereo/hujan/level/offset beda dan visual beda total, jadi bukan
konten berulang persis. Disclosure AI: Ya (visual AI).

## Cara dispatch (parent/owner di browser; konektor tidak punya Actions)
Workflow terpasang di repo saat dicek: hanya
`.github/workflows/render.yml` (Render Pro masih
`render-pro.yml.txt`, belum terpasang sebagai workflow).

**Actions > Render > Run workflow > script = `render-hari2-besok.sh`
> Run workflow.**

Artifact `render-output` berisi MP4 + frame QC + QC audio.
Sesudah artifact turun: QC frame awal/tengah/akhir + dengar seam
10x earphone/speaker → persetujuan Jo → baru langkah live besok
di luar paket ini.

## Update suara final disetujui Jo (2026-12-15 03.08 WITA)
Jo menyetujui suara mirip contoh fireplace V2 ("mantap, bagus") dan
memerintahkan gabung ke footage sekarang. Render final memakai
PERSIS file itu: `asmr-nomove/suara-hari2-mirip-contoh-v2.m4a.b64`
(mastering pro dulu terpisah, hanya api, kretek lembut tiap 10 dtk,
seamless, tanpa hujan/noise/gema gua), di-decode ke PCM lalu encode
AAC sekali di mux. Racikan seamless lama tidak dipakai lagi.
Preview gabungan lokal: preview-FINAL-HARI2-FOOTAGE-SUARA-MIRIP-CONTOH-60dtk.mp4
di folder footage-besok-hari2 (footage asap kopi + suara V2, copy-stream).
