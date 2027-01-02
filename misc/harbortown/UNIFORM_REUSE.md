# Reusing per-draw uniforms in the Compatibility renderer

The Compatibility renderer sends about ten uniforms for each draw. Each call resolved the shader version through its RID owner and a specialization hash map, and most values matched the previous draw.

Two changes reduce that work without changing draw order, state or output:

- `ShaderGLES3` remembers which specialization the last successful bind selected. Uniform lookups for that exact version, variant and specialization read its location table directly. Binding, initializing or clearing any version of the same shader discards the record, because those operations can move or free specializations.
- `_render_list_template` keeps the last compressed AABB position and size, UV scale, model flags, instance offset and layer mask. While the same program stays bound it sends only values that differ. Every program bind sends all of them again.

The world transform is still sent for every draw.

## Checks

[uniform_reuse_probe.gd](uniform_reuse_probe.gd) draws one scene that varies each reused uniform under a shared program, with compressed and uncompressed meshes, instance uniforms, layer masks, a MultiMesh, transparency and shadow passes. On Mesa llvmpipe 25.2.8 a build of `b1d0a1c9e` and the same revision with this change produced identical images in two runs each, without and with shadows. A deliberately broken build that kept stale values after a program change produced different images.

Harbortown Rollabout at `71ac70ea` was compared in one process with the change switched on and off by a bench-only build. Eight views at 960 × 760, two of them at night, had zero differing pixels and equal draw and primitive counts.

## CPU measurement

Same views and bench build, two-core cloud machine, paused simulation, blocks ordered ABBA BAAB and then reversed in a new process, 240 frames per variant per run. GL draw entry points were replaced with empty functions, so driver draw cost and GPU time are excluded. Median frame ms, before → after:

| View | Draws | First order | Reversed order |
| --- | ---: | --- | --- |
| Spawn street | 19,159 | 43.9 → 41.7 (−5.0%) | 34.8 → 32.9 (−5.4%) |
| Spawn street, reverse | 18,209 | 26.5 → 21.7 (−18.1%) | 28.3 → 27.8 (−2.0%) |
| West avenue | 13,750 | 17.6 → 16.5 (−5.9%) | 17.7 → 15.7 (−11.6%) |
| Tram station | 22,323 | 43.2 → 36.7 (−14.9%) | 48.8 → 46.5 (−4.8%) |
| Bakery cross | 9,771 | 15.4 → 15.1 (−2.4%) | 16.1 → 16.0 (−1.1%) |
| Practice yard | 18,662 | 35.1 → 33.6 (−4.3%) | 30.3 → 27.4 (−9.8%) |
| Night spawn street | 18,929 | 40.8 → 37.8 (−7.5%) | 42.0 → 43.3 (+3.1%) |
| Night west avenue | 13,415 | 27.0 → 21.8 (−19.2%) | 20.9 → 19.3 (−7.7%) |

Fifteen of sixteen medians fell, with a median change of −5.7%. The host was noisy and blocks overlapped in most runs, so treat individual percentages as rough.

No GPU, Windows, macOS, mobile, web, multiview or lightmap run has been made. This is not an FPS result.

## Radeon comparison

The game's [pickup route](https://github.com/yeager/harbortownrollabout/blob/main/docs/test-reviews/fitted-road-20270102.md#pickup-route) compared `84f437b4` with the pinned engine on an integrated Radeon under Weston. Images matched. Three road sections were faster and three slower, so the software result above has not been shown to help on a GPU.
