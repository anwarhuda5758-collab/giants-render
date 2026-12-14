#!/usr/bin/env bash
set -uo pipefail
echo "=== Scan ClamAV skill Bersih-Video-Otomatis ==="
sudo apt-get update -qq
sudo apt-get install -y -qq clamav clamav-freshclam >/dev/null
clamscan --version
echo "--- Unduh database virus (freshclam) ---"
# Daemon freshclam bawaan paket bisa mengunci database; hentikan dulu.
sudo systemctl stop clamav-freshclam 2>/dev/null || true
sudo service clamav-freshclam stop 2>/dev/null || true
sudo mkdir -p /var/lib/clamav
sudo chown -R clamav:clamav /var/lib/clamav 2>/dev/null || true
fresh_ok=0
for attempt in 1 2 3; do
  echo "freshclam percobaan $attempt"
  if sudo freshclam --stdout; then
    fresh_ok=1
    break
  fi
  echo "freshclam percobaan $attempt gagal, tunggu 10 detik"
  sleep 10
done
echo "--- Database virus di /var/lib/clamav ---"
ls -lh /var/lib/clamav/ || true
# JANGAN pakai: ls /var/lib/clamav/*.cvd /var/lib/clamav/*.cld
# ls keluar nonzero bila SALAH SATU pola tidak cocok (mis. hanya ada .cvd,
# tidak ada .cld), sehingga database yang sudah terunduh (108M) keliru
# dianggap kosong -> RESULT: ERROR palsu. Hitung file database dengan find:
# cocok bila ada .cvd ATAU .cld, berapa pun jumlahnya.
db_count=$(find /var/lib/clamav -maxdepth 1 -type f \( -name '*.cvd' -o -name '*.cld' \) 2>/dev/null | wc -l)
db_count=$(echo "$db_count" | tr -d ' ')
echo "File database virus (.cvd/.cld) ditemukan: $db_count"
find /var/lib/clamav -maxdepth 1 -type f \( -name '*.cvd' -o -name '*.cld' \) -exec ls -lh {} \; 2>/dev/null || true
if [ "$db_count" -eq 0 ]; then
  echo "Database virus kosong/tidak ada, scan tidak dijalankan"
  echo "RESULT: ERROR"
  exit 2
fi
# Pastikan file database terbaca user runner (freshclam menulis sbg clamav).
find /var/lib/clamav -maxdepth 1 -type f \( -name '*.cvd' -o -name '*.cld' \) -exec sudo chmod a+r {} \; 2>/dev/null || true
if [ "$fresh_ok" -ne 1 ]; then
  echo "freshclam gagal tetapi database lama ada, lanjut scan dengan database itu"
fi
echo "--- File yang discan ---"
find scan-bersih-video -type f | sort
echo "--- Hasil clamscan ---"
sudo clamscan -r --infected --no-summary --database=/var/lib/clamav scan-bersih-video
code=$?
echo "clamscan exit code: $code"
if [ "$code" -eq 0 ]; then
  echo "RESULT: CLEAN"
elif [ "$code" -eq 1 ]; then
  echo "RESULT: INFECTED"
  exit 1
else
  echo "RESULT: ERROR"
  exit 2
fi
