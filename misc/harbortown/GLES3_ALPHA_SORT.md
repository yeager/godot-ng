# Stable alpha depth ties

Local change, 15 December 2026. AI-assisted implementation/review; no upstream issue or PR. This remains an uncommitted local fork experiment until broader validation and a requested publication.

GLES3 sorted alpha surfaces by material priority and instance depth only. An unstable sort could reverse multiple surfaces with identical keys when unrelated objects entered/left the list. A two-plane unlit fixture reproduced two center colors when toggling non-overlapping distractors. The city exposed the same issue at BWM Y5 glazing after occluder coverage changed.

Allocate a monotonically increasing `alpha_sort_id` with each GeometryInstanceSurface and use it only after equal priority and equal depth. Cache lifetime ordering is stable across culling-list changes. Different material priorities and different depths retain precedence. This does not solve general intersecting-transparent-polygon ordering or establish an FPS improvement.

Build: Linux editor, x86_64, optimize=speed_trace, debug_symbols=no, lto=none, accesskit=no, scons -j2. Incremental build48.37s. Local binarySHA256 `93e9fb8ff99e01a7b6ce164cd185955219c23762a2c7f9b8824d02b5d0d21115` (121164c99 plus existing working changes). Supersedes local49cb4eff...; installed pinned a1e61e917 and templates remain unchanged.

Game tools/alpha_tie_probe.gd:33distractor counts, original pinned comparator produces2colors; corrected local comparator1color. `--expect-stable` passes, priority/depth controls pass. Game city residual fixture on local engine:3selected off/on pairs plus repeatedcontrols/candidates pixel-identical,352rendered poses/12PNGs. Full88pose/352PNG first-frame city gate subsequently passed:0off/on differences,0control drift,0candidate drift (fresh user data, normalLOD, matched inside viewport-off baseline). Matching inside baseline is needed because the viewport safety guard also disables older occluders.

Game review: docs/test-reviews/alpha-sort-20261215. No installed-engine, package, lock, public release or upstream change. Broader visual/platform/performance checks remain.
