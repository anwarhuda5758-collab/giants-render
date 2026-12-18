#!/usr/bin/env bash
# Segmen 2 render paralel DJ jedag jedug: detik 640-960 dari 1918.
set -euo pipefail
export SEG_START=640 DUR=320 GLOBAL_DUR=1918 SEGMENT_MODE=1
export OUT_NAME=dj-jedag-seg2 NO_PAKET=1
exec bash dj-tiktok-jedag-jedug.sh
