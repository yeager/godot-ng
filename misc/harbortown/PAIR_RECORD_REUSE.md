# Renderer pair-record recycling prototype — not accepted

Source review confirmed that RendererSceneCull rebuilds InstancePair records for each overlap and frees prior records, including kept relationships. PagedAllocator already reuses physical memory pages. The hypothesis saves record construction/destruction and allocator bookkeeping, **not one general heap allocation per overlap**. Earlier instrumented pairing cost (~1.253 ms median in a controlled driving trace) includes BVH queries and callbacks, so that entire span is not the prospective saving.

## Ordering model

`tools/test_pair_record_reuse.py` compares the original algorithm with a query-buffer/recycled-record algorithm. Both endpoint-list orders, pair markers and callback sequences **including graph state at callback time** match across 6,963 deterministic cases: randomized updates, all query permutations on a small graph, duplicates, zero/shrinking/growing overlap sets and 80-hit overflow. Model record requests are 17,903 original / 5,910 candidate with 11,993 reuses in its randomized sequence. These are model counts, not measured native allocations or FPS.

## Native prototype

Isolated patch/source baselines are retained here. New opt-in `GODOT_NG_REUSE_PAIR_RECORDS=1`, default false, read once at startup. Query order is collected in a 32-entry stack FixedVector plus an uncapped LocalVector overflow. No candidates are dropped. Old callbacks and pair markers are processed in their existing list order, both endpoint links detached in destructor order, and records are relinked in reverse query order to reproduce SelfList front insertion. Excess old records return to the allocator. The actual BVH query/filter and pair/unpair callbacks remain in place. No per-instance shared scratch state or overlap cache is introduced.

Linux incremental build exits 0 in 66.49 s. Experimental binary now SHA256 `ad03fa00687a5058245b970345c3afda4fed35a85f50a54d5ebdeede870a5aa1`, superseding bd7c locally. Old native changes are preserved; installed engine, lock and templates are untouched. No default activation, game/runtime feature change, commit or release.

## Native graphical gate — FAILED

`tools/pair_record_probe.gd` uses 96 geometries and twelve colored omni lights, with initial light bounds covering >32 geometries, overlap shrink/growth, layer-mask changes, hide/show, light deletion and a second creation/deletion generation. Same prototype binary, separate fresh XDG processes with reuse 0 and 1; async GL cache enabled in both, other native experiments default off. Both runs exit 0 without script errors or leaked-resource warnings and save twelve images each. One representative image was inspected.

`audit.json` is **not passed**:

- Generation 0/state 2 (light masks): 2,003 changed pixels, bounds (208,199)–(432,325), identical counts.
- Generation 0/state 3 (hide/show): pixels identical but total counts differ, 130 draws/780 primitives off versus 391/3,912 on.
- The other ten states have identical images and counts, including every state of generation 1.

Do not waive the failed states on the strength of the Python model, late-generation success or a plausible renderer explanation. No native allocation counters or FPS acceptance exist. Host I/O pressure was observed after the first run (full avg60 ~64.65%); that observation does not attribute the visual/count discrepancies or justify a timing conclusion.

Next: distinguish a native semantic defect from startup-dependent light selection/shadow scheduling. Twelve lights intentionally exceed common per-object selection limits and must remain in the test. A control or a same-process branch comparison with verified native activation/order tracing is a new hypothesis; do not simply rerun unchanged to obtain favorable images, reduce the light count, omit mask/delete cases or weaken pixel/count gates. Keep both endpoint order and callback timing invariants. Prototype remains default off until all relevant gates pass; full-city motion/type/platform and unprofiled timing gates are still open.

## Same-process mode and ordered-neighbor diagnostic

Added opt-in `GODOT_NG_PAIR_RECORD_RUNTIME_CONTROL=1` and `GODOT_NG_TRACE_PAIR_RECORDS=1`. The runtime control reads the selected mode at each instance update; its extra environment reads and trace output make this a **functional diagnostic, not a timing configuration**. A nonempty `GODOT_NG_PAIR_RECORD_CAPTURE_LABEL` records actual native mode, updating object ID and ordered neighbor IDs after pairing. Defaults remain off; ordinary startup-only mode remains available.

