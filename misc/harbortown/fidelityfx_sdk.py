#!/usr/bin/env python3
"""Verify AMD SDK 2.4.0, then optionally stage its Vulkan runtime next to a Windows executable."""

import argparse
import hashlib
from pathlib import Path

# GPUOpen-LibrariesAndSDKs/FidelityFX-SDK v2.4.0, 7539ae8b6568ad29ed78a753404351daf3b5cca7
SDK_FILES = (
    ("4d9dcf243ef5efbf03340a02f16b51a22053243a22e8a9a0b3ce91c26982b4bf", "api/include/ffx_api.h"),
    ("53f07c113a9ba493f297656e4481b6539aed0afc9f3cc8da682aa477d270c46c", "api/include/ffx_api_types.h"),
    ("18d1901dbbc881e8131b91c65ad44bb3b4a1de6c31435d5b75236f16727ba80e", "api/include/ffx_api_loader.h"),
    ("09ac1855bc4c2f711243d6982909385072ca3f8d30db44d1a82ee5bd637832ad", "api/include/vk/ffx_api_vk.h"),
    ("13091e7fe5fd9c82b1fb7c044b9f08f664d9653f599d2ea500738709236fca4d", "upscalers/include/ffx_upscale.h"),
    ("32357259b965d6a8001e9e508ba60eda6034027c5923a7d226ffbaff813c2bfb", "docs/license.md"),
    ("38a56a01fb3565c0757d9f5c1e4e69de4b65e5f2e5769b323b200dc1f142bab9", "signedbin/amd_fidelityfx_loader_vk.dll"),
    ("4a7e895af6e0b615d40a84d59eb8c2b1054ad91cdd0c739567940270d51bdab7", "signedbin/amd_fidelityfx_upscaler_vk.dll"),
)


def verify(sdk: Path) -> None:
    for digest, name in SDK_FILES:
        path = sdk / name
        if not path.is_file() or path.is_symlink():
            raise ValueError(f"Missing regular FidelityFX SDK file: {path}")
        data = path.read_bytes()
        if path.suffix != ".dll":
            data = data.replace(b"\r\n", b"\n")
        if hashlib.sha256(data).hexdigest() != digest:
            raise ValueError(f"Expected AMD FidelityFX SDK 2.4.0: checksum mismatch for {path}")


def stage(sdk: Path, destination: Path) -> None:
    verify(sdk)
    destination.mkdir(parents=True, exist_ok=True)
    for _, name in SDK_FILES:
        source = sdk / name
        if source.suffix not in (".md", ".dll"):
            continue
        target = destination / ("AMD-FidelityFX-LICENSE.md" if source.suffix == ".md" else source.name)
        data = source.read_bytes()
        if target.is_file() and not target.is_symlink() and target.read_bytes() == data:
            continue
        with target.open("xb") as file:
            file.write(data)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sdk", type=Path, help="Path to Kits/FidelityFX")
    parser.add_argument("--stage", type=Path, help="Windows executable directory")
    args = parser.parse_args()
    if args.stage:
        stage(args.sdk, args.stage)
    else:
        verify(args.sdk)
