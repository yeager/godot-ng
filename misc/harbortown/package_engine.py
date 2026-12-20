"""Assemble matched editor/templates and checksums from CI build artifacts."""

import hashlib
import json
import os
import re
import shutil
import zipfile
from pathlib import Path
from typing import Any

from dlss_sdk import verify_staged_runtime
from windows_runtime import verify as verify_windows_runtime

source = os.environ["GITHUB_SHA"]
assert re.fullmatch(r"[0-9a-f]{40}", source)
version = "4.8.stable_harbortown2"
inputs = Path("harbortown-build")
windows_license, windows_provenance = verify_windows_runtime(inputs)
out = Path("harbortown-dist")
out.mkdir()
editor = inputs / "godot-harbortown-linux.x86_64"
assert editor.read_bytes()[:4] == b"\x7fELF"
editor.chmod(0o755)
runtimes = {}
for platform in ("linuxbsd", "windows"):
    directory = inputs / "dlss" / platform
    verify_staged_runtime(directory, platform)
    files = sorted(directory.iterdir())
    assert len(files) == 3 and all(file.is_file() for file in files), directory
    runtimes[platform] = files

with zipfile.ZipFile(out / "godot-harbortown-linux-x86_64.zip", "w", zipfile.ZIP_DEFLATED) as archive:
    archive.write(editor, editor.name)
    archive.write("LICENSE.txt", "LICENSE.txt")
    archive.write("COPYRIGHT.txt", "COPYRIGHT.txt")
    for file in runtimes["linuxbsd"]:
        archive.write(file, file.name)
work = out / "template-work"
app = work / "macos_template.app"
shutil.copytree("misc/dist/macos_template.app", app)
(app / "Contents/MacOS").mkdir()
for mode in ("release", "debug"):
    for arch in ("x86_64", "arm64"):
        binary = inputs / f"godot_macos_{mode}.{arch}"
        assert binary.is_file()
        assert binary.read_bytes()[:4] == b"\xcf\xfa\xed\xfe"
        dest = app / "Contents/MacOS" / binary.name
        shutil.copy2(binary, dest)
        dest.chmod(0o755)
with zipfile.ZipFile(work / "macos.zip", "w", zipfile.ZIP_DEFLATED) as archive:
    for file in sorted(app.rglob("*")):
        if file.is_file():
            archive.write(file, file.relative_to(work).as_posix())
with zipfile.ZipFile(out / "godot-harbortown-export-templates.tpz", "w", zipfile.ZIP_DEFLATED) as archive:
    archive.writestr("templates/version.txt", version + "\n")
    archive.write("LICENSE.txt", "templates/LICENSE.txt")
    archive.write("COPYRIGHT.txt", "templates/COPYRIGHT.txt")
    archive.write(windows_license, "templates/MICROSOFT-D3D12-LICENSE.txt")
    archive.write(windows_provenance, "templates/MICROSOFT-D3D12-PROVENANCE.json")
    for mode in ("release", "debug"):
        for name in (f"linux_{mode}.x86_64", f"windows_{mode}_x86_64.exe"):
            file = inputs / name
            assert file.is_file(), file
            assert file.read_bytes()[:4] == b"\x7fELF" if name.startswith("linux") else file.read_bytes()[:2] == b"MZ"
            if name.startswith("linux"):
                file.chmod(0o755)
            archive.write(file, "templates/" + name)
        console = inputs / f"windows_{mode}_x86_64.console.exe"
        if console.exists():
            archive.write(console, "templates/" + console.name)
    for dll in sorted(inputs.glob("*.dll")):
        archive.write(dll, "templates/" + dll.name)
    archive.write(work / "macos.zip", "templates/macos.zip")
    for platform, files in runtimes.items():
        for file in files:
            archive.write(file, f"templates/dlss/{platform}/{file.name}")
shutil.rmtree(work)
for archive_path in out.iterdir():
    with zipfile.ZipFile(archive_path) as archive:
        assert all(not n.startswith("/") and ".." not in Path(n).parts for n in archive.namelist())
        assert archive.testzip() is None
manifest: dict[str, Any] = {
    "repository": "yeager/godot-ng",
    "source_revision": source,
    "template_version": version,
    "assets": {},
}
manifest["upstream"] = {
    "repository": "godotengine/godot",
    "tag": "4.8-stable",
    "source_revision": "6b1d9928daae3867beddb1110a99468b4b09cf34",
}
manifest["windows_runtime"] = json.loads(windows_provenance.read_text())
sdk = json.loads(Path("misc/harbortown/dlss_sdk.json").read_text())
manifest["dlss"] = {
    "sdk_revision": sdk["revision"],
    "super_resolution": True,
    "frame_generation": False,
    "ray_reconstruction": False,
    "linux_editor_files": [file.name for file in runtimes["linuxbsd"]],
    "runtime_files": {platform: [file.name for file in files] for platform, files in runtimes.items()},
}
for file in sorted(out.iterdir()):
    manifest["assets"][file.name] = {
        "sha256": hashlib.sha256(file.read_bytes()).hexdigest(),
        "size": file.stat().st_size,
    }
(out / "engine-build.json").write_text(json.dumps(manifest, indent=2) + "\n")
(out / "SHA256SUMS").write_text(
    "".join(
        hashlib.sha256(p.read_bytes()).hexdigest() + "  " + p.name + "\n" for p in sorted(out.iterdir()) if p.is_file()
    )
)
