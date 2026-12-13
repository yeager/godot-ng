"""Verify pinned Windows rendering dependencies before assembling engine archives."""
import hashlib
import json
from pathlib import Path

MANIFEST = Path(__file__).with_name("d3d12-runtime.json")
EXPECTED = {"D3D12Core.x86_64.dll", "d3d12SDKLayers.x86_64.dll"}


def digest(path):
    if path.is_symlink() or not path.is_file():
        raise ValueError(f"Expected a regular runtime file: {path.name}")
    with path.open("rb") as source:
        return hashlib.file_digest(source, "sha256").hexdigest()


def verify(directory, manifest=MANIFEST):
    metadata = json.loads(manifest.read_text())
    if metadata.get("architecture") != "x86_64" or set(metadata["files"]) != EXPECTED:
        raise ValueError("Unexpected Windows runtime manifest")
    if {path.name for path in directory.glob("*.dll")} != EXPECTED:
        raise ValueError("Missing or unlisted Windows runtime dependency")
    license_path = manifest.parent / "licenses/MICROSOFT-D3D12-LICENSE.txt"
    if metadata.get("license_file") != license_path.name or digest(license_path) != metadata["license_sha256"]:
        raise ValueError("Windows runtime license checksum mismatch")
    for name in sorted(EXPECTED):
        if digest(directory / name) != metadata["files"][name]["sha256"]:
            raise ValueError(f"Windows runtime checksum mismatch: {name}")
    return license_path, manifest
