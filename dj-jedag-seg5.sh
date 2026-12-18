#!/usr/bin/env bash
# Segmen 5 render paralel DJ jedag jedug: detik 1600-1918 dari 1918.
set -euo pipefail
export SEG_START=1600 DUR=318 GLOBAL_DUR=1918 SEGMENT_MODE=1
export OUT_NAME=dj-jedag-seg5 NO_PAKET=1
exec bash dj-tiktok-jedag-jedug.sh
