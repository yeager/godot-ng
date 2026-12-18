# Opt-in CPU-side culling observer

AI-assisted local diagnostic, 15 December2026. No upstream issue/PR or public release.

Set GODOT_NG_CULL_PROFILE_PATH to a fresh absolute CSV path. renderer_scene_cull.cpp records existing occlusion-buffer and DEBUG_CULL_TIMEinstance-traversal boundaries. It retains at most8192render-thread rows and counts drops; writes once in SceneCull shutdown. Empty env disables collection/output. Existing files are refused. No culling math, geometry, temporal jitter or policy changes.

Elapsed scopes include worker waits/scheduling, not summed workerCPU or GPUtime. Rows identify viewportRID and start Unix/ticks so they can be joined to benchmark block clocks. Data is numeric plus two fixed phase labels, no arguments/environment/scene paths exported.

Current experimental binarySHA256 abbf9f43ce46fdb101e3cfd3b0b655e0c769ce53ff181bfc65efc7b2c8fb55c4 (121164c99+workingchanges), supersedes93e9fb8. Installed pinned engine remains unchanged. Build77.15s succeeded after correcting the FileAccess C++static method name.

Smoke:212spans/drop0, alpha observeron/off33colors/depth/priority controls identical. Existing file hash preserved in standalone headless projection test. Full city2view/1024focused:2674spans/drop0,exact128events/phase/block,8finalimagesidentical. Occlusion buffer~.3–.4ms and instance cull~1.5–1.8ms; active11newcores show no consistent millisecond penalty at near yard. Move priority to larger rendering/submission work, not new camera-area heuristics or duplicate dirty caching.

Evidence in game docs/test-reviews/cull-internal-20261215. No new FPS, Windows, package, install or publication acceptance. Capacity overflow source-reviewed, not stress-tested.
