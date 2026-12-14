#!/usr/bin/env bash
set -uo pipefail
echo "=== Scan ClamAV Lightpanda Browser ==="
sudo apt-get update -qq
sudo apt-get install -y -qq clamav clamav-freshclam >/dev/null
clamscan --version
sudo systemctl stop clamav-freshclam 2>/dev/null || true
sudo service clamav-freshclam stop 2>/dev/null || true
sudo mkdir -p /var/lib/clamav
sudo chown -R clamav:clamav /var/lib/clamav 2>/dev/null || true
fresh_ok=0
for attempt in 1 2 3; do
  echo "freshclam percobaan $attempt"
  if sudo freshclam --stdout; then fresh_ok=1; break; fi
  sleep 10
done
db_count=$(find /var/lib/clamav -maxdepth 1 -type f \( -name '*.cvd' -o -name '*.cld' \) 2>/dev/null | wc -l | tr -d ' ')
echo "File database virus: $db_count fresh_ok=$fresh_ok"
if [ "$db_count" -eq 0 ]; then echo "RESULT: ERROR"; exit 2; fi
find /var/lib/clamav -maxdepth 1 -type f \( -name '*.cvd' -o -name '*.cld' \) -exec sudo chmod a+r {} \; 2>/dev/null || true
mkdir -p scan-lightpanda output
echo "--- Clone source resmi ---"
git clone --depth 1 https://github.com/lightpanda-io/browser.git scan-lightpanda/source
git -C scan-lightpanda/source rev-parse HEAD
echo "--- Unduh binary release resmi x86_64 linux ---"
api=$(curl -fsSL https://api.github.com/repos/lightpanda-io/browser/releases/latest)
echo "$api" | grep -E '"tag_name"|browser_download_url' | head -n 20
url=$(echo "$api" | grep -oE 'https://github.com/lightpanda-io/browser/releases/download/[^"]*x86_64-linux' | head -n 1)
echo "URL binary: $url"
if [ -z "$url" ]; then echo "RESULT: ERROR binary x86_64 tidak ketemu"; exit 2; fi
curl -fL -o scan-lightpanda/lightpanda-x86_64-linux "$url"
ls -lh scan-lightpanda/lightpanda-x86_64-linux
sha256sum scan-lightpanda/lightpanda-x86_64-linux | tee output/sha256-lightpanda.txt
echo "Jumlah file source: $(find scan-lightpanda/source -type f | wc -l)"
echo "--- Hasil clamscan ---"
sudo clamscan -r --infected --database=/var/lib/clamav scan-lightpanda 2>&1 | tee output/clamscan-lightpanda.txt
code=${PIPESTATUS[0]}
echo "clamscan exit code: $code"
grep -E "Scanned files|Infected files" output/clamscan-lightpanda.txt || true
if [ "$code" -eq 0 ]; then echo "RESULT: CLEAN";
elif [ "$code" -eq 1 ]; then echo "RESULT: INFECTED"; exit 1;
else echo "RESULT: ERROR"; exit 2; fi
