# Rencana Monitoring — 2 Live Sholawat 12 Jam Berurutan

Status: **rencana saja, belum dispatch, belum live, bukan upload**
(2026-12-16). Channel ShadowLull ASMR, akun aanhuda99@gmail.com,
GitHub Actions Pro repo `giants-render`. Cron/scheduled job monitoring
**belum dipasang** — dipasang nanti bersamaan dispatch pertama, setelah
blocker beres dan bro setuju mulai.

Aturan bro yang dipegang rencana ini: pantau tiap 5 menit, jangan
berhenti diam-diam, gagal dilaporkan segera, hasil dicek sebelum
keluar (untuk live: feed dicek di preview Studio sebelum Go Live).

## Blocker sebelum monitoring dimulai (belum beres)

1. File Drive `SHOLAWAT 24 JAM.mp4` masih privat — runner belum bisa
   unduh. Ubah sharing jadi anyone-reader.
2. Workflow live belum terpasang di `giants-render`
   (usulan: `live-sholawat-workflow.yml`).
3. Dua event live (Bagian 1 & 2) + secret `YT_STREAM_KEY_1` /
   `YT_STREAM_KEY_2` belum dibuat. Auto-start/auto-stop dimatikan,
   jadi Go Live dan End Live dilakukan manual dari Studio — ini
   masuk checklist monitoring di titik transisi (lihat bawah).
4. Preflight (`preflight=1`) + uji failover unlisted pendek lolos dulu.
5. Persetujuan bro di muka untuk **redispatch darurat otomatis maks
   1× per segmen** kalau job gagal (lihat Eskalasi). Tanpa persetujuan
   itu, setiap redispatch harus tanya bro dulu — dan itu makan waktu
   saat live sedang putus.

## Peta waktu (T0 = jam dinding mulai Live 1, WITA)

Tiap live 12 jam = 3 job, overlap 10 menit primary/backup di dalam
live yang sama. Dispatch tiap job 40 menit sebelum stream-nya mulai
(unduh 2,9 GB + probe), `WAIT_UNTIL` menyinkronkan mulai stream.

| Job | Ingest | Stream (relatif T0) | Offset konten | Dispatch |
|---|---|---|---|---|
| Live 1 seg0 | primary | T0 – T0+5:00 | 0:00–5:00 | T0−0:40 |
| Live 1 seg1 | backup | T0+4:50 – T0+10:00 | 4:50–10:00 | T0+4:10 |
| Live 1 seg2 | primary | T0+9:50 – T0+12:00 | 9:50–12:00 | T0+9:10 |
| Live 2 seg0 | primary (event/key 2) | T0+12:00 – T0+17:00 | 12:00–17:00 | T0+11:20 |
| Live 2 seg1 | backup | T0+16:50 – T0+22:00 | 16:50–22:00 | T0+16:10 |
| Live 2 seg2 | primary | T0+21:50 – ±T0+23:59:55 | 21:50–24:00 | T0+21:10 |

Catatan: sumber asli 23:59:55, jadi Live 2 berakhir ±5 detik lebih
awal. Umur job terpanjang 5j50m (seg1), di bawah batas 6 jam.
Antar-live event/link berbeda: tidak seamless di player yang sama,
yang dijaga tanpa jeda adalah kontennya (Live 2 mulai tepat offset
12:00 saat Live 1 selesai) + link Live 2 di deskripsi & pinned
comment Live 1 sejak sebelum Live 1 mulai.

## Yang dicek tiap 5 menit

Setiap cek dicatat satu baris log (format di bawah), walau semua
normal. Tidak ada cek = tidak boleh dianggap aman.

1. **Status run GitHub** — untuk tiap job yang seharusnya aktif
   (1 job di luar overlap, 2 job saat overlap 10 menit):
   run ID, status (`queued`/`in_progress`/`completed`), conclusion,
   step yang sedang jalan, umur job vs jadwal. Job yang selesai
   sebelum jadwal stream-nya berakhir = gagal, bukan selesai normal.
2. **Tahap job dari log** — penanda yang harus muncul berurutan:
   `Cek awal OK` → unduh sumber → `Probe: durasi=...` →
   `Menunggu ... dtk` (kalau dispatch lebih awal) →
   `Live segmen ... ingest=...`. Sesudah stream mulai, log ffmpeg
   memang senyap (loglevel warning) — senyap di tahap ini normal,
   yang menentukan hidup/mati adalah feed di YouTube, bukan log.
3. **Feed primary/backup di YouTube Studio** — status tiap ingest
   (menerima feed / tidak), stream health, bitrate (±2500 kbps video
   + 160 kbps audio), resolusi 720p, dropped frames. Saat overlap,
   **kedua** feed wajib terlihat menerima sebelum job lama berakhir.
