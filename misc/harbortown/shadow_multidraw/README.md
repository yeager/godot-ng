# Experimental shadow multi-draw

This is a reviewable **candidate patch**, not an enabled optimization. The installed editor and export templates are unchanged. Apply only to an isolated godot-ng checkout. `git apply --check misc/harbortown/shadow_multidraw/candidate.patch` passes against the current fork worktree. No upstream PR is intended.

The GLES3 renderer candidate pools raw vertex/normal streams and all native LOD index buffers and submits compatible ordered shadow draws with a per-draw transform/compression palette. Desktop capability checks gate the extension path; GLES keeps ordinary rendering. `HARBORTOWN_SHADOW_MDI=1` opts in, default off. `HARBORTOWN_SHADOW_MDI_PROBE=1` logs capability and a once-only pool-budget fallback. The pool's 64 MiB limit includes peak old/new buffer allocation during resize. Monotonic surface generations invalidate cached geometry on vertex/index updates and resource reuse. Old entries are retained until destruction; there is no eviction policy yet.

## Run the fixture

Use an editor import once to generate the global script cache (a template alone cannot generate it). Keep fresh `XDG_DATA_HOME` for each process, under the local cache. A graphical GL session is required; the fixture disables VSync solely to avoid compositor throttling during readback. This is a correctness test, not a frame-time benchmark.

From the engine checkout, with `engine_binary` set to the absolute candidate runtime and `result_root` to an absolute local cache directory:

```sh
probe=misc/harbortown/shadow_multidraw
mkdir -p "$result_root"
editor_data=$(mktemp -d -p "$HOME/.cache" shadow-editor-XXXXXX)
XDG_DATA_HOME="$editor_data" godot-4.8 --headless --editor --path "$probe" --import
for mode in 0 1; do
    scenario_data=$(mktemp -d -p "$HOME/.cache" shadow-probe-XXXXXX)
    XDG_DATA_HOME="$scenario_data" HARBORTOWN_SHADOW_MDI="$mode" HARBORTOWN_SHADOW_MDI_PROBE=1 \
        "$engine_binary" --path "$probe" --script res://check.gd -- \
        --budget --output="$result_root/$mode" > "$result_root/$mode.log" 2>&1
done
python3 "$probe/verify.py" "$result_root/0" "$result_root/1" --budget
```

The verifier needs Pillow. Check both process exits and logs for errors; require `Shadow MDI submitted first batch` and `Shadow MDI pool budget fallback` in the enabled log. The budget fixture uses forty separate 80,016-vertex, 32-bit-index meshes with deliberately sparse referenced indices: it tests pool storage/overflow, not a typical city asset or a throughput workload. It then returns to the small cached meshes and requires batching to resume.

## Local evidence, 2026-12-13

All twelve off/on stages matched every RGBA pixel and primitive count: initial, rotation, vertex update, index update, clear/replace, free, recreate, shadow-mesh override, native LOD selection, visibility/mirrored/nonuniform scale, budget fallback and cached-small-mesh recovery. Typical total draw calls were 33/20 off/on; native LOD reduced primitives from 396 to 204 in both modes. Budget exhaustion logged 33,615,872 allocated bytes plus a requested 33,554,432-byte replacement against the 67,108,864-byte peak limit. It fell back at 81/81 calls; small-mesh recovery was 33/21. No rendering error was logged.

A temporary negative build disabled both vertex/index generation updates. Initial and rotation images remained exact, then the update stages differed by 18,159 and 31,248 RGB channels. This establishes that the fixture catches stale cached geometry; it does not isolate each invalidation hook independently. Negative code was removed and the positive runtime rebuilt before the budget pair. No negative switch remains in the patch. An initial unfocused fixture timed out; the completed runs use an explicitly focused window and VSync disabled. A temporary negative-build compilation initially missed an OS include, was corrected, and is not counted as a pass.

The first earlier full-city pair reduced shadow commands by 819–3,044/frame, but median total time was 35.893/36.5945 ms off/on. There is **no verified FPS gain**. Earlier city-state recordings omitted independently advanced avenue SUVs; the subsequent game collision regression records both registries. Do not equate exact isolated images with full city/Windows correctness.

Before adoption: obtain a reproducible net frame-time benefit including p95/p99, measure native submission cost separately, review shader/lighting/culling combinations and long-session cache pressure, and validate on Windows RTX 4060. Keep the candidate off by default until then.


## Submission-state follow-up

The candidate now preserves the renderer's cached shader/material/VAO state when multi-draw is rejected during eligibility checking without making GL calls. The helper explicitly reports whether it may have changed GL state; uploads or shader submission still invalidate those caches. This is a local correctness/per-work cleanup, not a verified whole-frame speedup. The updated 752-line candidate passes apply-check, and its clean runtime passes all twelve lifecycle/budget image/counter stages again.

`submission_profile.patch` applies **after** `candidate.patch` and adds temporary CPU timing only. `HARBORTOWN_SHADOW_SUBMISSION_PROFILE=1` enables output; `HARBORTOWN_SHADOW_KEEP_STATE=0` reproduces the previous unconditional invalidation. The clean candidate contains neither switch nor the timing code. Source review establishes native rasterizer frame = `Engine.get_frames_drawn() + 2` during `frame_post_draw` (the rasterizer starts at 1 and increments in `begin_frame`; the engine increments after `draw` returns). The final native row is not flushed at shutdown, giving 479 matched native rows for each 480-frame drive.

Three profiled 480-frame drives (previous invalidation / preserved state / multi-draw off) matched player/camera, both traffic registries and wheels, native primitive counts, final RGBA, continuous focus, saved preferences and 52.6325 m player / 23.6664 m fire-engine coverage. The updated route differs from the earlier pre-contact-fix renderer trial, so absolute times/draw counts must not be cross-compared between those trials.

| Median | Previous state handling | Preserved state | Multi-draw off |
| --- | ---: | ---: | ---: |
| Native shadow list CPU, µs | 719 | 666 | 727 |
| Cache resets/frame | 259 | 70 | 0 |
| Total frame, ms | 30.7755 | 29.1835 | 28.4345 |
| Frame p95 / p99, ms | 41.378 / 78.554 | 35.964 / 65.673 | 35.057 / 63.402 |
| Frame setup CPU, ms | 10.5495 | 9.905 | 9.4815 |
| Draw calls/frame | 3,252 | 3,252 | 4,043.5 |

Preserved-state metadata preparation / bind / upload / submission medians were 169 / 7 / 124 / 8 µs; these nested medians must not be summed as an exact accounting identity. The shadow-loop difference is small, and game update/setup times also drift between the sequential runs. This does **not** establish a 1.59 ms causal benefit or justify enabling multi-draw: the off control is fastest overall. Further unchanged shadow micro-benchmarks are not justified. Focus on the larger scene-update/instance cost. Existing contained-BVH reuse, rigid-bound reuse and hidden grouped-source notification experiments already failed the whole-frame gate; inspect their evidence before repeating them.
