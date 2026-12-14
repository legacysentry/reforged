# Legacy Sentry Reforged

A Godot 4.8 client for the [Legacy Sentry](https://legacysentry.ru/) Counter-Strike 1.6 server.
Explore `de_dust2_2x2` as a dark fantasy citadel with new scenery, lighting and animated characters.

<p><img src="docs/citadel.webp" alt="Citadel panorama" width="32.9%"/>
<img src="docs/radar.webp" alt="Radar" width="32.9%"/>
<img src="docs/arch.webp" alt="Stone arch" width="32.9%"/></p>


[Controls, screenshots and development notes in Russian](README.ru.md)

## Run on Apple Silicon

Install Godot 4.8, Xcode Command Line Tools and Python 3. Build LegacySentry2 separately.
The client reads the engine sources and game data from `~/code/legacysentry2/client`.
Set `LS2_ROOT` to the root of your LegacySentry2 checkout if it lives elsewhere.
The game files and map are external dependencies.

```sh
./Play.command
```

The first run imports the assets and builds the Xash3D adapter. Select **Войти на сервер** to join a match.
Use `./Play.command -- connect` to join directly.

## Credits

See the [GTML license](addons/gtml/LICENSE.md), [Oswald license](arena/fonts/Oswald-LICENSE.txt)
and [Poly Haven texture credits](arena/ruins/pbr/README.md).
The soundtrack is [Medieval Forest Fantasy](https://opengameart.org/content/medieval-forest-fantasy)
by Tausdei (2021), licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).
The original OGG is unchanged. Godot controls looping and volume.