First diagnostic build succeeded 60.81 s (SHA3e12f3fc…), but a bool passed to vformat `%d` generated formatting errors. That run is rejected as `rejected-runtime-format`; its saved images are not native-mode proof. Corrected explicit int conversion rebuild succeeded 52.33 s. **Current local binary SHA256 `600ad80e28f39a780145ef086323b95c793e40756f82b14934e5b17695f13c5e`** supersedes ad03 locally. Installed editor/templates/lock remain unchanged.

The corrected `runtime/` fixture keeps all 96 geometries, twelve-light mask/hide/range/delete states and two generations. It alternates off/on/on/off per state. An identical dependency refresh ends at the same pose and bounds, so an already created object participates in each selected native path. State-entry changes occur before the first baseline block; this does not independently exercise every possible transition while starting in the candidate mode.

Exit 0, no error lines, 48 captures. All 36 within-state image and draw/primitive comparisons are identical. Native trace verifies the requested mode for all 48 labels: 4,881 update events, 2,441 off and 2,440 on. This removes cross-process object allocation identity as a variable for this held comparison; it does not retroactively pass the earlier separate-process gate.

**Ordered-update gate remains failed.** Event/update/neighbor sequences differ across blocks, including every initial-versus-restored off control. Two low-range states have matching settled candidate/control sequences, but most others do not. `control-order-audit.json` also shows some control differences in intermediate neighbor sets, so this is not merely cosmetic ordering to waive. RendererSceneCull::update unconditionally runs both BVH `optimize_incremental` calls each frame, while the first block additionally inherits state-entry pending work. These are concrete candidate confounders, not proven attribution of every difference. Do not equate arbitrary frame-to-frame traversal order with a fixed-input algorithm test.

Next gate should record the actual query sequence **within each native pairing invocation** and compare it with the post-pair ordered target list, with callback-order evidence as needed. This tests each algorithm against its own identical input sequence and retains all twelve lights, overflow and lifecycle cases without disabling necessary behavior. Full-city/type/platform, actual native reuse counts and unprofiled performance remain open. No activation or FPS claim; earlier failures remain retained.

## Per-invocation input, callback, endpoint and record checks

The previous cross-frame order comparator was not an equal-input algorithm check: it compared whatever order the evolving BVH returned in different frames. New default-off native trace snapshots each invocation's exact accepted query sequence and old target list, records actual pair/unpair callback invocation order, snapshots all affected endpoint lists, and verifies their final expected ordered neighbors. No trace snapshot is allocated unless trace and a capture label are explicitly enabled. Actual pair-record allocator calls/reuses are counted within these traced repairs. This is diagnostic work, not an FPS configuration.

`tools/audit_pair_record_invocations.py` independently reconstructs legacy callback semantics from each logged old/query sequence (including duplicate-marker behavior), compares final target order with its query, requires native checks of both endpoints and verifies allocator arithmetic. It also checks native versus requested mode for every label. It does not merely compare two frames' BVH traversal order or waive residuals. Native source and isolated patch are saved.

Linux build exits 0 in 35.78 s. **Current experimental binary SHA256 `95370942bcf1a0cb0e0ff9c753f4971a5f10661d453720130ef71a6ef861dc4a`** supersedes 600ad80 locally; installed editor/lock/templates are unchanged.

First `invocation/` run passes every per-invocation check across 4,881 native updates/48 labels. The new counters reveal an important coverage limit: on-mode has 37,688 reuses but zero allocation/free or pair/unpair callbacks. The prior fixture's state-entry changes happened before its baseline block. That run proves kept-pair repair, not candidate-first transition handling.

The extended `--candidate-transitions` fixture explicitly enables reuse during all state-entry changes, then performs the existing off/on/on/off held repairs. It keeps all 96 geometries, twelve lights, >32 overlap cases, masks, hide/show, shrink/growth, deletion and both creation generations. `transitions/` exits 0 without error/warning lines; 48 captures produce 36 identical within-state image and draw/primitive comparisons. All **6,123 native repairs over 60 labels pass** per-invocation semantics, including actual on-mode additions/removals:

