#!/usr/bin/env bash
# Satu lagu dari batch 12: tunggal-eka (pitch +3, mastering -14 LUFS).
set -euo pipefail
ONLY=tunggal-eka exec bash "$(dirname "$0")/mastering-pitch-12.sh"
