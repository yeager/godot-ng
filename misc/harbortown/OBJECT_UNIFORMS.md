# Object integer uniform reuse, 15 December 2026

Local experimental binary SHA256 `1b943cfd3ebf7762e116df3f50e3378316b2c5b8a8986c6e010f1d046e2fe6bc`, successful51.47sbuild. Installed engine/templates/game defaults unchanged. Both uniform caches remain default-off.

New independent opt-in `GODOT_NG_CACHE_OBJECT_UNIFORMS=1` caches exact uint32 values of MODEL_FLAGS, INSTANCE_OFFSET and LAYER_MASK. Only same shader data/variant/specialization in the current render-list invocation can reuse each value. Every changed value or shader transition uploads again. All existing writes to these uniforms in this renderer are replaced in place; UV offset, transforms, lights, compression uniforms, geometry/LOD/visibility/draw order remain unchanged. No blending/deformation/instance-state exclusions are needed for exact-value reuse, but wider behavior still requires verification.

Diagnostic runtime control and labels are shared with the prior compression experiment. `--object-uniform-pass` in image/timing fixtures switches only the new object cache and forces compression cache off. `OBJECT_UNIFORMS` records are parsed using analyzer `--prefix OBJECT`; missing locations do not count as active uploads. Diagnostic queries/logging/runtime polling are not production FPS evidence.

Updated standalone probe varies compressed/uncompressed geometry, shader programs, nonuniform scaling, layer masks and per-instance brightness parameters. Same-process off/on/on/off exits0 without ERROR, four1920x1080 images pixel-identical. Unique instance uniform offsets force all24active uploads in both modes;18optimized-out wrapper calls skip in cached mode. This is a useful changed-value guard control, not an active GL upload reduction. City positive reuse/image evidence pending. No timing/default activation/release/push.

## Same-process city evidence

Fresh full original near-yard scene, fixed gate pose, native LOD. Off/on/on/off exited0 without ERROR/SCRIPT ERROR. All four960x600 images pixel-identical. Three opaque color-list records/block:29,922active targets invariant, baseline29,922sent vs cached1,102sent/28,820skipped, final baseline restored. Compression cache is disabled throughout, verified by invariant44,532compressionuploads in all blocks. This isolates the new cache. It avoids96.32%of these three integer uniforms' active uploads in this color list, not96%of rendering cost. Shadow/transparent records retained separately; no frame-time claim.

Changed-value standalone control remains important: distinct instance offsets still all upload. These limited tests do not establish every shader/deformation/moving/night case. Next focused eight-block same-process differential timing with diagnostic label/query/logging off, identical scene states and focus guards; this is a different optimization than the prior compression timing. Broader visuals/Windows/startup-only verification before activation. No installed-engine change, release or push.

Focused timing is collecting with object cache only, compression disabled, no diagnostic label/query/logging or inventory path; eight128-frame blocks, same originals/occluders/camera, always-on-top focus preparation and per-sample focus guards. Runtime environment polling remains equally in both modes. Fixture snapshots retained for reproducibility. No result or performance claim yet.

First focused object-cache timing attempt exited1 at block6/sample95 due to focus loss. No samples.csv finalized; the entire attempt is rejected as timing evidence. Earlier saved images are retained only for diagnosis. Retry uses identical eight128-frame blocks, same binary and same focus guards; it recovers invalid acquisition, not an unchanged experiment repeated for favorable timing results.

## Focused differential timing result

Fresh retry exited0:1,024focused samples, eight128-frame ABBA/BAAB blocks. Sample indices/states checked. All8saved960x600 images pixel-identical. Counts invariant every sample:24,903total draws,15,223root visible,9,679root shadow,2,323,162primitives. Metadata confirms object-cache experiment; compression disabled; no diagnostic uniform logs or snapshot I/O during samples. Runtime environment polling remains equally in both modes, so this is differential local evidence, not startup-only shipping acceptance.

Frame medians off/on/on/off/on/off/off/on:41.794,38.951,38.868,40.156,40.334,41.983,37.029,36.781ms. Four paired on−off effects:−2.8430,−1.2875,−1.6490,−0.2480ms (about0.7–6.8%shorter frame time). Render CPU medians:38.859,36.413,36.081,37.577,37.679,39.310,34.573,34.288ms. GPU:36.625,35.028,34.875,35.873,36.353,36.133,31.815,31.211ms. All four pairs favor caching, a promising local result; magnitude varies with baseline drift. Do not extrapolate to general FPS gains, normal driving or Windows RTX4060.

Host observation during slow startup recorded substantial I/O pressure (avg60some61.17%,full57.43%); process was observed waiting on disk. Root filesystem had6.8GB available, /tmp13GB available. The snapshot precedes measured blocks and cannot establish their exact interference or causality. It is retained as a limitation, not used to adjust timings. First focus-lost run remains fully rejected.

Next broader same-process day/night/moving and shader/layer/instance controls, then startup-only and Windows/hardware performance checks before default activation. Compression and object caches remain independent/default-off. No installed-engine/template change, commit, push or release.

## Five-view visual gate