| Traced repair mode | Updates | Accepted overlaps | Old records | Allocated records | Freed records | Reused records | Pair / unpair callback entries | >32-hit updates |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Off | 2,440 | 37,688 | 37,688 | 37,688 | 37,688 | 0 | 0 / 0 | 216 |
| On | 3,683 | 50,066 | 40,218 | 9,872 | 24 | 40,194 | 9,872 / 24 | 322 |

These are actual operations **inside the labeled PairInstances repair calls**, not general heap calls or all scene teardown operations. State-entry and held workloads differ between the mode totals; do not compare totals as a matched benchmark or infer a frame-rate percentage. Cleanup via `_unpair_instance` lies outside these counters; the completed deletion/recreation test and clean exits provide separate lifecycle evidence.

The old cross-frame sequence audit still reports differences, as expected from the changing input and entry work. Its image/count fields pass; it is retained, not relabeled as an order proof. The new same-input invocation checks are the relevant order evidence. Earlier separate-process image/shadow-count residuals remain documented and are not retroactively called a successful universal startup gate. No production activation, installed-engine change or FPS acceptance.

Next: bounded full-city movement/order/visual checks and actual unprofiled timing without per-instance environment reads or trace allocation/output; wider renderer-type and platform coverage remains open. Do not dump unbounded per-instance city traces given current disk space, repeat unchanged standalone gates, or discard the original failing evidence.

## Bounded full-city stepped-driving gate

Added diagnostic-only `GODOT_NG_PAIR_RECORD_OBJECTS`, a comma-delimited allow-list of scene object IDs. An empty list retains standalone trace behavior. City capture selects the eight largest visible-in-tree player geometry parts (including shell, chassis, interior and tyre) plus both player roof-spill lights. Exact IDs, paths and types are stored in city metadata. Other scene objects still use the selected pairing algorithm; only these ten objects produce diagnostic snapshots/output. Each snapshot still validates all affected endpoint lists, including other linked objects. This is bounded selected-object evidence, not an exhaustive audit of every city instance.

Incremental Linux build exits 0 in 57.57 s. **Current local experimental binary SHA256 `054530dd4c92b6ffd007eb5f3ad43cd335d8770bc4fcc7bac49897f2a1d63989`**, superseding 953709 locally. The added filter affects explicit trace mode only; installed editor/lock/templates and game defaults remain unchanged.

The existing `object_uniform_drive_route.gd --pair-record-pass` advances normal game driving code for twenty 1/60-second steps before each pose. Reuse is enabled during those advances; one actual rendered update is observed under the motion label. The held off/on/on/off blocks also offset the real actor by 0.37 m and restore its exact transform to force real updates in each mode. Eight day/night poses cover 2.474–2.778 m normal-control advance per pose; night poses enable alternating actual blue-light banks. Actor and camera snapshots remain identical within each held comparison. Child/shader clocks remain frozen: this is **not continuous real-time gameplay or FPS acceptance**.

`city/` exits 0 without script errors. The graphical audit passes all 32 images / 24 pixel-identical comparisons, unchanged visible/shadow draw counts, and exact actor/camera transforms within each pose. Night capture inspected. Selected-object per-invocation gate passes all **612 native repairs / 40 labels**, with additions, removals and overflow in both modes:

| Mode | Repairs | Accepted overlaps | Old records | Allocated | Freed | Reused | Pair / unpair callback entries | >32-hit repairs |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Off | 272 | 13,644 | 13,660 | 13,644 | 13,660 | 0 | 20 / 36 | 16 |
| On | 340 | 16,959 | 13,759 | 3,234 | 34 | 13,725 | 3,241 / 41 | 20 |

Totals include different motion/entry work and are not matched allocation or FPS percentages. Per-call query order, callbacks, endpoint lists and expected allocator bookkeeping are independently checked as before. Selected blue lights reach up to hundreds of nearby city geometries; none are truncated by the trace filter. The complete log is 1,404,589 bytes (~1.34 MiB), rather than an unbounded whole-city trace. Source/auditor snapshots, native isolated patch, binary hash, raw images/metadata/log and both audits are retained.

