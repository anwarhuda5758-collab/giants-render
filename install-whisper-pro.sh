#!/usr/bin/env bash
set -euo pipefail
python3 -m pip install --upgrade pip
python3 -m pip install faster-whisper
python3 -c "import faster_whisper; print('faster-whisper OK', faster_whisper.__version__)"
mkdir -p output
python3 -c "import faster_whisper; open('output/whisper-pro.txt','w').write('faster-whisper '+faster_whisper.__version__+' terpasang di GitHub Actions Pro\n')"
cat output/whisper-pro.txt
