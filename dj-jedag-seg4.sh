#!/usr/bin/env bash
# Segmen 4 render paralel DJ jedag jedug: detik 1280-1600 dari 1918.
set -euo pipefail
export SEG_START=1280 DUR=320 GLOBAL_DUR=1918 SEGMENT_MODE=1
export OUT_NAME=dj-jedag-seg4 NO_PAKET=1
exec bash dj-tiktok-jedag-jedug.sh
