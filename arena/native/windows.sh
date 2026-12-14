#!/usr/bin/env bash
# Run in the MinGW container. Keep the original checkout and macOS cache untouched.
set -euo pipefail
mkdir -p /tmp/frontend/.cache/cs16-client/3rdparty
cd /tmp/frontend
cp /adapter/{patch.py,arena.inc,*.h} .
cp -R /client/{xash3d-fwgs,common,scripts} .cache/
cp -R /client/cs16-client/3rdparty/monocypher .cache/cs16-client/3rdparty/
python3 patch.py .cache/xash3d-fwgs/engine
cd .cache/xash3d-fwgs
CC=x86_64-w64-mingw32-gcc-posix CXX=x86_64-w64-mingw32-g++-posix AR=x86_64-w64-mingw32-ar \
 WINRC="$PWD/../scripts/windres.sh" ./waf configure -T release -8 --backend-production \
 --backend-api-url=https://legacysentry.ru --sdl2=/opt/SDL2-2.32.10 -o /tmp/build
./waf build install -o /tmp/build --destdir=/tmp/game -j6
x86_64-w64-mingw32-strip --strip-debug /tmp/game/xash.dll
file /tmp/game/xash.dll
cp /tmp/game/xash.dll /output/
