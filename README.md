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

## Windows x64 preview

Download the `windows-x64` artifact from a successful [CI run](https://github.com/legacysentry/reforged/actions).
Extract both ZIP files and keep `Reforged.exe` and `Reforged.pck` together. Launch `Reforged.exe`.
The preview opens the client interface. Set `LS2_ROOT` to a local LegacySentry2 checkout to load the map.
Online play still requires the macOS adapter. The download excludes the engine adapter and third-party game data.

To build on Windows x64, run `python ci/windows.py` from a clean checkout with Python 3.11 or later.
The script downloads Godot 4.8 and its templates, verifies their hashes, runs tests and exports a ZIP under `dist/`.

## Releases

Squash PRs into `main` with a Conventional Commit title. Use `fix:` for patches, `feat:` for minor versions,
and `!:` or a `BREAKING CHANGE:` footer for major versions. Preserve the footer in the PR body.
Use `docs:` for documentation alone. These changes do not trigger a release on their own.

Release Please proposes the first version as `1.0.0`. Keep the generated title and body when merging the release PR.
The organization restricts PR creation by Actions. Configure a repository-scoped `RELEASE_PLEASE_TOKEN`
with write access to contents, issues and pull requests before the first run.
If GitHub requests approval for CI on a bot PR, a maintainer with write access can approve the run.

After merge, the Release workflow builds from the tag and publishes the draft once the ZIP verifies.
Retry failed jobs in the original run to reuse the artifact. To resume an existing draft, run Release on `main`
with its tag (for example, `v1.0.0`). A different file with the same name stops publication.
