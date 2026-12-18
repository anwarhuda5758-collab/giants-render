#!/usr/bin/env bash
# Segmen 1 render paralel DJ jedag jedug: detik 320-640 dari 1918.
set -euo pipefail
export SEG_START=320 DUR=320 GLOBAL_DUR=1918 SEGMENT_MODE=1
export OUT_NAME=dj-jedag-seg1 NO_PAKET=1
exec bash dj-tiktok-jedag-jedug.sh
