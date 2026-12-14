#!/usr/bin/env bash
# Render paralel 5/5: slot file berikutnya.
# Isi render-5-target.txt dengan nama script file ke-5, mis. render-senja-02.sh
set -euo pipefail
cd "$(dirname "$0")"
TARGET="$(tr -d ' \n\r' < render-5-target.txt)"
if [ -z "$TARGET" ] || [ ! -f "$TARGET" ]; then
  echo "Slot 5 belum diisi: tulis nama script file ke-5 di render-5-target.txt" >&2
  exit 1
fi
bash "$TARGET"