4. **Live di mata penonton** — status live publik jalan, playback
   bergerak (bukan freeze/buffering), posisi konten sesuai jam
   (elapsed live ≈ offset konten yang dijadwalkan, toleransi ±1
   menit), jumlah penonton saat ini (dicatat, bukan syarat lulus),
   judul/thumbnail benar, tidak ada pembatasan/copyright block baru.
5. **Jadwal berikutnya** — hitung mundur ke dispatch berikutnya dan
   ke handover berikutnya; pastikan tidak ada dispatch yang terlewat.

### Ambang status

- **Hijau**: semua job sesuai jadwal, feed sehat, live jalan.
  Cukup catat log; laporan ke bro hanya ringkasan per jam +
  di tiap dispatch, handover, dan transisi antar-live.
- **Kuning** (laporkan ke bro di cek itu juga, tangani tanpa
  menunggu): run masih `queued` >10 menit setelah dispatch;
  unduh belum selesai 25 menit setelah dispatch; bitrate feed
  turun jauh dari ±2660 kbps total atau health "poor" 2 cek
  berurutan; dropped frames naik terus; drift posisi konten
  >1 menit; penonton 0 berkepanjangan padahal live publik
  (cek apakah live benar-benar terpublikasi).
- **Merah** (laporkan ke bro **segera**, jangan tunggu cek
  berikutnya): job gagal/dibatalkan/timeout; feed satu-satunya
  putus; live publik berhenti/freeze; copyright block/strike;
  job berikutnya belum mulai stream saat sisa overlap <5 menit.

Kalau satu cek 5 menit terlewat (monitoringnya sendiri macet),
cek berikutnya wajib menyebut celah itu di laporan — tidak boleh
dianggap hijau retroaktif. Dua cek terlewat berurutan = merah.

## Kapan dispatch segmen berikutnya

- **T−50 menit** sebelum stream segmen berikutnya mulai: cek awal —
  job yang sedang jalan sehat, event/secret segmen berikutnya benar
  (terutama perpindahan key 1 → key 2 di Live 2 seg0), hitung
  `WAIT_UNTIL` epoch dari jam dinding WITA.
- **T−40 menit**: dispatch. Catat run ID di log.
- **T−35 menit** (cek 5 menit pertama): run harus sudah muncul dan
  `in_progress`. Masih `queued` di T−30 = kuning, di T−20 = merah
  (sisa waktu unduh 2,9 GB makin sempit).
- **T−10 menit**: job berikutnya mulai stream ke ingest satunya
  (overlap mulai). Cek kedua feed menerima di Studio.
- **T0 handover**: job lama berakhir sesuai jadwal; verifikasi
  failover — live publik tetap jalan dari feed yang tersisa,
  playback tidak freeze >beberapa detik, posisi konten lanjut.
  Laporkan hasil handover ke bro (berhasil/gagal) di cek itu juga.

## Eskalasi kalau job gagal

Prinsip: yang dijaga pertama adalah feed yang masih jalan; jangan
sentuh job sehat. Redispatch darurat hanya dengan persetujuan muka
bro (blocker no. 5), maks 1× per segmen; gagal kedua = berhenti
mencoba sendiri, eskalasi ke bro dengan pilihan.

1. **Job berikutnya gagal sebelum handover** (saat unduh/probe/
   menunggu, feed lama masih jalan sendiri):
   - Masih ada ≥15 menit sebelum jadwal stream-nya: redispatch
     segmen yang sama, `WAIT_UNTIL` sama.
   - Sisa <15 menit atau jadwal stream sudah lewat: redispatch
     dengan `WAIT_UNTIL=0` **dan offset konten digeser ke posisi
     konten saat itu juga** supaya overlap tetap sinkron.
     ⚠️ Workflow usulan saat ini belum punya input offset —
     perlu ditambah (`start_offset`) sebelum live, kalau tidak
     redispatch telat akan mengulang konten dari offset lama.
   - Laporkan ke bro: segmen mana gagal, sebab dari log (unduh
     HTML login / probe / secret kosong / timeout), tindakan.
2. **Job yang sedang jadi satu-satunya feed gagal sebelum overlap**
   (live publik terancam putus):
   - Merah, lapor bro segera. Dispatch darurat segmen berikutnya
     lebih awal dengan offset = posisi konten sekarang, ke ingest
     satunya (backup) — event tetap sama karena auto-stop mati,
     live bisa lanjut begitu feed baru masuk.
   - Catat jam putus dan jam pulih; selisihnya dilaporkan apa adanya.
3. **Satu job gagal saat overlap** (kedua feed jalan):
   - Feed satunya meneruskan live; verifikasi failover di Studio +
     playback penonton. Jangan dispatch pengganti untuk segmen yang
     gagal — yang disiapkan adalah dispatch segmen sesudahnya
     tetap di jadwalnya, tapi cek awalnya dimajukan (T−60) karena
     tidak ada cadangan kalau feed tersisa ikut gagal.
