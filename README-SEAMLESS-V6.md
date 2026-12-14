# Seamless v6 — Perbaikan Jeda Live ShadowLull (2026-12-15)

Perintah Jo: pasang sekarang perbaikan jeda. Resep:
`CROSSFADE-LOOP-ANTI-JEDA.md` (tim crossfade). Live yang jalan
TIDAK diganti oleh paket ini; file hasil render = preview wajib
disetujui Jo (dengar seam 10x earphone + speaker) sebelum ganti
media VPS. Stream Key tidak disentuh, tidak ada di paket ini.

## Isi paket (push ke repo giants-render, branch main)
- `render-seamless-v6.sh` — wrapper 1 file 1 render.
- `asmr-nomove/render_seamless_v6.py` — visual v6 persis (api NO
  MOVE, hujan hanya di kaca, perut hewan, zoom, subscribe) +
  encode sekali 1280x720 25fps GOP50 keyframe tepat 2 dtk,
  video 3000k/max3000k/buf6000k + AAC 256k stereo 48 kHz.
- `asmr-nomove/seamless_audio.py` — mastering jernih bypass-first
  (bersih bening merdu stereo) + loopify PCM.
- `asmr-nomove/suara-api-jernih-ryankingart-717579.mp3.b64` —
  api CC0 RyanKingArt 717579 (sha256 mp3
  1b865f4c06b59a6db2d8168dd0033fefaeb5310b84a085e08f71771dde12023b).
- `asmr-nomove/suara-hujan-jauh-ckjzam-457153.mp3.b64` — hujan
  CC0 ckjzam 457153 (sha256 mp3
  4343df2ad0769ecb5345c3e58739f2c9db4c78d9f3d01a41aa1775f420f9514b).
- Aset visual `base.jpg.b64` + `api-asli.mp4.b64` sudah ada di
  repo dari render v6, tidak dipush ulang.

## Perbaikan yang dipasang
1. Crossfade 2,0 dtk equal-power (sin/cos) linked-stereo di PCM.
2. Fade ujung DIHAPUS total (penyebab lubang -20 s/d -30 dB).
3. Loopify sebelum encode: S=62 dtk bed penuh (kepala pelan
   dibuang, segmen offset beda disambung equal-power),
   Y=[xfade(S[60:62]->S[0:2]), S[2:60]] tepat 2.880.000 sampel.
   Titik mulai material dipilih otomatis yang seam-nya paling
   rata (kretek tepat di seam = aksen tiap menit, digeser).
4. Antiphase: stereo mid/side terkendali, side offset 7 dtk
   tanpa roll/wrap; gate korelasi >=0,5, side/mid <=-6 dB,
   mono fold rugi >=-1,5 dB.
5. Encode AAC SEKALI di mux akhir dari PCM f32le. Gain loudness
   linear di PCM ke -22,5 LUFS, tanpa loudnorm dinamis, tanpa
   rantai lama (lowpass/highshelf/afftdn dibuang).
6. Gerbang QC di dalam render: seam RMS ±25/50/100 ms dalam
   ±2 dB dari bed (PCM dan hasil decode AAC), zona crossfade,
   lompatan sampel, letusan keras 0/menit, keyframe <=2,2 dtk.
   Gagal = job merah, tidak ada file lolos diam-diam.

Uji ringan lokal modul suara (bukan render video) 2026-12-15:
seam PCM -0,67/-0,04/+1,0 dB dari bed, seam decode AAC
+0,15/+0,35/+1,15 dB, korelasi 0,862, side/mid -9,0 dB,
mono fold -0,29 dB, detail 4-10k -13,3 dB, letusan >10 dB
0/menit, -22,5 LUFS, TP -8,9 dBTP. Render video final tetap
GitHub Actions Pro, bukan mesin lokal (aturan Jo).

Catatan jujur AAC: grid frame 1024 membuat decode = 2.880.512
sampel (+10,7 ms), durasi kontainer/editlist tepat 60,000 dtk;
saat stream_loop A/V drift bersama tanpa lubang level (teruji).
Itu beda total dari jeda lama yang lubang -20 s/d -30 dB.

## Cara dispatch (browser owner, konektor tidak punya Actions)
Pilihan A — workflow Render lama (sudah terpasang di repo):
Actions > Render > Run workflow > script = `render-seamless-v6.sh`
> Run. Artifact `render-output` berisi MP4 + frame QC + QC audio.
Pilihan B — Render Pro (bila owner sudah memasang
`.github/workflows/render-pro.yml` dari `render-pro.yml.txt`):
Actions > Render Pro Paralel > Run workflow > daftar =
`[{"file":"seamless-v6","script":"render-seamless-v6.sh"}]`.
Artifact `render-pro-seamless-v6` + QC Pro gate + ringkasan QC.

Sesudah artifact turun: QC frame awal/tengah/akhir + dengar seam
10x -> persetujuan Jo -> baru ganti media VPS sore sebelum 22.00
(playlist backup bertimestamp, dry-run cek, tanpa sentuh key).
