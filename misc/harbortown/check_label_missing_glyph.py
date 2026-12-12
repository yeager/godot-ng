#!/usr/bin/env python3
"""Reject invalid font RID errors using a fresh, isolated headless profile."""
import os
from pathlib import Path
import subprocess
import shutil
import tempfile

platform = os.environ["ENGINE_PLATFORM"]
suffix = ".exe" if platform == "windows" else ""
arch = "arm64" if platform == "macos" else "x86_64"
binary = Path("bin") / f"godot.{platform}.template_debug.{arch}{suffix}"
with tempfile.TemporaryDirectory(prefix="label-font-probe-") as profile:
    project = Path(profile) / "project"
    project.mkdir()
    shutil.copy2("misc/harbortown/project.godot", project / "project.godot")
    shutil.copy2("misc/harbortown/label_missing_glyph_probe.gd", project / "label_missing_glyph_probe.gd")
    # This standalone script declares no global classes. Templates require the
    # cache normally emitted by editor import, even for an empty class list.
    (project / ".godot").mkdir()
    (project / ".godot/global_script_class_cache.cfg").write_text("list=[]\n")
    env = os.environ.copy()
    env["XDG_DATA_HOME"] = profile
    env["APPDATA"] = profile
    result = subprocess.run(
        [str(binary.resolve()), "--headless", "--path", str(project),
         "--script", "res://label_missing_glyph_probe.gd"],
        env=env, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        timeout=60, check=False,
    )
    print(result.stdout, end="")
    assert result.returncode == 0, result.returncode
    assert not any(line.startswith(("ERROR:", "SCRIPT ERROR:"))
                   for line in result.stdout.splitlines()), "Engine errors in probe"
    assert "Missing-glyph Label3D workload completed" in result.stdout