Next: remove per-instance environment polling from the timing control (refresh at a bounded render-update boundary, with control-state verification) and measure with trace/snapshots/output fully disabled. Continuous real-time, broader renderer types/platforms and the earlier separate-startup residual investigation remain open. No activation or release; do not repeat this unchanged stepped visual gate merely to collect more passing images.

## Bounded runtime control and first valid motion timing

Runtime mode selection is now cached in GodotNGPairRecordConfig and refreshed at `update_dirty_instances`, plus the explicit eager dirty flush in the blend-shape setter. `_update_instance` reads the cached boolean instead of reading an environment variable for every geometry. The rare eager blend-shape entry also refreshes the control to preserve its semantics; this is not a claim that no environment read occurs anywhere. Optional `GODOT_NG_TRACE_PAIR_RECORD_MODE=1` acknowledges only startup/mode changes; per-record trace remains separately default off.

Build exits 0 in 39.77 s. **Current local experimental binary SHA256 `98f26582bfb88412c15799ba7ff7e45906bdc72b96f812393b938ef8a89826a1`** supersedes 054530 locally. The changed boundary control is verified by another candidate-transition fixture, not assumed from the requested environment: `bounded-control/` passes 6,123 per-invocation checks and all 36 image/count comparisons. Engine lock/templates/installed editor remain unchanged.

The existing transform replay fixture adds a pair-record mode, with real-game transform/visibility events recorded over 128 driving steps and replayed identically in eight ABBA/BAAB blocks. Night/blue lighting is selected deliberately to exercise nonempty object/light associations; prior selected-object daylight traces were largely empty. Each block has a complete untimed 128-frame replay plus reset/warmup before 128 timed frames. Child/material clocks are held and occlusion disabled in **both** modes to isolate asynchronous history. This is a controlled renderer-motion measurement, not continuous live-game performance.

The first attempt lost window focus at block 4/frame 0 and exited 1. It is rejected in `rejected-timing-focus`, with its four images/log and original fixture hashes retained. No timing CSV had yet been written, so no frame-time conclusion can be recovered from that attempt. On the user's explicit “gör igen”, the fixture was improved to grab focus **before each untimed warmup**, preserve samples/metadata after completed blocks, and save failure status/partial samples on a later focus loss. A focus loss inside measurement still rejects the entire attempt; no frames are dropped to improve a result. The auditor rejects incomplete checkpoint status.

The requested rerun in `timing/` exits 0, `status=complete`, 1,024/1,024 focused samples. Eight screenshots are pixel-identical and every replay frame has matching event count, actor/camera, visible/shadow draws and primitives across modes. There are 95,319 recorded scene nodes, 53,655 events and 17.419 m driving advance. Native mode acknowledgements verify all eight selected modes before measurement; no mode-change output, per-record trace or snapshot allocation occurs inside a timed interval. CSV/checkpoints and screenshots are written outside those intervals. Raw source snapshots/checksums are retained.

Block frame medians (ms): 73.2965 / 73.175 / 74.4235 / 78.258 / 74.398 / 61.6575 / 60.1595 / 59.3575. Predeclared on-minus-off pairs: −0.1215 / −3.8345 / +12.7405 / −0.8020 ms. Three pairs favor reuse, one strongly opposes it. Baseline drift is substantial; CPU setup, render CPU and GPU medians also shift. CPU setup medians: 19.4985 / 18.427 / 19.215 / 20.9105 / 18.9455 / 15.1815 / 15.159 / 14.5605 ms. Cause of that variation was not independently sampled in this attempt; do not call it thermal throttling, host load or a renderer effect without evidence.

**Decision: no stable frame-time benefit established, no activation.** The functional/native bookkeeping evidence remains, but this run does not support a fixed percentage speedup, a city-wide FPS claim or Windows/RTX4060 acceptance. Do not repeat this unchanged measurement seeking favorable values; a further timing attempt requires a new controlled hypothesis or independent host-state attribution. No commit/push/release or engine installation.
