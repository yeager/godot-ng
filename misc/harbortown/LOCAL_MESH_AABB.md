# Local mesh AABB reuse prototype — 15 December 2026

Prior motion profiling measured8,378plain meshes among8,494updated instances per frame and repeated local AABB refreshes (instrumented attribution, not an FPS estimate). Ordinary rigid mesh local bounds are independent of their world transform. The local prototype changes only instance_set_transform queueing: on opt-in ordinary meshes without skeleton or mesh-instance deformation, queue the world/spatial update without additionally requesting a local AABB refresh. Existing pending true flags are preserved by `_instance_queue_update`; dependency/mesh/custom-AABB/margin/scenario/skeleton invalidations remain untouched.

Startup-only `GODOT_NG_REUSE_MESH_LOCAL_AABB=1`; defaultOFF. Non-mesh objects, skeletons and mesh instances follow the original path. No new bounds representation, geometry/LOD/visibility changes, or world-AABB/BVH/pairing shortcut. `_update_instance` still executes for every queued movement. Source invalidation audit covers dependency callbacks, mesh/base changes, custom AABB, margin, skeleton attachment and scenario insertion. Real-game/platform/performance acceptance remains open.

## Build and identity

Incremental -j4build exits0 in54.41s. Current experimental binarySHA256909f00d3876fff480826b63a62ce4da4d6e855c2cea60fc17df155d707fa6e20 replaces988d at the development path. Earlier default-off experiments, corrected alpha ordering and LOD-statistics fix remain in the binary. Installed pinned editor/templates/engine lock remain unchanged. Baseline full source/preimage/after hashes and isolated patch retain the exact scope among preexisting dirty engine work.

## Standalone graphical and native-count probe

Two fresh processes of the SAME909f binary, reuse0/1, isolated XDG; second copies only first shader cache. Compatibility on local AMD Renoir; asyncGLwriter1, defaultoff unrelated experiments, bounded native dirty-queue observer gatedREADY0duringstartup/queries/screenshots/shutdown and1during twelve mutation/frame windows. Both exit0 without ERROR, finalREADY0.

Four ordinary meshes share BoxMesh, plus a real one-bone weighted/skinned ArrayMesh and an ArrayMesh with a Wide blend shape. Twelve states exercise translation, negative/nonuniform scale, shared geometry resize with transform pending, custom AABB, extra margin, blend-shape weight change, bone pose change, mesh replacement/hide/show, clearing custom bounds/margin, remove/reinsert with changed custom bounds and continued translation. Both deformed instances move each state. Actual game assets are not replaced by this diagnostic.

All12off/on640×480 images pixel-identical (existing compare_frozen_captures reused), all144strip-AABB query results and rendered draw/primitive counts identical. Step6 image inspected.48native rows per process, all matched to mutation windows, no unmatched or dropped events. Total world-instance/mesh update counts stay identical. Pure movement states0/1/5/10:6local AABB updates→2, retaining the2deformed-instance refreshes. Shared mesh resize state2:6→6, confirming transform queueing does not clear pending geometry invalidation. Reinserted geometry retains its dependency update. Strict count assertions retained.

This verifies the intended local-work reduction and these invalidation cases; it does not prove all renderer/platform behavior or faster FPS. Next add buffer/surface replacement and broader query/lighting coverage, actual-city motion/LOD/shadows before performance or activation. No unchanged timing retry; no timing collected here. Prototype remains opt-in/defaultoff; no installation, commit, push or release.


## Extended surfaces, buffer bounds, local lights and queries

Extended the existing probe behind explicit --extended, preserving the original fixture/source. SAME909fengine; no engine rebuild or behavior/default change. Two fresh off/on processes with isolated XDG, copied shader cache only for second, observer capture gating as before. Final39780both exit0 without ERROR; READY0atcompletion.

Twenty states add a dynamic ArrayMesh and real MultiMesh fallback, shadow receiver, shadowed blue omni and warm spot light. Tests cover clear/rebuild surface data, raw vertex-region upload WITH caller-supplied correct ArrayMesh custom AABB, clearing custom bounds/rebuilding, second surface addition, empty surfaces and restoration, instance-buffer change/visible count, moving omni/range change and spot cull-mask toggle. Skin/morph objects and the original cases remain present. Normal buffer updates do not automatically supply new conservative bounds; the probe explicitly follows that API contract.

All20off/onimages pixel-identical and draw/primitive counts identical; local light/mesh/total instance update counts and dependency counts equal perstate.80native rows/process, all assigned to mutation windows, none dropped/unmatched. Local-AABB refresh count alone is reduced on unchanged ordinary meshes. Query coverage:12stripAABBs +12rays +frustum +targeted dynamic-edge AABB perstate =520comparisons. Explicit edge assertions: DynamicSurface absent before expansion(step12), present after vertex upload+custombounds(step13), absent again after reset/rebuild(step14). Thus the dynamic-bounds control checks a known result change, not just equality of two equally uninformative query sets.

Initial extended fixture had500matching query results/images but its strip boxes stopped before the front dynamic mesh. Retained as limited-query-* with its source and audit; final fixture extends their depth and adds explicit edge assertions. This is corrected functional coverage, not an unchanged performance retry. Native debug cull APIs are broad-phase queries; no claim that an empty-surface instance must disappear from every broad query. Images at13/16 inspected for widened shape, local lighting/shadows and empty-surface transition.

