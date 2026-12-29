#!/usr/bin/env python3
"""Fetch a pinned optional NVIDIA SDK outside the source tree and stage its runtime."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import tempfile
import urllib.request

MANIFEST = Path(__file__).with_suffix(".json")


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def fetch_sdk(output, platform, ray_reconstruction=False):
    manifest = json.loads(MANIFEST.read_text())
    prefix = "lib/Linux_x86_64/" if platform == "linuxbsd" else "lib/Windows_x86_64/"
    for name, expected in manifest["sha256"].items():
        if not ray_reconstruction and name in manifest.get("ray_reconstruction", {}).values():
            continue
        if not (name == "LICENSE.txt" or name.startswith("include/") or name.startswith(prefix)):
            continue
        target = output / name
        if target.is_file() and digest(target) == expected:
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        url = f'https://raw.githubusercontent.com/{manifest["repository"]}/{manifest["revision"]}/{name}'
        temporary = None
        try:
            with tempfile.NamedTemporaryFile(dir=target.parent, delete=False) as stream:
                temporary = Path(stream.name)
                with urllib.request.urlopen(url, timeout=120) as response:
                    shutil.copyfileobj(response, stream)
            if digest(temporary) != expected:
                raise ValueError(f"NVIDIA SDK checksum mismatch: {name}")
            temporary.replace(target)
        finally:
            if temporary is not None:
                temporary.unlink(missing_ok=True)
    return manifest


def _runtime_files(manifest, platform, ray_reconstruction):
    name = manifest["runtime"][platform]
    files = {name: Path(name).name, "LICENSE.txt": "NVIDIA-DLSS-LICENSE.txt"}
    data = {"repository": manifest["repository"], "revision": manifest["revision"],
            "runtime": name, "sha256": manifest["sha256"][name],
            "license_sha256": manifest["sha256"]["LICENSE.txt"]}
    if ray_reconstruction:
        rr = manifest["ray_reconstruction"][platform]
        files[rr] = Path(rr).name
        data["ray_reconstruction"] = {"runtime": rr, "sha256": manifest["sha256"][rr]}
    return files, data


def stage_runtime(sdk, output, platform, ray_reconstruction=False):
    manifest = json.loads(MANIFEST.read_text())
    files, data = _runtime_files(manifest, platform, ray_reconstruction)
    for name in files:
        source = sdk / name
        if not source.is_file() or digest(source) != manifest["sha256"][name]:
            raise ValueError(f"Missing or altered NVIDIA SDK file: {name}")
    output.mkdir(parents=True, exist_ok=True)
    for name, destination in files.items():
        shutil.copy2(sdk / name, output / destination)
    (output / "NVIDIA-DLSS-PROVENANCE.json").write_text(json.dumps(data, indent=2) + "\n")


def verify_staged_runtime(output, platform, ray_reconstruction=False):
    manifest = json.loads(MANIFEST.read_text())
    files, expected_data = _runtime_files(manifest, platform, ray_reconstruction)
    expected = set(files.values()) | {"NVIDIA-DLSS-PROVENANCE.json"}
    if {path.name for path in output.iterdir()} != expected:
        raise ValueError("Unexpected DLSS runtime contents")
    if any(path.is_symlink() or not path.is_file() for path in output.iterdir()):
        raise ValueError("DLSS runtime files must be regular files")
    for name, destination in files.items():
        if digest(output / destination) != manifest["sha256"][name]:
            raise ValueError(f"Staged DLSS checksum mismatch: {destination}")
    if json.loads((output / "NVIDIA-DLSS-PROVENANCE.json").read_text()) != expected_data:
        raise ValueError("Staged DLSS provenance mismatch")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--platform", required=True, choices=["linuxbsd", "windows"])
    parser.add_argument("--output", type=Path, required=True, help="External SDK cache directory")
    parser.add_argument("--stage-runtime", type=Path, help="Directory beside the engine or game executable")
    parser.add_argument("--ray-reconstruction", action="store_true", help="Also fetch and stage the DLSSD runtime")
    args = parser.parse_args()
    fetch_sdk(args.output, args.platform, args.ray_reconstruction)
    if args.stage_runtime:
        stage_runtime(args.output, args.stage_runtime, args.platform, args.ray_reconstruction)
