# Rencana Live Sholawat — 2 Live 12 Jam Berurutan (KOREKSI)

Status: **persiapan saja, belum dispatch, belum live, bukan upload**
(2026-12-16). Koreksi bro: jadi **2 live**, bukan 2 upload, dan bukan
1 live 24 jam. Channel ShadowLull ASMR, akun aanhuda99@gmail.com.

## Potong presisi 12:00:00
- Live Bagian 1: konten **0–12 jam** (offset 0–43200 dtk).
- Live Bagian 2: konten **12–24 jam** (offset 43200–86400 dtk).
- Tepat di 12:00:00, tanpa hilang, tanpa dobel di titik potong.
  Transcode `-ss` sebelum `-i` frame-accurate, bukan keyframe kasar.
- Cek durasi teruji (tes sumber 24 dtk, metode sama): Bagian 1
  **12,000 dtk / 360 frame** + Bagian 2 **12,000 dtk / 360 frame**
  = sumber 24,000 dtk / 720 frame. Pas, tidak ada frame hilang/dobel.
- Sumber asli terbaca **23:59:55** di YouTube, jadi Bagian 2 isinya
  11:59:55 (berakhir 5 dtk lebih awal dari sumbernya, bukan potongan).

## Jadwal segmen (batas job GitHub Actions 6 jam)
Tiap live 12 jam = 3 job, overlap 10 menit primary/backup di dalam
live yang sama (feed dobel hanya untuk failover, penonton lihat satu):
- Live 1: seg0 primary 0:00–5:00, seg1 backup 4:50–10:00,
  seg2 primary 9:50–12:00.
- Live 2: seg0 primary 12:00–17:00, seg1 backup 16:50–22:00,
  seg2 primary 21:50–24:00.
- Dispatch tiap job 40 menit sebelum stream mulai (unduh 2,9 GB),
  `WAIT_UNTIL` menyinkronkan mulai ke jam dinding. Umur job maks
  5j50m (seg2 hanya 2j50m), di bawah batas 6 jam.
- Antar-live jujur: event/link berbeda, jadi tidak bisa seamless di
  player yang sama. Yang dibuat tanpa jeda konten: Live 2 mulai tepat
  offset 12:00 saat Live 1 selesai; link Live 2 dipasang di
  deskripsi + pinned comment Live 1 sebelum mulai.

## Syarat sebelum dispatch (belum beres)
1. File Drive `SHOLAWAT 24 JAM.mp4` id
   `1lXVU6e19nO-3r0jAAvjLgs308qs4kt-T` masih privat untuk publik
   (teruji ulang 2026-12-16: unduhan publik membalas halaman login),
   runner belum bisa unduh. Ubah sharing jadi anyone-reader.
2. Workflow Render yang ada tidak bisa untuk live (timeout 120 menit,
   tanpa secret). Pasang usulan `live-sholawat-workflow.yml` sebagai
   `.github/workflows/live-sholawat.yml` lewat GitHub web UI
   (timeout 360, input part/segment/wait_until/preflight).
3. Dua event live dibuat di Studio ShadowLull ASMR (Bagian 1 & 2),
   auto-start/auto-stop mati, stream key masing-masing dipasang
   sebagai secret `YT_STREAM_KEY_1` dan `YT_STREAM_KEY_2`.
4. Preflight dulu (`preflight=1`) + uji failover unlisted pendek.
5. Pantauan tiap 5 menit selama live + dispatch segmen berikutnya
   terjadwal; pasang saat dispatch pertama.

Artifact: live tidak menghasilkan file, workflow usulan tanpa artifact
step (pola `output/**/*.mp4` workflow Render tidak relevan untuk live).

---

# Rencana Live Sholawat 24 Jam — aanhuda99@gmail.com

Status: **persiapan saja, belum dispatch, belum live** (2026-12-16).

## Sumber
- File Drive: `SHOLAWAT 24 JAM.mp4`, id `1lXVU6e19nO-3r0jAAvjLgs308qs4kt-T`,
  2.943.518.048 byte (2,9 GB), video/mp4, pemilik anwarhuda5758@gmail.com.
