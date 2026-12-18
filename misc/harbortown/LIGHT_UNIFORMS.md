# Exact local-light uniform reuse — 15 December 2026

Experimental native binary SHA256 `929dddf80b31e0ed8f29893c17e51aa9aa65e53638788c5816ead73f0f8d280f`, build exit 0 in 58.81 seconds. Contains the previous independent experiments plus the new default-off light payload cache. Installed editor, engine lock/templates, game settings and packages remain unchanged. No publication.

## Implementation

`GODOT_NG_CACHE_LIGHT_UNIFORMS=1` enables reuse of exact uint counts and ordered uint-index arrays for omni, spot and area lights. Cache lifetime is one render-list call. Shader data, variant and specialization must match the preceding program as well as the cache key. Changed counts or index contents upload again. Program changes invalidate array validity. Zero counts preserve actual array contents as in the original path; later nonempty arrays are compared with the last actual upload. Nothing changes selection, index ordering, global light data, shadows, transforms, geometry, LOD or draw order. The ordinary no-cache/no-diagnostic branch retains the original upload code.

The diagnostic runtime switch shares `GODOT_NG_COMPRESSION_RUNTIME_CONTROL`; a label enables extra location queries and aggregate `LIGHT_UNIFORMS` records. A wrapper/index-array call counts as one upload when its location is active, regardless of element count. Optimized-out locations are counted separately from active GL calls. These diagnostics are not timing evidence. Both earlier uniform caches and the BVH proxy are disabled in this study. Whitespace-only cleanup after the build does not change compiled logic.

## Standalone fidelity and positive control

Six state groups, each off/on/on/off, exit 0 without errors. Twenty-four 640×480 images yield eighteen exact comparisons and identical visible/shadow counts. States change local-light visibility, zero-count configurations, light positions and masks, shader programs, local shadows/additive passes, meshes and mirrored scaling. Every state visibly differs from state 0 by more than 100 pixels. Omni, spot and area lights are present; Compatibility area shadows are deliberately not requested.

Native counters show active reuse: pose 0 has 150 target uploads per opaque list, 55 sent / 95 skipped when enabled; pose 5 has 150 targets, 40 sent / 110 skipped. The additive-shadow state sends all 142 targets in both modes because conservative program transitions invalidate reuse. The all-local-lights-off state has zero active targets. All three native records per label retain exact total-target equality across modes. Source, metadata, logs, images and reusable auditor are in `probe/` and adjacent files.

## Actual city fidelity and counters

A separate whole-game run exits 0 without errors with the latest fire-body assets. Five held views cover blocked-core, yard daylight, yard night, street and near-yard. All 20 images are 960×600, fifteen comparisons pixel-identical and camera/visible/shadow counts fixed within each view. No frame timings are collected. Original geometry, native LOD and occluders are identical between modes. The night-yard enabled image was inspected.

| Opaque list/view | Active targets off | Sent on | Skipped on |
| --- | ---: | ---: | ---: |
| Blocked core | 22024 | 1070 | 20954 |
| Near yard | 21180 | 1325 | 19855 |
| Street day | 17796 | 1128 | 16668 |
| Yard day | 22810 | 1393 | 21417 |
| Yard night | 31976 | 4616 | 27360 |

These are per-list GL uploads, not frame-rate percentages. Three consistent diagnostic list records per label are retained in `city-visual/`.

## First focused differential timing

A new near-yard off/on/on/off/on/off/off/on run exits 0 with 1,024 focused samples. No diagnostic labels, uniform-location queries/logging, inventory or dirty/cull traces are enabled. Runtime environment polling is equal in both modes. All eight final images are identical; every sample has 24,915 total draws, 15,229 root-visible draws, 9,685 shadow draws and 2,328,482 primitives.

Frame medians: 42.5485 / 41.867 / 37.1735 / 38.798 / 37.2345 / 37.195 / 37.385 / 36.6045 ms. On-minus-off paired medians: −0.6815 / −1.6245 / +0.0395 / −0.7805 ms. Three pairs favor caching and one is essentially unchanged/slightly slower. Baseline/render CPU/GPU timings drift; host IO pressure is substantial (some avg60 about 46.6% before / 55.7% after). These observations do not establish the interference cause or a stable portable FPS improvement. Do not repeat this unchanged timing protocol to seek better figures. Overall frame time remains poor.

Next acceptance: changed moving/gameplay light sets, startup-only behavior, interaction with the other caches and native Windows/NVIDIA. The prototype stays off. This work establishes exact local reuse and the listed image gates, not full rendering/game/performance completion. Raw timing samples, metadata, runner flags, pressure snapshots, logs, images and auditor output are in `timing-near/`.
