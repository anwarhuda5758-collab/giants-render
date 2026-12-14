#!/usr/bin/env bash
set -euo pipefail
pip install -q pillow
cd "$(dirname "$0")/asmr-revisi-hewan"
python3 render.py
mkdir -p ../../output
cp -v *.mp4 ../../output/ 2>/dev/null || true
