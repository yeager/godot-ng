#!/usr/bin/env python3
"""Build desktop artifacts for the pinned Harbortown engine workflow."""
import os
from pathlib import Path
import shutil
import subprocess

from dlss_sdk import fetch_sdk, stage_runtime

platform = os.environ["ENGINE_PLATFORM"]
target = os.environ["ENGINE_TARGET"]
assert platform in {"linuxbsd", "windows", "macos"}
assert target in {"editor", "template_release", "template_debug"}
# The Windows SDK import library and NGX integration currently require MSVC.
# Reject unsupported cross-builds before fetching/staging dependencies.
if platform == "windows" and os.name != "nt":
    raise SystemExit("The complete Harbortown Windows engine requires an MSVC Windows build host for NGX DLSS. MinGW cross-builds are currently unsupported. Use the existing Windows engine workflow; do not silently omit DLSS.")
out = Path("harbortown-build")
out.mkdir(exist_ok=True)
mode = target.removeprefix("template_")
sdk = None
if platform in {"linuxbsd", "windows"}:
    sdk = Path(os.environ.get("RUNNER_TEMP", str(Path.home() / ".cache"))) / "godot-ng-dlss-sdk"
    fetch_sdk(sdk, platform)
    stage_runtime(sdk, Path("bin"), platform)
    stage_runtime(sdk, out / "dlss" / platform, platform)

for arch in (["x86_64", "arm64"] if platform == "macos" else ["x86_64"]):
    command = ["scons", f"platform={platform}", f"target={target}", f"arch={arch}",
               "debug_symbols=no", "lto=none", "-j2"]
    if sdk is not None:
        command.append(f"ngx_sdk_path={sdk.resolve()}")
    if target != "template_release":
        command.append("disable_path_overrides=no")
    if platform == "macos" and arch == "x86_64":
        command.append("metal=no")
    subprocess.run(command, check=True)
    suffix = ".exe" if platform == "windows" else ""
    binary = Path("bin") / f"godot.{platform}.{target}.{arch}{suffix}"
    assert binary.is_file(), binary
    if target == "editor":
        destination = "godot-harbortown-linux.x86_64"
    elif platform == "windows":
        destination = f"windows_{mode}_x86_64.exe"
    elif platform == "linuxbsd":
        destination = f"linux_{mode}.x86_64"
    else:
        destination = f"godot_macos_{mode}.{arch}"
    shutil.copy2(binary, out / destination)
    if platform == "windows":
        console = binary.with_name(binary.stem + ".console.exe")
        if console.exists():
            shutil.copy2(console, out / f"windows_{mode}_x86_64.console.exe")
    if platform != "macos" or arch == "arm64":
        run = subprocess.run([str(binary.resolve()), "--headless", "--version"],
                             check=True, capture_output=True, text=True)
        print(run.stdout)
        assert "4.8.stable_harbortown1.harbortown" in run.stdout
if platform == "windows":
    for dll in Path("bin").rglob("*.dll"):
        if dll.name == "nvngx_dlss.dll":
            continue
        name = dll.name if ".x86_64." in dll.name else dll.stem + ".x86_64.dll"
        shutil.copy2(dll, out / name)
