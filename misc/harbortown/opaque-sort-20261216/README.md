# Stable equal-key GLES3 sorting — 2026-12-16

Local uninstalled engine candidate. Full SDK/Vulkan Linux editor build exits0; nine guarded engine sources match the original build except the recorded h/cpp delta. Binary SHA256 is in binary.json. Installed engine/pin unchanged.

## Correction

Assign a renderer-local increasing geometry creation ID. When both packed surface sort keys are identical, compare this lifetime-stable ID. Unequal keys retain their previous ordering. This affects key-sorted opaque/secondary passes, including collider heightfield and material UV2; alpha depth sorting is unchanged. Adds a uint64 field per GLES3 geometry instance and a renderer counter. No asset placement, material, light, batching key or geometry changes.

## Verified so far

- Minimal24 coplanar shared-mesh textured quads: old engine has20,586 changed pixels for reverse show order twice, zero for natural order twice. Candidate has zero for all four. Independently compared raw images; reference images manually inspected and show the gradient surfaces.
- Actual seeded city exterior start pose: old engine has159 persistent changed pixels after world hide/show; candidate has zero across all nine held/material-restored/world-restored/settled captures. Candidate visibility gate passes with unchanged thresholds.
- Installed engine SHA remains bf9563e2ba546cf18d3a38067ff3a1219ae1eeecd4a538afbc3c03ddd9a83b65.

Full24-view original/grouped, day/night, exterior/deck, start/mid/end trajectory preflight exits0 (61025). Independent NumPy/Pillow audit exits0 (10565): all24 two-colour silhouettes recounted, minimum visibility ratio1.0, all24 raw RGB restorations exact, zero timing blocks/CSV data rows. All24 restored views inspected in the contact sheet, plus full-size final day/night exterior/deck views. This is not a timing run. No FPS, Windows, macOS, Vulkan behavior or universal visual acceptance is claimed. Performance and wider rendering checks remain before adoption.


Initial trajectory attempt98008 exited1 at the pre-capture window admission assertion; no images or timings accepted. That combined assertion did not record whether focus or size failed, so exact cause is unproven. Retained rejected log/source. The revised fixture waits0.25 real seconds for the compositor after window positioning, records admission values, and retains the same12-frame focus/1280×800 requirements. Final admission proves all values. No threshold was lowered.

Raw trajectory images remain in `~/.cache/harbortown-ferry-sort-trajectory-windowed-20261216/`; hashes are retained. The immutable engine and changed source hashes were rechecked. Broader rendering/secondary-pass tests and paired sort-cost/performance tests remain. No release, push or engine installation.

## Broader renderer checks and deferred cost comparison

Existing16-case local-light matrix runs on immutable eb077 candidate (41819 exit0). All84 lossless restoration controls and five nearest-light oracle pairs are exact. Every baseline image has positive lit pixels; all16 baseline views manually inspected in contact sheet. Includes omni/spot/area families, capacity boundaries, shared-world multiple views and shadow-enabled configurations. These are isolated image/light tests, not secondary UV2/heightfield acceptance, full shadow quality or performance evidence. Sources/binary unchanged.

Existing held-city timing harness reused for processABBA, baseline466b versus candidateeb077. Added shared3-second host admission before EACH engine, deferral exit2 with no process/save creation; seven tests pass including the new no-launch/no-save integration and deferred auditor. The fixture retains12 focused frames/960x600 and adds only an untimed.25s compositor acknowledgement wait.

Controller36490 exits2 after two clean runs, BEFORE launching index2. First admission3.01s, second17.54s; third fails45s/180observations, maximum interval pressure CPU15.33%, memory7.21%, I/O53.48%. These are global observations, not attribution to a specific process. No unchanged timing retry. Full comparison auditor exits2 explicitly deferred. Partial independent control audit confirms1536 focused rows,12 exact within-run image restorations, six exact cross-engine final images, matching cameras and unchanged guarded sources/binaries. This does NOT qualify timing or prove regression/speedup; the ABBA series is incomplete. No frame-time result is claimed.

Raw output: `~/.cache/harbortown-opaque-sort-city-abba-20261216/`; completed CSV/host data compressed under partial-performance. Light matrix raw output: `~/.cache/harbortown-opaque-sort-light-matrix-20261216/`. All owned processes are terminal/collected. Secondary-pass checks, sustained quiet-host cost comparison and platform validation remain before adoption. Installed engine/pin/publication unchanged.

## UV2 secondary material readback

[Scoped actual UV2 probe](uv2/README.md) passes on predecessor/candidate: positive albedo/normal/ORM/half-float emission,48 raw restoration pairs total,36 exact cross-engine channels at64² and65×63. Both materials explicitly rendered first. Cold black-output negative controls correctly reject; the limitation reproduces identically on predecessor. This covers warm single-mesh UV2, not cold readiness, multi-instance ties or particle-heightfield acceptance. No source/adoption change.

## Particle heightfield secondary pass

[Controlled GPU collision probe](heightfield/README.md) verifies landing/free-fall and restored/reversed floor visibility on both engines, with four exact cross-engine images. Actual640×443. The generated rigid ParticleProcessMaterial fixture produces non-finite bounds on BOTH engines and remains a separate unresolved control; custom-shader success is scoped to the heightfield pass, not general particle material acceptance. No production shader changed.
