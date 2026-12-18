#!/usr/bin/env python3
"""Check stable alpha ties, live shared-instance colours and primary ordering."""
import argparse
import json
from pathlib import Path

from PIL import Image


def pixels(directory, label):
    with Image.open(directory / (label + ".png")) as image:
        return image.convert("RGBA")


def changed(a, b):
    assert a.size == b.size, "Viewport dimensions differ"
    return sum(x != y for x, y in zip(a.tobytes(), b.tobytes()))


def verify(off, on):
    reports = {}
    for switch, directory in [(0, off), (1, on)]:
        records = json.loads((directory / "records.json").read_text())
        expected = []
        checks = []
        for mode in range(3):
            phases = ["base", "hidden", "half", "restored", "depth"]
            if mode == 0:
                phases.append("priority")
            phases += ["recreated", "recreated-hidden"]
            expected += [f"{mode}-{phase}" for phase in phases]
            base = pixels(directory, f"{mode}-base")
            assert base.getpixel((base.width // 2, base.height // 2)) != base.getpixel((4, 4)), "Empty/undrawn fixture"
            for phase in ["hidden", "half", "restored"]:
                count = changed(base, pixels(directory, f"{mode}-{phase}"))
                checks.append([mode, phase, count])
                if switch:
                    assert count == 0, f"Stable mode {mode} changed after {phase}: {count} channels"
            count = changed(pixels(directory, f"{mode}-recreated"), pixels(directory, f"{mode}-recreated-hidden"))
            checks.append([mode, "recreated-hidden", count])
            if switch:
                assert count == 0, "Recreated geometry lost stable ordering"
        assert [row["stage"] for row in records] == expected, "Incomplete/out-of-order rendered fixture"
        for mode in [0, 1]:
            assert changed(pixels(directory, f"{mode}-base"), pixels(directory, f"{mode}-depth")) > 0, "Unique-depth control did not change colour"
        assert changed(pixels(directory, "0-base"), pixels(directory, "0-priority")) > 0, "Priority control did not change colour"
        reports[str(switch)] = {"stages": len(records), "checks": checks, "records": records}
    for label in ["0-depth", "1-depth", "0-priority"]:
        assert changed(pixels(off, label), pixels(on, label)) == 0, f"Primary order changed: {label}"
    assert [row["primitives"] for row in reports["0"]["records"]] == [row["primitives"] for row in reports["1"]["records"]]
    # The current controlled workload also demonstrates the stock instability.
    assert any(row[2] for row in reports["0"]["checks"]), "Negative control did not reproduce a tied-order change"
    return reports


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("off", type=Path)
    parser.add_argument("on", type=Path)
    args = parser.parse_args()
    print(json.dumps(verify(args.off, args.on), indent=2))
