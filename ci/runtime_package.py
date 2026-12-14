"""Combine the official Windows distribution and the Reforged engine build."""
import hashlib
from pathlib import Path
import shutil
import zipfile

URL = "https://legacysentry.ru/download/LegacySentry.zip"
ARCHIVE_SHA256 = "0ddf8135fa12950629ec5e87fae7d3d2815cbc2d9afb9c4248b98f0a0dc483ee"
DLL = Path(__file__).resolve().parent / "runtime/xash.dll"
DLL_SHA256 = "56fa70e214377ff5389254968d0d03d7ebc88019faf8d81269b9bd445cd039d4"
REQUIRED = {
    "legacysentry.exe", "sdl2.dll", "filesystem_stdio.dll", "ref_gl.dll",
    "cstrike/cl_dlls/client_amd64.dll", "cstrike/cl_dlls/menu_amd64.dll",
    "cstrike/maps/de_dust2_2x2.bsp", "cstrike/default.cfg", "valve/halflife.wad",
}


def verify(path, expected):
    with path.open("rb") as stream:
        actual = hashlib.file_digest(stream, "sha256").hexdigest()
    if actual != expected:
        raise ValueError(f"{path.name} changed ({actual}). Review and pin the new build before packaging.")


def add_runtime(package, archive):
    verify(archive, ARCHIVE_SHA256)
    verify(DLL, DLL_SHA256)
    seen = set()
    with zipfile.ZipFile(archive) as source:
        for entry in source.infolist():
            if entry.is_dir():
                continue
            prefix, _, name = entry.filename.partition("/")
            if prefix != "LegacySentry" or not name or ".." in name.split("/") or name.startswith("/") or "\\" in name:
                raise ValueError(f"Unexpected archive path: {entry.filename}")
            # The stock updater would overwrite the custom engine on the next launch.
            if name.lower() in ("xash.dll", "ls2-release.txt"):
                continue
            if name.lower() in seen:
                raise ValueError(f"Duplicate Windows path: {name}")
            seen.add(name.lower())
            with source.open(entry) as src, package.open("runtime/" + name, "w") as dest:
                shutil.copyfileobj(src, dest)
    if REQUIRED - seen:
        raise ValueError(f"Incomplete distribution: {REQUIRED - seen}")
    package.write(DLL, "runtime/xash.dll")
