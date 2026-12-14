# Legacy Sentry Reforged

A Godot 4.8 client for the [Legacy Sentry](https://legacysentry.ru/) Counter-Strike 1.6 server.
Explore `de_dust2_2x2` as a dark fantasy citadel with new scenery, lighting and animated characters.

<p><img src="docs/citadel.webp" alt="Citadel panorama" width="32.9%"/>
<img src="docs/radar.webp" alt="Radar" width="32.9%"/>
<img src="docs/arch.webp" alt="Stone arch" width="32.9%"/></p>


[Controls, screenshots and development notes in Russian](README.ru.md)

## Play on Windows x64

Download the `windows-x64` artifact from a successful [CI run](https://github.com/legacysentry/reforged/actions).
Extract the artifact, then extract the game ZIP into a writable folder.
Keep `Reforged.exe`, `Reforged.pck` and the `runtime` folder together. Start `Reforged.exe`.
Select **Войти на сервер** to connect. The server must be running `de_dust2_2x2`.

The ZIP includes the map, game data and an Xash3D build that communicates with Godot over local UDP.
The game does not require Godot, Python or a separate LegacySentry2 checkout.
To check the installation without joining a server, run the following command in PowerShell.

```powershell
.\Reforged.exe --headless --log-file runtime-check.log -- check-runtime
```

Look for `Reforged runtime OK` in the log. The check loads the map, starts Xash3D, verifies a session
packet and waits for the engine to exit. It does not test the video driver or a live match.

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

## Build for Windows

Run `python ci/windows.py` from a clean checkout on Windows x64 with Python 3.11 or later.
The script verifies Godot 4.8, the templates, the
[Windows distribution](https://legacysentry.ru/download/LegacySentry.zip)
and `ci/runtime/xash.dll` against pinned SHA-256 hashes. It tests the extracted ZIP before CI uploads it.
The package omits the stock updater configuration so it cannot replace the custom DLL.

To rebuild the DLL, set `LS2_ROOT` to a LegacySentry2 checkout with its client submodules initialized.
The bundled build uses revision `64bec8f4da7a622180652780511a3fa8c73146c9`.
Run `bash arena/native/build-windows.sh` with Docker on macOS or Linux.
Review `arena/native/.cache/windows/xash.dll`, copy it to `ci/runtime/` and update `DLL_SHA256` in
`ci/runtime_package.py`. When the official distribution changes, review the new archive and update
`ARCHIVE_SHA256` before rebuilding. CI does not need access to the private repository.

## Releases

Squash PRs into `main` with a Conventional Commit title. Use `fix:` for patches, `feat:` for minor versions,
and `!:` or a `BREAKING CHANGE:` footer for major versions. Preserve the footer in the PR body.
Use `docs:` for documentation alone. These changes do not trigger a release on their own.

Release Please proposes the first version as `0.0.1`. Keep the generated title and body when merging the release PR.
The Release workflow uses GitHub Actions to create release PRs, tag merged releases and upload the Windows ZIP.
If GitHub requests approval for CI on a bot PR, a maintainer with write access can approve the run.

After merge, the Release workflow builds from the tag and publishes the draft once the ZIP verifies.
Retry failed jobs in the original run to reuse the artifact. To resume an existing draft, run Release on `main`
with its tag (for example, `v0.0.1`). A different file with the same name stops publication.