Evidence extended-audit.json/extended-step-*-visual.json plus off/on metadata/logs/observer rows and source hash. Actual-city moving/LOD/night/shadow/platform checks and performance evidence remain open. Default staysOFF; no installation/push/release.


## Initial actual-city motion control — visual gate OPEN

Reused existing object_uniform_drive_route.gd continuous-startup mode and added explicit --night-blue for fixed night/emergency-light coverage. Four separate fresh processes, SAME909f engine, reuse0/1 in day/night-blue; isolated XDG, copiedshadercache only, observer enabled, uniform caches0/unrelated experimentsdefaultoff. Owned95497collected allfour exit0. Fixed normal game1/60steps perrenderedframe,256focusedframes each, real player/traffic/pedestrian updates with shader/child clocks held. This is controlled motion, not live wall-time gameplay.

All256frame player positions/speeds/cameras/visible+shadow draws/primitives match within each lighting pair. Native profile256rows/process, exactly256assigned/no unmatched/dropped rows; world instance/mesh/plainmesh/light/dependency/BVHupdate/BVHchange counts match perframe. Local AABB refresh median day8,497→123; night-blue8,544.5→148.5. This establishes roughly98%less of this LOCAL refresh operation while retaining world/spatial updates; it is NOT98%faster FPS. Observer clocks are included and their number changes with skipped work; CPU spans are not an uninstrumented performance estimate.

Final image comparisons FAIL:474pixels day (bbox870,155–923,298),6night-blue (bbox873,158–905,160). Residual area visually corresponds to the far-right tree/nearby shadow region; attribution is not proven. Source foliage.gdshader uses builtinTIME. Engine.time_scale0 holds progression after startup but does not establish equal startup shader phase across separate processes. This is a concrete fixture hypothesis; do NOT mask pixels, disable product wind or activate the prototype. Next diagnostic should hold the foliage shader phase identically in test-only copies and preserve original material parameters, with retained off/off controls if needed. No unchanged timing rerun.

User asked how much faster than original Godot: no verified official-Godot FPS comparison exists. These data compare one opt-in change OFF/ON inside the same instrumented development fork. Keep that distinction explicit; overall FPS gain remains unproven. DefaultOFF/pin/installed engine unchanged. All raw failures and initial fixture/hash records retained.


## Actual-city fidelity gate passes with complete foliage clock control

Six fresh processes completed successfully: OFF-A / ON / OFF-B for day and night with blue emergency lights. Same experimental 909f binary, 256 focused fixed simulation steps each, native observer enabled. The strict auditor (`all-material-clock/audit/audit.json`) passes all state and count controls and all 20 checkpoint image comparisons at frames 0, 63, 127, 191 and 255 (960 × 600, zero changed pixels). Representative day/night final images inspected. Each process has exactly 256 assigned native rows, no dropped or unmatched events. Player/camera poses, speed, visible/shadow draws, primitives, world instance/mesh/light/dependency and BVH update/change counts match frame by frame. Local refresh medians remain day 8,497 → 123 and night 8,544.5 → 148.5; independent OFF controls match.

The fixture copies shaders only for testing and holds the foliage phase at 1.25 seconds while retaining builtin TIME usage (and thus animated-material classification) and every existing material parameter. Scanning actual mesh/MultiMesh bindings finds nine foliage materials; the tree registry alone contains eight and misses a shrub material. The earlier registry-only experiment retained 25/8 final ON pixel differences and 21/2 independent OFF differences. Complete nine-material control removes all residuals in this sampled comparison, supporting the test-clock attribution for these cases. Original product foliage shader hash is unchanged. Earlier failed controls and raw residuals remain archived; no image masking or product wind removal.

A rejected direct TIME-to-constant fixture changed animated shader classification. A separate rejected process was interrupted after its active output directory was moved; its FileAccess error is a test-management error, not an engine failure. Both are retained and excluded from acceptance.

This closes sampled actual-city day/night/LOD/shadow fidelity for this route, not every rendered frame, every scene, target platform or uninstrumented performance. No FPS gain against official Godot has been measured. Prototype remains default OFF; installed editor/templates/pin unchanged. Next required gate is uninstrumented performance using the now-controlled fixture, followed by wider/platform acceptance. Do not repeat prior unchanged timing experiments or treat observer spans as saved frame time. No commit/push/release.


## Unprofiled controlled timing: no stable benefit established

Eight predeclared runs completed exit0,2,048focused frames, exact state/count equality and six identical final image comparisons. Native queue observer disabled; existing viewport timers retained. Day OFF/ON/ON/OFF medians46.394/45.9265/42.424/42.5075ms (paired savings+.4675/+.0835ms). Night-blue ON/OFF/OFF/ON49.328/51.2395/50.9215/51.455ms (+1.9115/−.5335ms). Day drift exceeds paired change and night reverses sign: no stable FPS benefit proven. Full results in unprofiled-timing/README.md and audit/audit.json. No unchanged retry; next explanatory control or target-platform profile needed. Prototype remains defaultOFF, official-engine comparison absent. All eight processes collected/no own live process.
