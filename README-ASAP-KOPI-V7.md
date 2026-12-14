# Asap Kopi v7 — ShadowLull Live (2026-12-15)

Perintah Jo: ada gambar gelas kopi di live, kasih asap karena panas.

- Basis: v6 SEAMLESS jernih yang sudah render sukses (api NO MOVE,
  jendela diam hujan hanya di kaca, perut anjing+kucing hidup, zoom
  hewan, subscribe merah + lonceng berkedip lembut, suara bersih
  bening merdu stereo seamless tanpa jeda).
- Tambahan satu-satunya: asap mengepul halus dari gelas kopi di meja
  kecil kiri bawah. Gelas final terukur bbox x253-319 y491-540
  (1280x720 sesudah zoom). Asap naik y~492 ke ~375, 9 kepul
  bergantian, umur 4 detik (15 siklus utuh per 60 detik = loop
  mulus tanpa jump), alpha maks ~118, blur 7px, goyang sinus makin
  lebar saat naik. Halus, tidak menutup buku/kursi/api/hewan.
- Encode sekali 1280x720 25fps GOP50 keyframe tepat 2 detik,
  3000k/max3000k/buf6000k + AAC 256k stereo 48kHz.
- QC di dalam render: diff asap-kopi bergerak, bingkai/latar diff
  0, seam audio, keyframe <=2,2 detik.

Dispatch (browser owner): Actions > Render > Run workflow >
script = `render-asap-kopi-v7.sh`. Artifact berisi MP4 + frame QC.
Preview wajib disetujui Jo sebelum ganti media live. Stream Key
tidak disentuh, tidak ada di paket ini.
Aset base.jpg/api-asli/suara sudah ada di repo dari render v6.
