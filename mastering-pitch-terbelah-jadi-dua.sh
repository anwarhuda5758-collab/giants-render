#!/usr/bin/env bash
# Satu lagu dari batch 12: terbelah-jadi-dua (pitch +3, mastering -14 LUFS).
set -euo pipefail
ONLY=terbelah-jadi-dua exec bash "$(dirname "$0")/mastering-pitch-12.sh"
