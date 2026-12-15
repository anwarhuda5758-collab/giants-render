#!/usr/bin/env bash
set -euo pipefail
bash tsukuyomi-2-demucs.sh
MODEL_URL="https://tyc.rei-yumesaki.net/files/voice/tyc-rvc.zip" bash tsukuyomi-3-inferensi.sh
ls -lh output
