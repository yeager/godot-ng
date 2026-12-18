"""Compare complete GLES3 v3 cache inventories from two isolated test profiles."""

import argparse
from pathlib import Path
import re
import struct


def inventory(root):
    entries = {}
    files = 0
    for path in root.rglob("*.cache"):
        data = path.read_bytes()
        if path.parent.parent.name.endswith("GLES3"):
            if data[:4] != b"GLSC":
                raise ValueError(f"{path}: invalid header")
        else:
            continue
        files += 1
        version, variants = struct.unpack_from("<II", data, 4)
        if version != 3:
            raise ValueError(f"{path}: expected v3")
        offset = 12
        for variant in range(variants):
            count, = struct.unpack_from("<I", data, offset)
            offset += 4
            for _ in range(count):
                key, size = struct.unpack_from("<QI", data, offset)
                offset += 12
                fmt = None
                if size:
                    fmt, = struct.unpack_from("<I", data, offset)
                    offset += 4
                entry = (path.relative_to(root), variant, key)
                if entry in entries:
                    raise ValueError(f"{path}: duplicate specialization")
                entries[entry] = (fmt, size)
                offset += size
        if offset != len(data):
            raise ValueError(f"{path}: unexpected length")
    if not entries or any(root.rglob("*.cache.*.tmp")):
        raise ValueError(f"{root}: empty or unfinished cache")
    print(f"{root.name}: {files} files, {len(entries)} specializations")
    return entries


def check_overflow(root, baseline):
    """Require a full queue, immediate quit and a usable subset on disk."""
    log = (root / "test.log").read_text(encoding="utf-8")
    rows = re.findall(
        r"GLES3 cache writer \| peak bytes (\d+) \| skipped (\d+) "
        r"\| queued at exit (\d+) \| discarded (\d+) \| drain ms (\d+)", log
    )
    if len(rows) != 1 or "GLES3 cache tiles 256/256" not in log or "ERROR:" in log:
        raise ValueError(f"{root}: expected one clean stress run")
    peak, skipped, backlog, discarded, elapsed = map(int, rows[0])
    if not (0 < peak <= 96 * 1024 * 1024 and skipped and 0 < discarded <= backlog):
        raise ValueError(f"{root}: missing queue pressure or incorrect limit")
    partial = inventory(root)
    if not partial.keys() < baseline.keys() or any(
        baseline[key] != value for key, value in partial.items()
    ):
        raise ValueError(f"{root}: incomplete cache is not a valid subset")
    print(f"Skipped {skipped} snapshots, discarded {discarded}/{backlog} after {elapsed} ms")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("candidates", type=Path, nargs="+")
    parser.add_argument("--overflow", type=Path, help="stress profile with test.log before recovery")
    args = parser.parse_args()
    expected = inventory(args.baseline)
    if args.overflow:
        check_overflow(args.overflow, expected)
    for root in args.candidates:
        actual = inventory(root)
        if actual != expected:
            for key in sorted(actual.keys() | expected.keys()):
                if actual.get(key) != expected.get(key):
                    print(key, expected.get(key), actual.get(key))
            raise SystemExit("GLES3 cache inventory changed")


if __name__ == "__main__":
    main()
