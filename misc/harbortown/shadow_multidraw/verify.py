#!/usr/bin/env python3
"""Compare rendered pixels and counters, not just a successful process exit."""
import argparse
import json
from pathlib import Path

from PIL import Image, ImageChops

STAGES = [
    "00-initial", "01-transforms", "02-vertex-update", "03-index-update",
    "04-clear-replace", "05-freed", "06-free-reuse", "07-shadow-override",
    "08-native-lod", "09-visibility-scale",
]
BUDGET_STAGES = ["10-budget-fallback-index32", "11-budget-recovery"]


def pixels(directory, stage):
    with Image.open(directory / (stage + ".png")) as image:
        return image.convert("RGBA")


def difference(first, second):
    assert first.size == second.size, "Viewport dimensions differ"
    return sum(a != b for a, b in zip(first.tobytes(), second.tobytes()))


def verify(off, on, budget=False, negative=None):
    baseline = json.loads((off / "records.json").read_text())
    candidate = json.loads((on / "records.json").read_text())
    expected = STAGES + (BUDGET_STAGES if budget else [])
    assert [row["stage"] for row in baseline] == expected, "Incomplete baseline"
    assert [row["stage"] for row in candidate] == expected, "Incomplete candidate"
    results = []
    for first, second in zip(baseline, candidate):
        stage = first["stage"]
        original = pixels(off, stage)
        changed = pixels(on, stage)
        count = difference(original, changed)
        assert count == 0, f"{stage}: {count} changed RGBA channels, bounds {ImageChops.difference(original.convert('RGB'), changed.convert('RGB')).getbbox()}"
        assert first["primitives"] == second["primitives"], f"{stage}: native geometry counts changed"
        results.append({"stage": stage, "changed_channels": count,
                        "draws_off": first["draws"], "draws_on": second["draws"],
                        "primitives": first["primitives"]})
    assert candidate[0]["draws"] < baseline[0]["draws"], "No actual batching observed"
    assert baseline[8]["primitives"] < baseline[6]["primitives"], "LOD fixture did not select coarser native indices"
    assert difference(pixels(off, STAGES[1]), pixels(off, STAGES[2])) > 0, "Vertex mutation did not change the rendered fixture"
    assert difference(pixels(off, STAGES[2]), pixels(off, STAGES[3])) > 0, "Index mutation did not change the rendered fixture"
    if budget:
        assert candidate[-1]["draws"] < baseline[-1]["draws"], "Batching failed to resume for cached small meshes"
    if negative:
        assert difference(pixels(off, STAGES[0]), pixels(negative, STAGES[0])) == 0
        assert difference(pixels(off, STAGES[1]), pixels(negative, STAGES[1])) == 0
        for stage in STAGES[2:4]:
            assert difference(pixels(off, stage), pixels(negative, stage)) > 0, f"{stage}: stale-cache negative control escaped detection"
    return results


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("off", type=Path)
    parser.add_argument("on", type=Path)
    parser.add_argument("--budget", action="store_true")
    parser.add_argument("--negative", type=Path)
    args = parser.parse_args()
    print(json.dumps(verify(args.off, args.on, args.budget, args.negative), indent=2))
