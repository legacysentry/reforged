#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
[[ $# == 3 && $1 =~ ^[0-9]{1,5}$ && $2 =~ ^[0-9a-fA-F]{16,96}$ ]] || exit 64
[[ $3 == 176.213.142.142:27015 || $3 =~ ^127\.0\.0\.1:[0-9]{1,5}$ || $3 == offline ]] || exit 64
(( $1 > 0 && $1 <= 65535 )) || exit 64
cache="$PWD/.cache"
[ -x "$cache/game/xash3d" ] || { echo "Run bash arena/native/build.sh first" >&2; exit 1; }
umask 077
export ARENA_PORT=$1 ARENA_KEY=$2
export HOME="$cache/profile"
mkdir -p "$HOME"
export XASH3D_BASEDIR="$cache/game" XASH3D_RODIR="$cache/content"
cd "$XASH3D_BASEDIR"
args=(-game cstrike -windowed -width 640 -height 480 -noenginemouse -nojoy -nointro
    +fps_max 100 +gl_vsync 0 +cl_timeout 15 +name Arena +cl_hide_motd 1 +hud_fastswitch 1)
if [[ $3 != offline ]]; then
    args+=(+connect "$3" gs)
fi
exec ./xash3d "${args[@]}" >"$HOME/session.log" 2>&1