4. **Job baru gagal sesudah handover** (job lama sudah berakhir
   normal, feed baru satu-satunya lalu mati): sama seperti no. 2 —
   merah, dispatch darurat offset posisi sekarang, lapor bro.
5. **Kedua feed mati / live publik berhenti total**: merah, lapor
   bro segera dengan sebab terakhir dari log kedua job. Satu
   percobaan dispatch darurat; kalau gagal juga, berhenti dan
   tunggu keputusan bro (lanjut coba / akhiri live / pindah VPS).
   Jangan dispatch berulang-ulang diam-diam.
6. **Copyright block/strike atau konten salah**: berhenti, jangan
   redispatch. Lapor bro, tunggu keputusan. (Revenue-share claim
   biasa bukan alasan berhenti — sesuai keputusan bro sebelumnya;
   yang menghentikan adalah block/strike yang memutus live.)

## Transisi Live 1 → Live 2 (titik paling rawan)

Event dan stream key berbeda, Go Live manual (auto-start mati):

- **T0+11:10** (T−50): cek awal Live 2 seg0 — event Bagian 2 siap,
  secret key 2 terpasang, link Live 2 sudah di deskripsi + pinned
  comment Live 1.
- **T0+11:20**: dispatch Live 2 seg0 (Live 1 seg2 masih jalan).
- **T0+11:50–11:55**: feed Live 2 harus sudah terlihat di preview
  Studio Bagian 2 dan sehat. Belum terlihat di T0+11:55 = merah,
  lapor bro; Live 1 tetap berakhir T0+12:00 sesuai kontennya,
  jadi jeda antar-live dilaporkan apa adanya, tidak ditutup-tutupi.
- **T0+12:00**: Go Live Bagian 2 tepat saat feed mulai offset
  12:00, lalu End Live Bagian 1 sesudah Live 2 terkonfirmasi
  publik jalan. Urutan ini supaya tidak ada momen dua-duanya mati.
- **T0+12:05** (cek pertama Live 2): verifikasi live publik,
  posisi konten ≈12:05, penonton mulai masuk, Live 1 sudah
  berakhir dan jadi VOD. Laporkan transisi ke bro.
- Pola yang sama di awal: feed Live 1 seg0 dicek di preview sebelum
  T0, Go Live hanya sesudah feed sehat — hasil dicek dulu, baru keluar.

## Syarat berhenti monitoring

Monitoring berhenti hanya kalau salah satu ini terpenuhi, dan
berhentinya dilaporkan ke bro (tidak pernah berhenti diam-diam):

1. **Selesai normal**: Live 2 seg2 berakhir ±T0+23:59:55, End Live
   Bagian 2 di Studio, verifikasi kedua live sudah jadi VOD dan
   tidak ada job `in_progress` tersisa. Satu cek penutup 15 menit
   sesudahnya, lalu monitoring dimatikan dan dilaporkan.
2. **Bro memerintahkan stop**: End Live di Studio dulu, baru cancel
   job yang jalan (supaya tidak ada feed nyangkut), verifikasi
   offline, laporkan jam berhenti + posisi konten terakhir.
3. **Block/strike atau konten salah**: seperti eskalasi no. 6 —
   monitoring tetap jalan sampai bro memutuskan, kecuali bro
   memerintahkan stop.
4. **Gagal total** (eskalasi no. 5, percobaan darurat gagal):
   monitoring tetap jalan dan melapor tiap 5 menit sampai bro
   memutuskan; tidak mati sendiri.

## Format log & laporan

Satu baris per cek 5 menit, disimpan bersama state monitoring
(run ID tiap segmen, T0, posisi terakhir):

```
[HH:MM WITA] fase=Live1-seg1 status=hijau run=<id> job=in_progress
feed=backup-sehat bitrate=±2660 health=baik penonton=<n>
konten=±HH:MM berikutnya=dispatch-seg2@HH:MM catatan=-
```

Laporan ke bro (Bahasa Indonesia, singkat): ringkasan per jam saat
hijau; segera saat kuning/merah, dispatch, handover, transisi
antar-live, dan berhenti. Isi laporan gagal selalu: apa yang gagal,
jamnya, sebab dari log, dampak ke penonton (putus/tidak, berapa
lama), tindakan yang sudah diambil, dan pilihan kalau butuh
keputusan bro.

## Pemasangan nanti (belum sekarang)

Saat blocker beres dan bro setuju mulai: pasang cron monitoring
tiap 5 menit + dispatch terjadwal 6 job sesuai tabel T0, simpan
state (T0, run ID, fase) supaya cek berikutnya tahu jadwalnya.
Rencana ini tidak memasang apa pun dan tidak dispatch/live/upload.
