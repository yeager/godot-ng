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

## Light counts

A profile of the game on `e775453c` showed `glUniform1ui` as the most expensive GL call left on the render thread, at 5.7% of its samples. Every base pass draw sent its omni, spot and area light counts, which are zero for most objects. They are now sent only when they differ from the previous draw with the same program.

[light_count_probe.gd](light_count_probe.gd) draws 144 boxes with one shader under seven omni and five spot lights with short ranges, moves and hides the lights, and adds shadows. Its nine images matched `e775453c`. A build that never resends the omni count changed seven of them. The index, uniform and material probes also matched.

Render-thread CPU, method as above, game `f4c2a93` in its default evening light with distant stand-ins active, two runs per engine in ABBA order, 90 frames per view and run:

| View | Draws | Median frame |
| --- | ---: | --- |
| Spawn street | 11,300 | 28.0 → 25.2 ms (−10.1%) |
| West avenue | 9,619 | 22.2 → 20.8 ms (−6.2%) |
| Tram station | 11,900 | 27.8 → 25.5 ms (−8.0%) |
| Practice yard | 8,946 | 24.8 → 23.4 ms (−5.7%) |

Single runs varied by up to 10% that afternoon, so the comparison was repeated with four runs per engine. The means changed by −7.2%, −6.1%, −9.3% and −8.6% in the same order.

Mesa llvmpipe with empty draw calls on two cores. No GPU run has been made, and the earlier uniform reuse showed no clear gain on the Radeon.

### Rejected: unchanged light index lists

The lists of omni, spot and area light indices were the next call in that profile, `glUniform1uiv` at 4.8%. A trial kept the lists last sent and skipped equal ones. The probe images matched, and a build that compared only the list length changed six of nine. Over four runs per engine the means changed by +1.7%, −3.4%, +1.3% and −1.3%, which is noise. Neighbouring draws seldom share a list, and the comparison costs about as much as the call. The trial was dropped.

### Rejected: unchanged world transforms

`glUniformMatrix4fv` for the world transform was 2.2% of render-thread samples. A counting build found that 9.5% of two million draws in four game views had the same transform as the previous draw with the same program. Skipping those would save about 0.2%, so no change was made.
