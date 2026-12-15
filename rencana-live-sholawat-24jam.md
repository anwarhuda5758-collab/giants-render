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

## Cara 24 jam di GitHub Actions
- Batas job hosted = 6 jam, jadi dipecah **4 segmen × 5,5 jam**
  (`SEGMENT=0,1,2,3`), dispatch berurutan tiap ±5,5 jam, offset
  0 / 5,5 / 11 / 16,5 jam dari file yang sama.
- Tiap segmen unduh ulang 2,9 GB (beberapa menit) — ada jeda "stream
  offline" singkat antar segmen saat unduh + mulai. Overlap dua encoder
  dengan key sama tidak dipakai (YouTube menolak/bertabrakan).
- Pantauan tiap 5 menit selama live; segmen berikutnya didispatch sebelum
  segmen berjalan habis supaya jeda sekecil mungkin.
- Catatan jujur: GitHub Actions bukan server streaming; pemakaian relay
  24 jam bisa kena batas/penegakan acceptable use GitHub. Alternatif yang
  sudah ada: mesin-live di VPS (tapi aturan bro: live dialihkan ke
  GitHub Actions Pro — keputusan tetap di bro).

## Script
`live-sholawat-24jam.sh` di giants-render: cek murah di awal, unduh +
verifikasi magic MP4 (gagal jelas kalau halaman login), probe durasi/
codec, stream copy kalau H.264+AAC, selain itu transcode 720p.
Stream key hanya dari env secret, tidak pernah di-echo.
