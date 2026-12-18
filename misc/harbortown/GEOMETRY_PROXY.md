# Conservative geometry BVH proxy prototype — 15 December 2026

Experimental native binary SHA256 `115d10a9c53a92c8144a2754c6ffd5c2414d5783008a1b68681707448ff1d9ae`. Installed engine, templates and game defaults are unchanged. This is a compatibility gate, not a frame-rate result.

## Implementation

`DynamicBVH::update_conservative` retains an expanded broad-phase volume while preserving a separate legacy quantized query volume. AABB, convex and ray leaf callbacks filter through that query volume with the existing predicates. Ordinary updates restore ordinary bounds and free the optional volume; deletion also frees it. True scene bounds, geometry, LOD and pairing narrow phase remain current. Only plain rendering meshes without skeleton/deformation use the prototype. The extra node pointer affects the shared BVH structure. Source search finds Godot Physics soft-body node/face trees as its other consumer; ordinary rigid-body broadphase tests do not cover that path. Soft-body regression remains open.

`GODOT_NG_GEOMETRY_PROXY_MARGIN` defaults to zero; finite values are clamped to 0–2 metres. `GODOT_NG_PROXY_RUNTIME_CONTROL=1` enables polling for diagnostic switches. Dirty-profile counters separately report geometry updates/changes and proxy calls/retention. Profiling timers are intrusive and unsuitable for claiming frame-time savings.

## Verified local gate

The retained wide-motion run exited 0 without script errors. Six states cover movement, custom bounds/visibility margin, replacement mesh, mirrored nonuniform scale, teleport and moved lights. Each state uses off/on/on/off, with a 0.37 m out-and-back prime. Twenty-four 640×480 images yield eighteen pixel-identical comparisons, with identical visible/shadow draw counts. Eight query result sets match: AABB, outside AABB, ray, outside ray, convex, frustum, diagonal ray and reverse ray. The fixture checks positive and negative query controls.

The 457-row trace has zero dropped events. Disabled startup cases record 168 geometry updates and 156 changes. Enabled cases record 192 updates, 42 changes and 150 retained calls. Different startup cases prevent treating these counts as matched savings. The enabled path is exercised, including actual reinsertion. A representative teleport image was visually inspected.

The initial full build exited 0. The counter build printed completion but its launcher exited 143; an incremental SCons verification subsequently exited 0 and found the binary up to date. Preserve that distinction. Earlier 0.07 m priming probes were superseded by this stronger 0.37 m gate and are not the primary acceptance evidence.

## Remaining acceptance

Full-city moving and held day/night image checks, matched moving workloads, unprofiled focused timing, shared BVH/physics regression and Windows RTX 4060 acceptance remain. No default activation, engine installation, commit, push or release. No general FPS gain is established.

Raw images, metadata, trace, log and auditor output are retained in `wide-motion/`. Fixture/auditor snapshots and the cumulative working engine diff are adjacent. The diff includes earlier instrumentation and is provenance, not an isolated upstream-ready patch.

## Full-city held driving gate

A fresh isolated-data graphical run with the same `115d10a9...` native binary exited 0 without errors. `tools/object_uniform_drive_route.gd --geometry-proxy-pass` uses the real game process for twenty 1/60-second driving steps before each pose, four day and four night poses, then held off/on/on/off captures. Actor transforms move 2.474–2.778 m per pose, speed 7.803–8.333 m/s. Each block primes the actor 0.37 m out and back, restoring its exact transform; the camera remains fixed. Both uniform caches are off. Proxy diagnostic runtime polling is enabled with margin 0/0.5 m.

All 32 images are 960×600. All 24 comparisons are pixel-identical, with exact actor/camera/visible/shadow counts within each pose. The last enabled night image was visually inspected. This checks rendering after real driving advances, not continuous wall-time gameplay or FPS. No native dirty counters were collected in this run; matched moving reinsertion counts and focused unprofiled timing are the next independent gate. Raw evidence and exact fixture/auditor snapshots are in `city-driving/`.

## Matched continuous driving counters

Both accepted processes exit 0 without errors and contain 256 focused fixed-step frames. All serialized position/speed/camera/visible/shadow/primitive values match per frame, as do instance/AABB/dependency/mesh/plain-mesh/light/geometry-update counts. Each profile has exactly 256 assigned flushes, zero unmatched rows and zero dropped events. Both uniform caches and proxy runtime polling are off; startup margin is 0 versus 0.5 m. The existing deterministic driving fixture freezes child/shader clocks and advances the normal game process 1/60 s per rendered frame.

