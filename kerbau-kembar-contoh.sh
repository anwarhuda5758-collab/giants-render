#!/usr/bin/env bash
# kerbau-kembar-contoh.sh — contoh 5 detik saja, 2 bagian penuh kanan-kiri.
# Kiri 960x1080 normal + kanan 960x1080 mirror, crop penuh, tanpa blur/kotak.
# Hasil: output/kerbau1-horizontal-contoh.mp4 (1920x1080)
set -euo pipefail
CONTOH_SAJA=1 exec bash kerbau-horizontal.sh