- **Masih privat** (`shared=false`, hanya pemilik). Unduhan publik teruji
  2026-12-16 membalas halaman login Google (HTML), jadi runner GitHub
  Actions **belum bisa mengunduhnya**.
- Durasi belum terverifikasi (metadata Drive tidak memuat durasi; file
  belum diunduh utuh). Nama file mengklaim 24 jam; probe di preflight
  yang menentukan. Bitrate rata-rata kalau benar 24 jam: ±272 kbps.

## Syarat sebelum dispatch
1. Sharing Drive diubah jadi "siapa saja yang punya link" (anyone-reader),
   ATAU file dipindah ke hosting yang bisa diunduh runner (2,9 GB terlalu
   besar untuk hosting sementara muse.ai/files yang pernah menolak
   bundle 135 MB).
2. Stream key YouTube channel aanhuda99 dipasang sebagai **GitHub Actions
   secret** `YT_STREAM_KEY` di repo giants-render. Key tidak ditulis di
   script/log/chat. Workflow Render saat ini belum memasang secret itu;
   perlu workflow/step yang meneruskan `secrets.YT_STREAM_KEY` sebagai env
   (edit workflow lewat GitHub web UI, connector tidak punya izin workflows).
3. Event live YouTube dibuat di Studio akun aanhuda99 dengan stream key
   yang sama, auto-start/auto-stop dimatikan supaya event tidak berakhir
   saat encoder berganti segmen.
4. Preflight dulu: dispatch script dengan `PREFLIGHT=1` untuk membuktikan
   runner bisa unduh + probe, sebelum live sungguhan.

## Cara 24 jam seamless di GitHub Actions
- Batas job hosted = 6 jam. Handover tiap 5 jam konten, **overlap 10
  menit**: job berikutnya mulai stream 10 menit sebelum job lama
  berhenti, ke ingest satunya — primary/backup YouTube bergantian,
  stream key sama. Saat job lama berhenti, YouTube failover ke feed
  yang sudah jalan. Tanpa jeda unduh di titik sambung.
- Jadwal konten: seg0 primary 0:00–5:00, seg1 backup 4:50–10:00,
  seg2 primary 9:50–15:00, seg3 backup 14:50–20:00,
  seg4 primary 19:50–24:00. Total 5 job.
- Dispatch tiap job **40 menit sebelum** stream-nya mulai (unduh
  2,9 GB + probe), lalu script menunggu (`WAIT_UNTIL`, epoch) sampai
  jadwal mulai persis, supaya offset konten kedua feed overlap sama.
  Umur job maks 40m + 5j10m = 5j50m, di bawah batas 6 jam.
- Setting semua segmen **identik** (syarat failover YouTube):
  transcode tetap 720p30, 2500 kbps, keyframe 2 dtk, AAC 160k/44,1kHz.
  Bukan stream copy.
- Pantauan tiap 5 menit selama live + dispatch segmen berikutnya
  terjadwal; kalau satu job gagal sebelum handover, feed satunya
  masih jalan selama overlap.
- Jujur: failover YouTube bisa menyisakan kedip beberapa detik di
  player, bukan jaminan nol putus mutlak. Uji dulu di live unlisted
  pendek (stop primary, cek rollover ke backup) sebelum 24 jam.
- Catatan: GitHub Actions bukan server streaming; relay 24 jam bisa
  kena batas/penegakan acceptable use GitHub. Alternatif yang sudah
  ada: mesin-live di VPS (aturan bro: live ke GitHub Actions Pro —
  keputusan tetap di bro).

## Script
`live-sholawat-24jam.sh` di giants-render: cek murah di awal, unduh +
verifikasi magic MP4 (gagal jelas kalau halaman login), probe durasi/
codec, transcode identik 720p30 semua segmen, ingest primary/backup bergantian, WAIT_UNTIL sinkron overlap.
Stream key hanya dari env secret, tidak pernah di-echo.
