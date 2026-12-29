#!/usr/bin/env python3
"""Verify Intel XeSS SDK 3.0.2 and optionally stage the SR runtime beside the executable."""

import argparse
import hashlib
import shutil
from pathlib import Path

# https://github.com/intel/xess/tree/8fe81bdbbaf00b3c1b733fd0d830c333dc84e6f0
FILES = {
    "inc/xess/xess.h": "98dc435f5aed252d83a161fc1f86223f20c67eb863214fe3b5cb215a3f6e3319",
    "inc/xess/xess_vk.h": "859086df3c531ceccab628b287f69bd9a4528045bcbdd8c639589082dcbf8977",
    "bin/libxess.dll": "251659dd84a3e84de67c886a4186e01f3eca49b00641906fe38bb6b807e5d5b7",
    "LICENSE.txt": "784be42c39a4a4d03cf85d88e15e59d75828fca773ce45b8dbfffbd7eaf208df",
    "third-party-programs.txt": "e8d8899dbfc4de0e8ca25560be9358e03c1405d7c956d20a1838c3c709b9b51c",
}


def verify(sdk: Path) -> None:
    for name, digest in FILES.items():
        path = sdk / name
        if not path.is_file() or path.is_symlink() or hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            raise ValueError(f"Missing or modified XeSS SDK 3.0.2 file: {path}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sdk", type=Path)
    parser.add_argument("--stage", type=Path)
    args = parser.parse_args()
    verify(args.sdk)
    if args.stage:
        args.stage.mkdir(parents=True, exist_ok=True)
        for source, target in (
            ("LICENSE.txt", "Intel-XeSS-LICENSE.txt"),
            ("third-party-programs.txt", "Intel-XeSS-third-party-programs.txt"),
            ("bin/libxess.dll", "libxess.dll"),
        ):
            destination = args.stage / target
            if destination.is_symlink():
                raise ValueError(f"Refusing a symbolic link: {destination}")
            shutil.copyfile(args.sdk / source, destination)
