# Compression uniform reuse prototype, 15 December 2026

Opt-in native GLES3 experiment: `GODOT_NG_CACHE_COMPRESSION_UNIFORMS=1`. Default off, installed engine unchanged. Experimental binary SHA256 `5d597ab6c90f94b678d1885a04ea6aadb95ef45e8dae9d20a5605c1448a36c8e`.

Each render-list invocation has its own cache. Three compression uniforms are reused only when shader data, variant, specialization constants and compression state match the preceding submitted setup. Compressed geometry additionally requires the exact same surface pointer. Uncompressed geometry uses the same fixed position/size/UV reset values, even across surfaces. Shader/program transitions and compressed/uncompressed transitions force uploads. No transforms, instance uniforms, layer masks, lights, draw order, geometry or LOD are changed. Current renderer has no other writes to these three uniforms in this path.

Build completed successfully in 79.28 s. Separate-process opt-out/opt-in graphical probe each exited 0 without ERROR. It creates 24 boxes across two shaders and four source surfaces, both compressed and uncompressed, varied bounds/UVs and repeated geometry. Both 1920x1080 images are pixel-identical and the rendered boxes were inspected. These are limited correctness observations, not proof for every render pass or shader.

Full original near-yard city opt-out/opt-in inventory-only runs both exited 0 without ERROR. Their 960x600 captures differ at 2030 pixels. This pair does not collect timing samples. No timing acceptance or FPS gain claimed. Default activation requires wider image, actual upload-count and focused frame-time checks, including Windows/NVIDIA.

The city difference is confined to rectangle (0,137)–(82,251), the left-edge gate/fence area; central vehicles and facade are pixel-identical. Amplified difference inspected. Cause is unproven: do not attribute it to animation or accept it without an opt-out repeat/control. This city pair therefore does not pass the fidelity gate. Next check is an opt-out repeat to separate fixture variation from the cache, then actual uniform submission counts and focused timing if images pass.

Control follow-up: the original extra opt-out process ended with status 143 and produced no capture; its result is invalid, not a passed control. No process remained when checked. A separate `--deterministic-gates` fixture option now closes police gate panels at their recorded centers after game startup and records their positions in metadata; existing fixture behavior is unchanged without this option. A fresh fixed-gate off/on pair is being collected. Generated `version_set_uniform` wrappers already skip GL calls for absent uniforms, so three avoided wrapper calls must not be reported as three proven GL uploads.

## Fixed-gate pair

Both fresh fixed-gate runs exited 0 without ERROR/SCRIPT ERROR. Metadata confirms identical closed panel positions (0,0,8) and (9.375,0,8), and no timing samples. Paired 960x600 images have **1587 changed pixels**. Fidelity remains unresolved; inspect before timing acceptance.

The remaining fixed-gate difference is 1,587 pixels in (0,137)–(82,250), again the left-edge fence bars and their ground shadow. Both enlarged crops inspected. Closing gate panels is insufficient to remove it; the animation hypothesis is not established. Original opt-out versus fixed-gate opt-out also differs locally (1,751 pixels), but those states differ by construction and do not prove a cache-independent residual. Keep the experiment off; next use matched repeated captures within one process or an unchanged off/off control and inspect actual mesh/shadow state.

## Unchanged opt-out control

A fresh fixed-gate opt-out process with three additional captures exited 0 without ERROR/SCRIPT ERROR. All four held 960x600 frames are pixel-identical (3-frame intervals). Comparing this new opt-out image with the previous fixed-gate opt-out image gives **1,609 changed pixels**, bbox (0,137)–(82,250), maximum channel difference 83. Both runs disable the cache and close the same gates. This establishes cross-process baseline variation in the same fence region; it does not establish the underlying cause or prove the cache safe.

The earlier hypothesis of ongoing per-frame motion is unsupported by this short repeated capture series. Separate-process off/on images cannot isolate the cache here. Next implement a diagnostic-only same-process cache switch and capture off/on/on/off with explicit warm frames. Retain the normal startup-only option for timing so environment polling does not contaminate performance. Continue to require exact paired images, upload counts and focused timing before enabling anything. No FPS gain claimed.

`tools/compare_frozen_captures.py` reports every residual, dimensions, bbox and maximum channel difference, uses exclusive JSON output, and was exercised against the identical standalone pair and known nonidentical city pair. The capture fixture's repeat flag changes only diagnostic captures, not game defaults.

## Same-process runtime control

