# Dirty instance queue, 15 December 2026

## Identity and observer

Experimental local Godot NG binary SHA256 `f32096efcfa563ac661c00a85953c711ddf1a3fb7368266e206c2d72a1dc1b36`, successful57.18sbuild. Adds a default-off queue-flush observer to prior1b943cfd... uniform-cache binary. Installed engine/templates/game defaults unchanged. Prior cache performance results belong to their recorded binaries, not this new build's performance.

Fresh absolute `GODOT_NG_DIRTY_PROFILE_PATH` and `GODOT_NG_DIRTY_PROFILE_READY=1` enable CPU-side wall spans for the instance queue and dirty-resource update separately, plus counts of instances/AABB/dependencies/meshes/plain meshes/lights. No rendering, visibility, geometry, culling math, dependency or pairing policy changes. Original loop remains in the disabled branch. Only three clock reads per enabled batch; counts add observation overhead. Eager instance updates outside this queue flush are not counted. Rows bounded8192 with dropped counter; output written once at scene-cull shutdown, never overwrite existing file.

## Verification

Three standalone off/on observer image pairs640x480 pixel-identical; both processes exit0 without ERROR. Observer-off emits no file. Smoke emits73rows/drop0 and positive instance/AABB/dependency counts (includes its cleanup because this initial smoke predates the narrower capture stop). Existing-file control exits0 with expected warning and unchanged file hash. These are observer correctness observations, not an FPS result.

First full city attempt left READY enabled during shutdown, retained8192rows/dropped171386; strict auditor rejected it. Inspection showed256rows in the measured interval and retained data extending0.309s beyond its end, consistent with the code's per-instance free() queue flushes. Nevertheless it is not promoted to a complete accepted profile. Capture now stops READY immediately after the final measured frame, before timers/file output/scene cleanup. No buffer enlargement or dropped-row tolerance was used.

## Accepted driving evidence

Fresh gated full-city run exited0 without ERROR/SCRIPT ERROR.256focused frames, one queue flush each,256rows joined by monotonic sample start/end timestamps; no unmatched rows, instances or drops. Every actor position/speed/camera/visible/shadow/primitive sample matches the prior controlled startup driving baseline. Fixed normal1/60game steps and frozen independent child/shader clocks, not wall-time gameplay acceptance. Both uniform caches disabled.

Per-frame medians:8,494updated instances;8,494AABB updates;8,462meshes;8,378plain meshes (no skeleton/mesh-instance deformation);1light. Dependency updates median0,p95=4,total292. Queue update wall span9.156ms median/12.116p95; dirty-resource updates0.3105ms/0.494p95. Recorded rendering setup median9.5875ms/12.695p95. Source confirms setup includes scene/canvas preparation; measured queue work accounts for most of it in this run. These are instrumented spans, not CPU cycles, GPU timings, savings or causal estimates for individual operations.

## Next step

Investigate transform/AABB/spatial pairing work in `_update_instance` and preserve invalidation for changing mesh/custom bounds/skeletons/lights/decals/probes. Source currently rereads local mesh AABB on transform; counts establish volume, not that this lookup dominates. Do not remove dependency/pairing work blindly. Need finer attribution before choosing a larger optimization. Overall rendering/gameplay/Windows acceptance remains open. No install, commit, push or release.
