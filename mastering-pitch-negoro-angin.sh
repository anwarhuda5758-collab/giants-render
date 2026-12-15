#!/usr/bin/env bash
# Satu lagu dari batch 12: negoro-angin (pitch +3, mastering -14 LUFS).
set -euo pipefail
ONLY=negoro-angin exec bash "$(dirname "$0")/mastering-pitch-12.sh"
