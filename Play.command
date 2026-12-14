#!/bin/zsh
set -eu
cd -- "${0:A:h}"

for engine in /Applications/Godot.app/Contents/MacOS/Godot \
              "$HOME/Applications/Godot.app/Contents/MacOS/Godot" \
              "${commands[godot]:-}" /opt/homebrew/bin/godot /usr/local/bin/godot; do
    if [[ -x "$engine" && -f "$engine" ]]; then
        # A fresh checkout contains source assets but no Godot import cache.
        if [[ ! -f .godot/global_script_class_cache.cfg ]] || ! grep -q 'GtmlView' .godot/global_script_class_cache.cfg; then
            print 'Подготовка интерфейса GTML…'
            "$engine" --headless --path "$PWD" --import
        fi
        for asset in arena/*.glb arena/arsenal/*.glb(N) arena/ruins/pbr/*.jpg arena/fonts/oswald-bold.woff2 arena/icons/LegacySentry.png wear.png aether.wav confirm.wav fall.wav medieval_forest_fantasy.ogg; do
            cache=(.godot/imported/"${asset:t}"-*.md5(N))
            if (( ! ${#cache} )) || [[ "$asset" -nt "${cache[1]}" ]]; then
                print 'Подготовка игровых ресурсов…'
                "$engine" --headless --path "$PWD" --import
                break
            fi
        done
        native=arena/native
        adapter="$native/.cache/game/libxash.dylib"
        for src in "$native"/{build.sh,arena.inc,arena.h,sentry.h,pickups.h,portals.h,buildings.h,patch.py}; do
            if [[ ! -x "$native/.cache/game/xash3d" || "$src" -nt "$adapter" ]]; then
                print 'Подготовка игрового клиента LegacySentry…'
                /bin/bash "$native/build.sh" || print -u2 'Сборка не удалась. Для подключения нужен игровой клиент LegacySentry.'
                break
            fi
        done
        exec "$engine" --path "$PWD" "$@"
    fi
done

print -u2 'Не найден Godot 4. Установите Godot.app в папку «Программы».'
exit 1
