# Paket Render GitHub — Budi Ep04 "50 Koin Budi Mau Hilang!"

Soal `50 + 50 × 0 = ?` — Tim 0 vs Tim 50. **Jawaban benar tidak dibuka**
di video/teks mana pun. Konsep: `../../KONSEP-EP04-VIRAL-FINAL.md`.
Render berat HANYA di GitHub Actions (aturan Anwar), bukan mesin lokal.
**Jangan upload YouTube** — preview dulu, persetujuan Anwar dulu.

## Isi paket
- `.github/workflows/render-budi-ep04.yml` — workflow Actions (dispatch + push branch `budi-ep04-50koin`)
- `render.sh` — komposit ffmpeg 1080x1920, 30fps, 21,0 dtk (VO terukur), 8 scene
- `qc.sh` — probe/durasi/resolusi + frame QC awal-tengah-akhir + loudness
- `make_audio.py` — musik/SFX sintesis orisinal bebas lisensi (tanpa sampel)
- `timing.tsv` + `cues/cue1..8.txt` — teks layar persis VO, lead baca 0,30 dtk
- `scenes.tsv` — storyboard scene/gerak; `keyframes/README.md`, `audio/README.md`
- `make-push-stage.sh` — susun mirror layout repo untuk push ke `giants-render`

## Gerak & teks (hidup, bukan statis)
Zoom-in hook → pulse soal → pan Tim 0 → zoom-out Tim 50 → push minta tolong
→ shake countdown → pan-down CTA → zoom kuat loop ke frame pertama.
Soal besar di atas (0–14,96 dtk), hook `KOIN BUDI HILANG?` (0–3,31 dtk),
badge Tim 0 (sejak 5,45) & Tim 50 (sejak 7,66), countdown raksasa 3-2-1
mengikuti kata VO (tiga 15,26 / dua 16,14 / satu 16,81, lead baca 0,30),
subtitle persis VO di safe area Shorts (atas ≥120px, subtitle y=h−430,
margin ≥60px pada 1080x1920).

## Keyframe & VO — status 2026-12-14 (VO asli masuk)
- VO FINAL suara asli Anwar ada di `audio/vo-user.wav` (20,971 dtk,
  sha256 sama dengan file sumber user). Timing kata diukur silencedetect
  -35dB; `timing.tsv` + scene + countdown + beep mengikuti VO, total 21,0 dtk.
  TANPA TTS.
- Keyframe v2 terbaik ada di `keyframes/`: beat02 **LULUS** QC ketat;
  beat01/03/04 anatomi layak (2 tangan 5+5 jari, name tag BUDI terbaca)
  tetapi **belum lolos QC ketat** aksi/storyboard (file `-v2-preview.png`,
  vonis di `../keyframes/QC-BEAT01-04-V2.md`, remake v3 menunggu).
- Scene 5–8 belum ada keyframe sendiri; preview memakai ulang beat01
  (scene5 + scene8 loop frame pertama), beat03 (scene6 countdown),
  beat04 (scene7 CTA) — bukan placeholder.
- `REQUIRE_KEYFRAMES=1` = mode final ketat: berhenti sampai 8 scene punya
  keyframe FINAL/LULUS sendiri. Preview persetujuan Anwar jalan mode biasa.

## Jalankan
```bash
bash render.sh --check                 # preflight saja
bash render.sh                         # preview (placeholder bila perlu)
REQUIRE_KEYFRAMES=1 bash render.sh     # final: wajib keyframe lengkap
bash qc.sh                             # QC output terakhir
```
Di GitHub: push branch `budi-ep04-50koin` (layout `budi-ep04-50koin/render-github/`
+ workflow di `.github/workflows/`) atau Actions → *Render Budi Ep04 50 Koin*
→ Run workflow. Hasil MP4 + frame QC jadi artifact
`budi-ep04-50koin-preview` (14 hari).

Paket utuh (4 keyframe v2 + VO + teks) ±11,5 MB, di bawah batas unggah web
GitHub 25 MB, siap push apa adanya ke branch `budi-ep04-50koin`.
