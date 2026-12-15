#!/usr/bin/env bash
# Satu lagu dari batch 12: rasah-bali (pitch +3, mastering -14 LUFS).
set -euo pipefail
ONLY=rasah-bali exec bash "$(dirname "$0")/mastering-pitch-12.sh"
