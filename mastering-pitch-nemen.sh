#!/usr/bin/env bash
# Satu lagu dari batch 12: nemen (pitch +3, mastering -14 LUFS).
set -euo pipefail
ONLY=nemen exec bash "$(dirname "$0")/mastering-pitch-12.sh"
