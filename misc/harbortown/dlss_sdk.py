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


def fetch_sdk(output, platform):
    manifest = json.loads(MANIFEST.read_text())
    prefix = "lib/Linux_x86_64/" if platform == "linuxbsd" else "lib/Windows_x86_64/"
    for name, expected in manifest["sha256"].items():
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


def stage_runtime(sdk, output, platform):
    manifest = json.loads(MANIFEST.read_text())
    name = manifest["runtime"][platform]
    for source_name, destination_name in [(name, Path(name).name), ("LICENSE.txt", "NVIDIA-DLSS-LICENSE.txt")]:
        source = sdk / source_name
        if not source.is_file() or digest(source) != manifest["sha256"][source_name]:
            raise ValueError(f"Missing or altered NVIDIA SDK file: {source_name}")
        output.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, output / destination_name)
    (output / "NVIDIA-DLSS-PROVENANCE.json").write_text(json.dumps({
        "repository": manifest["repository"], "revision": manifest["revision"],
        "runtime": name, "sha256": manifest["sha256"][name],
        "license_sha256": manifest["sha256"]["LICENSE.txt"],
    }, indent=2) + "\n")


def verify_staged_runtime(output, platform):
    manifest = json.loads(MANIFEST.read_text())
    name = manifest["runtime"][platform]
    expected = {Path(name).name, "NVIDIA-DLSS-LICENSE.txt", "NVIDIA-DLSS-PROVENANCE.json"}
    if {path.name for path in output.iterdir()} != expected:
        raise ValueError("Unexpected DLSS runtime contents")
    if any(path.is_symlink() or not path.is_file() for path in output.iterdir()):
        raise ValueError("DLSS runtime files must be regular files")
    if digest(output / Path(name).name) != manifest["sha256"][name]:
        raise ValueError("Staged DLSS runtime checksum mismatch")
    if digest(output / "NVIDIA-DLSS-LICENSE.txt") != manifest["sha256"]["LICENSE.txt"]:
        raise ValueError("Staged DLSS license checksum mismatch")
    data = json.loads((output / "NVIDIA-DLSS-PROVENANCE.json").read_text())
    expected_data = {"repository": manifest["repository"], "revision": manifest["revision"],
                     "runtime": name, "sha256": manifest["sha256"][name],
                     "license_sha256": manifest["sha256"]["LICENSE.txt"]}
    if data != expected_data:
        raise ValueError("Staged DLSS provenance mismatch")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--platform", required=True, choices=["linuxbsd", "windows"])
    parser.add_argument("--output", type=Path, required=True, help="External SDK cache directory")
    parser.add_argument("--stage-runtime", type=Path, help="Directory beside the engine or game executable")
    args = parser.parse_args()
    fetch_sdk(args.output, args.platform)
    if args.stage_runtime:
        stage_runtime(args.output, args.stage_runtime, args.platform)
