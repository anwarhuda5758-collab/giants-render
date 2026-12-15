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