Across the matched 2,194,268 geometry-update calls, actual BVH changes drop from 1,242,579 to 209,029: 83.18% fewer reinsertions. Enabled plain-mesh proxy calls total 2,165,336, with 1,960,320 retained calls. Retention includes legacy approximate no-ops; it is not itself the saved-reinsertion count. Actor distance and all 256 workloads match; see `continuous-counts/comparison.json`.

Instrumented median BVH spans are 5.0185 ms off / 1.646 ms on, queue 11.848 / 7.7395 ms and render setup 12.2695 / 8.133 ms. These are sequential, heavily instrumented runs under variable host pressure, not an unprofiled FPS result. Candidate host IO full pressure was about 49% over sixty seconds at one observation, with memory pressure too. Do not equate timer differences or the 83% counter reduction with a portable frame-rate gain.

The initial off process loses focus at frame 82 and the first on process at frame 68, both exit 1 and have no accepted sample CSV. They are retained under `rejected/`; no partial result is promoted. The successful baseline retry moves the window under the pointer before grabbing focus. A concurrent headless physics test during the first on attempt is a possible focus interferer, not proven cause. The successful on retry ran without another task-owned Godot process. Focus guards remain enabled.

## Shared soft-body BVH smoke and pre-existing transform issue

Source search identifies the Godot Physics soft-body node/face trees as the other DynamicBVH consumer. A four-allocation-cycle tetrahedron probe with three point-movement states passes in both installed `a1e61e917` and experimental `115d10a9...` engines: 48 exact point-position checks and 24 positive/negative face rays. Moving pinned points keeps the collision object's transform identity while updating the underlying trees. The first face ray initializes the face BVH; later physics steps update it. Both engines exit 0 without errors. This is a scoped lifecycle/update/query smoke, not exhaustive soft-body physics acceptance.

A separate transform-based control consistently fails in both engines at cycle 0, phase 1: the point positions and bounds move, but the world-space face ray returns empty. The tetrahedron transform fixture and stock/prototype exit-1 logs are preserved under `rejected/`; the earlier flat-plane attempt also failed and leaked its RID after an assertion timeout. This existing transform/ray issue is not repaired or attributed to the rendering proxy. Keep it as a separate regression task rather than weakening that test's expected hit.

The general rigid-body smoke separately passes four reuse cycles, 64 boxes and three movement states (1,536 positive/negative rays plus four removal checks), but rigid bodies do not use this DynamicBVH class. All evidence is in `physics-smoke/`. No task-owned Godot processes remain running.

## First unprofiled startup-only driving timing

Four independent startup processes in off/on/on/off order, margin 0/0.5/0.5/0 m, all exit 0. The runner removes inherited `GODOT_NG_*` diagnostic flags before explicitly setting the margin and disabling both uniform caches. No detailed queue/cull/inventory traces or runtime proxy polling are enabled. All four sets of 256 focused frames have exact serialized position/speed/camera/visible/shadow/primitive workload equality. Each drives 35.1968 m. Engine binary remains `115d10a9...`.

| Block | Proxy | Median frame ms | p95 ms | Median game-process ms | Median render setup ms |
| --- | --- | ---: | ---: | ---: | ---: |
| 0 | Off | 47.4515 | 55.104 | 8.877 | 8.293 |
| 1 | On | 44.241 | 53.569 | 8.712 | 5.312 |
| 2 | On | 59.072 | 82.376 | 11.425 | 7.234 |
| 3 | Off | 76.5505 | 122.565 | 14.234 | 12.988 |

Paired on-minus-off medians are −3.2105 ms and −17.4785 ms (6.77% and 22.83% shorter). Both favor the prototype, but this is not a stable effect-size estimate. Later blocks slow substantially in game-process, render CPU and GPU as well; the baseline changes by over 60%. Host pressure snapshots vary and do not establish the cause. The first pair's render CPU/GPU medians remain around 25.5 ms while setup falls by about 3 ms, consistent with the earlier targeted work reduction, but not proof that all frame differences come from it. Do not advertise a portable 23% gain or claim RTX 4060 acceptance.

Final startup images differ by 399/456 pixels in the right-edge tree-shadow/detail region. Same-mode off/off differs by 309 pixels and on/on by 367 in the same region. This is consistent with the previously observed startup baseline variation, not pixel-exact startup fidelity or proof of its cause. Held same-process day/night gate remains pixel-identical. The block-2 final image was inspected.

The local controlled result is promising; overall frame times remain poor. Do not repeat this unchanged startup test to seek a favorable estimate. Next isolate host/startup variation with a matched within-process moving workload or another materially different controlled experiment, and validate real gameplay/Windows before default activation. No install, default change or publication. Raw samples, logs, images, host observations, exact fixture, runner, status and auditor are retained in `unprofiled-timing/`.
