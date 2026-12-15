#!/usr/bin/env bash
# Satu lagu dari batch 12: dahlia (pitch +3, mastering -14 LUFS).
set -euo pipefail
ONLY=dahlia exec bash "$(dirname "$0")/mastering-pitch-12.sh"
