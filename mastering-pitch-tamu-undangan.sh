#!/usr/bin/env bash
# Satu lagu dari batch 12: tamu-undangan (pitch +3, mastering -14 LUFS).
set -euo pipefail
ONLY=tamu-undangan exec bash "$(dirname "$0")/mastering-pitch-12.sh"
