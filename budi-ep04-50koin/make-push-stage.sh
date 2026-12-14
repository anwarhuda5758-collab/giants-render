#!/usr/bin/env bash
# Susun mirror layout repo giants-render di ../push-stage/ (paket utuh siap push,
# termasuk keyframe v2 preview + VO asli; total <25 MB).
# Layout repo: .github/workflows/render-budi-ep04.yml
#              budi-ep04-50koin/render-github/** (tanpa .github, work, output)
set -euo pipefail
cd "$(dirname "$0")"
STAGE="../push-stage"
rm -rf "$STAGE"
mkdir -p "$STAGE/.github/workflows" "$STAGE/budi-ep04-50koin/render-github"
cp .github/workflows/render-budi-ep04.yml "$STAGE/.github/workflows/"
for f in render.sh qc.sh make_audio.py make-push-stage.sh timing.tsv scenes.tsv README.md; do
  cp "$f" "$STAGE/budi-ep04-50koin/render-github/"
done
mkdir -p "$STAGE/budi-ep04-50koin/render-github/cues" \
         "$STAGE/budi-ep04-50koin/render-github/keyframes" \
         "$STAGE/budi-ep04-50koin/render-github/audio"
cp cues/*.txt "$STAGE/budi-ep04-50koin/render-github/cues/"
cp keyframes/README.md keyframes/*.png "$STAGE/budi-ep04-50koin/render-github/keyframes/"
cp audio/README.md audio/vo-user.wav "$STAGE/budi-ep04-50koin/render-github/audio/"
echo "STAGE OK $STAGE"
find "$STAGE" -type f | sort