Same-process ABBA route exited0 without ERROR/SCRIPT ERROR. Five views: blocked-core, yard-day, yard-night, street-day and near-yard;20captures total at960x600. All15candidate/control comparisons are pixel-identical; camera transforms and visible/shadow draw counts invariant per view. Baseline visible/shadow counts:19215/1904,28847/1564,28847/9,16447/6051,15223/9679 respectively. Representative cached images in all five views were visually inspected, including night local-light/emissive content and street vehicle glazing/shadows.

This visual fixture collects no frame times and writes no samples.csv. It sets only held test mode to `benchmark` after startup to prevent focus-loss pause UI changing the images; actual game defaults/autopause behavior are untouched. It does not claim focused timing or normal gameplay motion. All original models/nativeLOD and occluders remain fixed between modes; compression cache disabled. Fixture/auditor snapshots retained. Next moving transforms/instance updates and startup-only verification, then Windows/NVIDIA before default activation. Underlying between-process fence variance remains separate.

## Changed normal-driving states

A new fixture advances the actual game `_process(1/60)`20times before each pose, using the existing road driving/wheel/traffic/camera updates. Four poses each at day/night,8states total. Per-step-segment movement2.474,2.724,2.778,2.778m in both phases; speeds7.803 then8.333m/s. Actor transforms differ between poses, camera follows, then both are held during each ABBA comparison. Compression cache remains off.

Fresh full-size run exited0 without ERROR/SCRIPT ERROR. All32images at960x600 pass24pixel-identical candidate/control comparisons. Actor/camera matrices and visible/shadow draw counts invariant within each state. Representative final day/night images inspected, including changed traffic/pedestrian positions and headlamp illumination. This proves these stepped driving-state images, not continuous-driving FPS, every vehicle or all animation states.

Initial fixture run exited0 but OS window decorations reduced client height to563; auditor rejected it. It is not accepted as the specified960x600 gate. Borderless setup, resize settling and per-capture size assertions corrected this. Rejected run log/metadata/one example retained separately. No images were resized to pass. Latest PROJECTMEMORY continuation section consolidated to avoid contradictory superseded next steps; detailed chronology stays in reviews/ledger.

Next dynamic instance-parameter/layer/program updates, startup-only mode and real-time driving/Windows checks before default activation. Both caches stay off; no release/push.

## Dynamic instance states and startup-only mode

Two fresh standalone graphical processes, cache off/on at startup, runtime control unset and compression off. Both exit0 without ERROR/SCRIPT ERROR. Three640x480 states update per-instance brightness, shader/material assignment, compressed/uncompressed source mesh, nonuniform scaling, rotation and object layers. Camera mask changes3→1→3, so half the objects are culled in the middle state. All three off/on image pairs are pixel-identical and states visibly differ. Representative layer-filtered image inspected. This checks ordinary startup-only selection and dynamic object state; no per-list diagnostic queries/logging/polling during these captures. It does not measure city startup-only or continuous-driving FPS.

Completed task-owned isolated XDG data directories were enumerated, checked against readable live process XDG_DATA_HOME values and removed after evidence retention. Cleanup manifest records19directories, approximately1.36GB apparent data, and available-space delta. Retained review logs/images/source snapshots remain. No unrelated test directories/build tooling/source/original recordings removed.

Next full-city startup-only/continuous-driving and Windows/NVIDIA acceptance. Both caches still default-off; no engine install/release/push.

## Startup-only controlled continuous driving

Four fresh graphical processes off/on/on/off, runtime control/counter labels unset and compression disabled. Same binary,960x600,256focused frames each (1,024total). Each rendered frame advances normal `_process(1/60)` with gas; independent child/shader clocks remain frozen. This is a fixed-step continuous-rendering benchmark, not full wall-time gameplay acceptance. All four runs exit0 without ERROR/SCRIPT ERROR. Each travels35.1968m. Every sample matches exactly across all four runs for serialized actor x/y/z, speed, camera transform, visible/shadow draw counts and primitive count.

Frame medians off/on/on/off:74.155/59.702/55.027/58.9655ms; paired on−off:−14.453 and−3.9385ms. The first pair has strong baseline/host drift, also seen in game-process/render CPU/GPU timings. Reverse-order pair is about6.7%shorter, encouraging local evidence; do not claim a portable19.5%gain from the first pair. Render CPU medians39.897/31.297/28.604/30.849ms, GPU42.133/34.991/33.428/34.718ms. Game-process medians13.593/10.924/9.971/10.516ms indicate differing load/overlap; not an isolated uniform-call timer. These frame times remain poor on this Renoir machine.

Final image off/on differs450pixels, reverse pair227pixels, localized near the right-edge tree-shadow/street detail region. Enlarged crops/amplified difference inspected. Unchanged-mode controls also differ there: off/off307pixels, on/on463pixels, bbox about(870,155)–(923,298). This establishes baseline startup variation, not its cause; images are not promoted to an exact startup fidelity pass. Prior same-process held/stepped visual gates remain exact. No counter log or inventory I/O during measured samples.

Next wall-time gameplay/Windows-NVIDIA acceptance and investigation of baseline shadow-detail variation before default activation. Further substantial rendering/setup costs remain; the object cache alone does not establish playability or completion of the performance goal. Both caches stay off; no release/push/install.
