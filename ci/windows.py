"""Build and smoke-test the Windows x64 distribution on a Windows runner."""
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import urllib.request
import zipfile

ROOT = Path.cwd()
TOOLS = Path(tempfile.mkdtemp())
PREFIX = "https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_"


def download(name, expected):
    target = TOOLS / name
    urllib.request.urlretrieve(PREFIX + name, target)
    with target.open("rb") as stream:
        if hashlib.file_digest(stream, "sha256").hexdigest() != expected:
            raise RuntimeError(f"Checksum mismatch for {name}")
    return zipfile.ZipFile(target)


def run(exe, *args):
    log = TOOLS / "godot.log"
    log.unlink(missing_ok=True)
    result = subprocess.run([exe, "--headless", "--log-file", log, *args], timeout=300)
    result.check_returncode()
    output = log.read_text(encoding="utf-8")
    if "ERROR:" in output or "Godot Engine" not in output:
        raise RuntimeError(output[:4000] + output[4000:][-4000:])


with download("win64.exe.zip", "a7e86c1dcbf8a1846f5f26c3d35a2bdd222459b5fc74c52f13f4422941e38001") as editor:
    editor.extractall(TOOLS)
godot = TOOLS / "Godot_v4.8-stable_win64.exe"
templates = Path(os.environ["APPDATA"]) / "Godot/export_templates/4.8.stable"
templates.mkdir(parents=True, exist_ok=True)
with download("export_templates.tpz", "b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78") as archive:
    for name in archive.namelist():
        if name.startswith("templates/windows_") and "x86_64" in name:
            with archive.open(name) as src, (templates / Path(name).name).open("wb") as dst:
                shutil.copyfileobj(src, dst)

run(godot, "--import")
for test in ("settings", "transport"):
    run(godot, "--script", f"arena/{test}_test.gd")
dist = ROOT / "dist"
dist.mkdir(exist_ok=True)
exe = dist / "Reforged.exe"
run(godot, "--export-release", "Windows", exe)
os.chdir(dist)
run(exe, "--quit-after", "5")
version = (ROOT / "version.txt").read_text().strip()
with zipfile.ZipFile(f"Reforged-v{version}-windows-x64.zip", "w", zipfile.ZIP_DEFLATED) as package:
    for file in (exe, exe.with_suffix(".pck"), *dist.glob("*.dll")):
        if file.stat().st_size == 0:
            raise RuntimeError(f"Empty export: {file}")
        package.write(file, file.name)
    for name in ["CREDITS.md", "arena/fonts/Oswald-LICENSE.txt", "addons/gtml/LICENSE.md", "arena/ruins/pbr/README.md"]:
        package.write(ROOT / name, name)
