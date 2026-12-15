#!/usr/bin/env bash
# Satu lagu dari batch 12: ego-wong-tuo (pitch +3, mastering -14 LUFS).
set -euo pipefail
ONLY=ego-wong-tuo exec bash "$(dirname "$0")/mastering-pitch-12.sh"
