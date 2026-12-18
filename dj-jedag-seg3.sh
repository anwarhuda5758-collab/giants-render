#!/usr/bin/env bash
# Segmen 3 render paralel DJ jedag jedug: detik 960-1280 dari 1918.
set -euo pipefail
export SEG_START=960 DUR=320 GLOBAL_DUR=1918 SEGMENT_MODE=1
export OUT_NAME=dj-jedag-seg3 NO_PAKET=1
exec bash dj-tiktok-jedag-jedug.sh
