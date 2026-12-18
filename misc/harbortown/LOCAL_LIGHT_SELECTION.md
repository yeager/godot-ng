# Stable bounded local-light selection (experimental)

Base: a1e61e9170, pinned game engine. Branch codex/stable-local-light-selection.

The game supplies a lossless minimal regression: one box, 64 overlapping Omni lights,
32 renderable / 32 per-object budget. Four layer0→1 restorations change all97,344
object pixels, max20/15/5/20 even with unique energy scores. Sixteen lights are stable.
The harbor's restored-image drift disappears when local lamp energies are zeroed.
This does not prove that every reported graphical artifact has the same cause.

Candidate changes:
- GLES3 examines all visible candidates and retains nearest K with a bounded max heap.
  Existing arrays and upload budgets are retained; equal distances use light RID.
- Per-object pairing retains all intersecting eligible candidates ordered by relevance,
  rather than the first global-budget entries in traversal order. Equal scores use RID.
  GLES3 applies the GPU per-object limit only after filtering for the frame's uploaded
  lights. This prevents a top-ranked but globally rejected set from producing darkness.
  Candidate storage is proportional to overlaps; CPU/memory costs need measurement.
- Selected per-object sets are sorted before pairing to stabilize accumulation order.
- Only lights actually uploaded receive a current-frame render-pass marker; rejected
  candidates must not expose stale GL indices.

No new user setting, no budget increase, no installation or game engine-pin change.
No external PR, issue, release, commit or push. Existing dirty engine checkout untouched.

Initial build: Linux editor, Compatibility experiment, vulkan=no, debug_symbols=no,
lto=none, -j2. It is not a matched replacement desktop engine distribution and does
not establish performance or Vulkan/DLSS compatibility. Fresh dedicated SCons4.8.1
venv was needed because the former build venv launcher remains but its module is gone.

Required gates before adoption: compile; rerun SCons after completion to verify final
source signatures; minimal16/64 equal and unique scores, mesh and light restoration;
stronger Spot/Area, fading, shadowed, masked and moving-light controls; real harbor
lossless restoration; representative day/night gameplay; controlled CPU/GPU timing;
full desktop build and platform/template tests. Until then this is unverified.

The same pinned-engine regression is reproduced with64Spot lights. Independent image
gates reject all-black false positives and require exact restoration.16Omni control
passes and64unique Omni correctly fails the strict gate before the engine change.

Candidate design was revised before relevantC++compilation: returning an unbounded
GLES3 pairing count keeps the relevance-sorted overlap list, while the actual
max_lights_per_object limit is enforced after checking uploaded current-frame lights.
This prevents disjoint local/global choices from producing a stable black object.
All-frame GPU budgets remain unchanged; CPU candidate storage/selection is not bounded
by those budgets and requires separate performance validation.

StockSpot16mesh controls exact; reverse visibility has2pixels/delta1 (strict gate
rejects). Stock64Spotunique reproduces. Oracle64Omni nodes/32visible is exact across
five restorations with a positive light signal; compare candidate64 against that
reference, not just against a potentially stable black frame.

Early syntax checks pass for both modifiedC++translation units using compiler flags
observed from this in-flight build. GLES3's first early check lacked the not-yet-built
LTC generated header; the repository generator produced that header in a separate
cache include tree and the recheck passed. Main build outputs were untouched. These
checks do not replace the authoritative final SCons build and runtime gates.

Game tool tools/run_local_light_matrix.py prepares isolated640×480 projects with
32/32 and4/2 GPU budgets, Omni/Spot controls, equal/unique scores and nearest-light
oracles. It refuses to overwrite output, fingerprints the binary and fixture and
uses fresh scenario user data. --require-stable demands exact restored images and
exact oracle matching, with a positive-light gate. Runtime matrix awaits the binary.

Camera-pass correction: upload eligibility uses get_scene_pass(), not rasterizer
frame number, to prevent another viewport's uploaded GL indices remaining eligible
in the same frame. The first main-build GLES3 object predates this correction and
is not final. The syntax recheck passes; rerunning SCons after the whole build is
MANDATORY to compile the final source before runtime tests.

The matrix now has11cases, including a shared-world secondary camera and its
front-light-only oracle. Both root-view images must remain exact when the secondary
viewport is enabled/disabled. The installed engine's full multi-view case is
rejected for absent measurable positive light; the restricted oracle is lit/exact.
These are controls, not evidence that the candidate works.

## Local runtime results (candidate remains uninstalled)

Full no-Vulkan link initially failed due to NGX static archive ordering: stub symbols
were in libdrivers, but their callers were in the later libservers archive. Building
NGX into libservers through servers/SCsub fixes extraction without changing the SDK
validation/implementation. Successful incremental link49s; finalSCons up-to-date.
SDK-enabled Vulkan and other-platform build validation is still required.

BinarySHA256cb5f1ae6bb22db358d54ceddeeb1ca46d335cbc4a012bb7d04d8f9441fd4d72c.
All11minimalcases pass:59exact restored/control images and4exact restricted-light
oracles, positive-light gates included. Shared-world second camera included.

Fullcitynight44states/176counters exits0:24/24losslessoriginal/restored controls
exact,43post-refreshlights equal,19,498draws/2,524,278primitives unchanged. Final
workboat/quay image inspected. Initial lighting differs from the original
traversal-dependent engine; old/candidate image equivalence is not claimed.
Day also passes44states/176counters with24/24exactcontrols and unchanged19,779draws.
Existing blue-spill render checks pass for5playervehicles (15images/10litstates) and
4trafficresponders (12images/8litstates), with unchanged flash-bank/gain assertions.
Player receiver crop and traffic frame inspected. These are controlled poses/phases.
Movinglights/driving, timing and matchedVulkan/SDK/platformbuilds remain open.

## Additional SDK/Vulkan compile checks — 2026-12-16

[Targeted compilation evidence](ngx-vulkan-compile-20261216/README.md): SDK backend, five Vulkan/shared caller units and SDK-free stubs compile; relocatable SDK link resolves13NGXcalls. These do not replace full-engine link, Vulkan runtime, platform or performance gates. No installation.

## Full Linux SDK/Vulkan link and fallback — 2026-12-16

[Complete build and runtime evidence](ngx-vulkan-full-20261216/README.md): full current editor links; Compatibility and Vulkan non-RTX fallback checks pass18positive images/12exactcomparisons, Vulkan motion decoding and game settings. Current source includes the separate lookup candidate. This is not a full-city Vulkan, RTX, platform or FPS acceptance. No installation.

## Short SDK-enabled city driving — 2026-12-16

[Compatibility and Vulkan live-city smoke](full-sdk-city-20261216/README.md) passes eight six-second segments and 590 focused frames with the full SDK binary. Both actual drivers and unsupported-device capability metadata are verified. Eight final screenshots inspected. Extended gameplay, controlled timing/memory and platform acceptance remain open; no FPS gain or installation.
