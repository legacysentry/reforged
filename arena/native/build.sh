#!/usr/bin/env bash
# Build our rendering adapter from the user's local LegacySentry engine.
set -euo pipefail
cd "$(dirname "$0")"
source_dir="${LS2_ROOT:-$HOME/code/legacysentry2}/client"
src="$source_dir/xash3d-fwgs"
assets="$source_dir/game"
cache="$PWD/.cache"
dist="$cache/game"
[ "$(uname -sm)" = "Darwin arm64" ] || { echo "Requires macOS arm64" >&2; exit 1; }
for file in "$src/waf" "$assets/cstrike/cl_dlls/client_arm64.dylib" "$assets/SDL2.framework/SDL2"; do
  test -f "$file" || { echo "Missing $file" >&2; exit 1; }
done
mkdir -p "$cache/xash3d-fwgs" "$dist/cstrike"
touch "$cache/.gdignore"
rsync -a --exclude '.git' --exclude '.lock-waf*' --exclude '.waf*' --exclude '__pycache__' "$src/" "$cache/xash3d-fwgs/"
rsync -a "$source_dir/common/" "$cache/common/"
rsync -a "$source_dir/scripts/" "$cache/scripts/"
mkdir -p "$cache/cs16-client/3rdparty"
rsync -a --exclude .git "$source_dir/cs16-client/3rdparty/monocypher" "$cache/cs16-client/3rdparty/"
rsync -a "$assets/SDL2.framework" "$dist/"
rsync -a "$assets/cstrike/cl_dlls" "$dist/cstrike/"
python3 patch.py "$cache/xash3d-fwgs/engine"
cd "$cache/xash3d-fwgs"
./waf configure -T release --backend-production --backend-api-url=https://legacysentry.ru --sdl2="$dist/SDL2.framework" -o "$cache/build"
./waf build install -o "$cache/build" --destdir="$dist" -j6
# The read-only mount deliberately excludes player configuration and downloads.
for game in cstrike valve; do
  mkdir -p "$cache/content/$game"
  for f in "$assets/$game/"*; do
    case "$(basename "$f")" in
      *.cfg|*.key|*.log|*.dem|*.dylib|cl_dlls|dlls|addons|downloads|save|SAVE|screenshots) continue ;;
    esac
    ln -sfn "$f" "$cache/content/$game/$(basename "$f")"
  done
done
cp "$source_dir/config/cstrike/default.cfg" "$dist/cstrike/default.cfg"
