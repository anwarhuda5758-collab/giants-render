#!/usr/bin/env bash
set -uo pipefail
echo "=== Scan ClamAV skill Bersih-Video-Otomatis ==="
sudo apt-get update -qq
sudo apt-get install -y -qq clamav >/dev/null
clamscan --version
echo "--- File yang discan ---"
find scan-bersih-video -type f | sort
echo "--- Hasil clamscan ---"
clamscan -r --infected --no-summary scan-bersih-video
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
