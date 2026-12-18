#!/usr/bin/env python3
"""Summarize complete dirty-scene probe windows; includes startup unless explicitly skipped.

These are CPU wall times inside instrumented calls, not GPU times or frame times.
The trailing partial window is not emitted by the engine and is not included.
"""

import argparse
import re
from pathlib import Path

PATTERN = re.compile(
    r"Harbortown scene update \| instances (\d+) \| bounds (\d+)"
    r" \| dependencies (\d+) \| instance_us (\d+) \| resource_us (\d+) \| window_us (\d+)"
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log", type=Path)
    parser.add_argument("--skip-windows", type=int, default=0)
    args = parser.parse_args()
    if args.skip_windows < 0:
        parser.error("--skip-windows must be nonnegative")
    try:
        lines = args.log.read_text().splitlines()
        rows = []
        for number, line in enumerate(lines, 1):
            if "Harbortown scene update |" not in line:
                continue
            match = PATTERN.search(line)
            if not match:
                raise ValueError(f"line {number}: incomplete diagnostic record")
            row = tuple(map(int, match.groups()))
            if row[5] < 1_000_000 or row[1] > row[0] or row[2] > row[0]:
                raise ValueError(f"line {number}: inconsistent diagnostic counts or duration")
            rows.append(row)
        rows = rows[args.skip_windows:]
        if not rows:
            raise ValueError("no complete diagnostic windows remain")
    except (OSError, ValueError) as error:
        parser.exit(1, f"{error}\n")
    totals = [sum(row[column] for row in rows) for column in range(6)]
    seconds = totals[5] / 1_000_000
    print(f"Complete windows: {len(rows)} | elapsed: {seconds:.3f} s | skipped: {args.skip_windows}")
    for name, count in zip(("Instances", "Bounds", "Dependencies"), totals[:3]):
        print(f"{name}: {count} | {count / seconds:.1f}/s")
    print(f"Instance work: {totals[3] / 1000:.3f} ms | {100 * totals[3] / totals[5]:.3f}% of elapsed")
    print(f"Resource work: {totals[4] / 1000:.3f} ms | {100 * totals[4] / totals[5]:.3f}% of elapsed")
    print("CPU wall-time diagnostic only; trailing partial window excluded.")


if __name__ == "__main__":
    main()
