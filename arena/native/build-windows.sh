#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
client="${LS2_ROOT:-$HOME/code/legacysentry2}/client"
mkdir -p .cache/windows/source
cp patch.py arena.inc *.h windows.sh .cache/windows/source/
docker build -t reforged-mingw:local - <Dockerfile.windows
docker run --rm --network none \
 -v "$client/xash3d-fwgs:/client/xash3d-fwgs:ro" \
 -v "$client/common:/client/common:ro" \
 -v "$client/scripts:/client/scripts:ro" \
 -v "$client/cs16-client/3rdparty/monocypher:/client/cs16-client/3rdparty/monocypher:ro" \
 -v "$PWD/.cache/windows/source:/adapter:ro" \
 -v "$PWD/.cache/windows:/output" reforged-mingw:local bash /adapter/windows.sh