Experimental binary SHA256 `6395debdc930693ec3f59a947d87609899e80ec310e1eaa7c16a10803556eeaf`, successful49.40s build. `GODOT_NG_COMPRESSION_RUNTIME_CONTROL=1` enables diagnostic-only environment polling per list; normal startup-only mode remains unchanged. `GODOT_NG_CACHE_COMPRESSION_UNIFORMS` selects the mode; a nonempty `GODOT_NG_COMPRESSION_CAPTURE_LABEL` enables labeled per-list counts. Counts query actual uniform-location availability before classifying active targets. This extra lookup/logging is diagnostic overhead, not timing evidence. Do not use it to assess FPS.

Standalone same-process off/on/on/off probe exits0 without ERROR. All four1920x1080 images are pixel-identical. Two opaque-list records per block: off72 active uploads, on18 sent and54 skipped, total72 active targets in all blocks. Empty transparent lists report0. Controls include two shaders, compressed/uncompressed geometry and different source surface bounds. Re-enabling baseline restores72uploads. City same-process evidence pending.

## Same-process city ABBA accepted for this view

Full original near-yard scene, fixed gate pose, normal native LOD. One process off/on/on/off exited0 without ERROR/SCRIPT ERROR. All four960x600 images are **pixel-identical**, including the fence region. Three opaque color-list records per block have invariant44,532 total active uniform targets. Baseline sends44,532; cached blocks send33,716 and skip10,816; final baseline restores44,532. This is a24.29% reduction in these three uniforms' active uploads in the opaque color list, not in all GL commands or draw calls. Per-list shadow/transparent counts are retained separately; shadow pass has multiple lists and must not be interpreted as one frame without joining them.

This controls the earlier between-process image residual and passes the held near-yard image gate. It does not solve the underlying cross-process fence variation, establish broader lighting/shader/animation fidelity or measure FPS. Diagnostic extra uniform-location queries/logging/runtime environment polling are excluded from any performance claim. Next collect focused startup-only opt-out/opt-in/off/on frame times without diagnostic labels/runtime control, and wider matched visual scenarios before default activation. Installed editor, templates and game defaults remain unchanged.

## Focused differential timing design

Added `--compression-timing` to the existing held fixture. Unlike the prior occlusion experiment it holds every original model and all new occluders in the same state, varying only the compression flag. Requires runtime control, empty capture label, no opaque-inventory output path, and normal focus checks. Counters, extra uniform-location queries, inventory I/O and per-list logging are absent during samples. Runtime environment polling remains in both modes, so this is a controlled differential estimate, not startup-only production acceptance. The choice avoids the demonstrated cross-process fence baseline variation. An8-block ABBA/BAAB run with128samples perblock is collecting; no result yet.

First focused differential attempt exited1: focus lost at block0/sample59. No samples.csv was finalized; all timing from this attempt is rejected. New attempt uses an always-on-top test window and grabs focus before block warmup, never during measured samples; the exact same focus rejection guard remains. This changes only the diagnostic fixture and requires a fresh output/data directory.

## Focused differential timing result

Fresh retry exited0:1,024focused samples, eight128-frame blocks, ABBA/BAAB; all sample indices/states checked. All8saved960x600 images pixel-identical. Counts invariant across every sample:24,903total draws,15,223root visible draws,9,679root shadow draws,2,323,162primitives. No diagnostic counter lines or inventory writes during measurement. Same runtime environment polling is present in both modes.

Frame medians off/on/on/off/on/off/off/on:42.418,40.755,39.651,39.724,39.806,43.184,42.665,42.683ms. Paired on−off effects:−1.6635,−0.0730,−3.3775,+0.0180ms. Render CPU medians:39.493,38.042,36.615,36.881,36.847,40.360,39.888,39.555ms. GPU:36.600,36.012,34.979,35.015,35.232,37.890,37.419,37.762ms. Mixed paired effect and baseline drift do not establish a stable FPS improvement. This is local Renoir/Compatibility held-scene evidence; Windows RTX4060 and normal driving remain unverified. Default stays off.

The first focus-lost run remains rejected. The retry changes only window focus preparation, with all original per-sample focus guards retained. Final PASS banner is inherited generic fixture wording; the actual one-view scope is established by metadata/CSV, not that banner.

Next prioritize a larger submission-cost reduction or an independent controlled reproduction only if it answers a new question. Do not rerun this unchanged eight-block experiment simply to obtain favorable numbers. Startup-only acceptance and wider visual checks are still required before activation; no install, release or push.
