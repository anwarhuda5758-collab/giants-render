# Keyframe Ep04 — taruh di sini (di repo) atau di ../keyframes (lokal)

Vertikal 9:16, ideal 1080x1920 atau lebih besar. Budi terkunci dari
`budi-FINAL.png` (2 tangan, 5+5 jari, name tag BUDI). Tanpa teks liar —
semua teks dipasang render.sh agar persis VO. Jawaban benar TIDAK ditampilkan.

Nama yang dicari render.sh (png/jpg/jpeg/webp, pola `sN-*` atau `beat0N-*`):

| Scene | Nama placeholder / contoh | Isi |
|---|---|---|
| 1 | `s1-hook-koin-hilang.png` | Budi pegang karung 50 koin, lubang nol mengisap |
| 2 | `s2-soal-koin-beterbangan.png` | Koin beterbangan melewati kamera |
| 3 | `s3-tim0-habis.png` | Angka 0 membesar, karung kempis, Budi terseret |
| 4 | `s4-tim50-masih-ada.png` | Karung menyala emas, Budi menarik kembali |
| 5 | `s5-minta-tolong.png` | Budi menatap kamera, tangan minta tolong |
| 6 | `s6-countdown.png` | Lubang nol berdenyut besar |
| 7 | `s7-tulis-timmu.png` | Budi menunjuk komentar, koin terakhir menggantung |
| 8 | `s8-jangan-kabur-loop.png` | Layar hampir tertelan, siap potong ke frame 1 |

File bernama mengandung `QC-GAGAL`/`GAGAL`/`REJECT`/`DRAFT` DITOLAK script.
File mengandung `FINAL`/`LULUS` diutamakan. Scene yang belum ada memakai
placeholder gradien berlabel `PLACEHOLDER — MENUNGGU KEYFRAME FINAL` +
nama file di atas (kecuali `REQUIRE_KEYFRAMES=1`, render berhenti menunggu).

## Status terisi 2026-12-14
- `beat01-...-v2-preview.png`, `beat03-...-v2-preview.png`,
  `beat04-...-v2-preview.png`: anatomi layak, BELUM lolos QC ketat
  aksi/storyboard — hanya untuk preview persetujuan, remake v3 untuk final.
- `beat02-...-v2-LULUS.png`: lolos QC ketat.
- Scene 5–8 preview memakai ulang beat01/03/04/01 (lihat render.sh REUSE);
  mode ketat REQUIRE_KEYFRAMES=1 menolak pakai ulang + file preview.
