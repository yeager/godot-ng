# Per-iteration local-light lookup experiment

This small follow-up to [stable local-light selection](LOCAL_LIGHT_SELECTION.md)
resolves each eligible light instance once per render-list iteration. Omni, Spot
and Area code then reads the same pass marker, base-light RID, shadow ID and GL
index from that instance. The pointer is local to the iteration; no cross-frame
cache is introduced. GPU budgets, relevance ordering and accumulation stay intact.

Both engines compared here already include the earlier selection correction.
Source-level lookup count is reduced, but the compiler may already combine some
inline reads. No FPS improvement is claimed.

The no-SDK/no-Vulkan Linux editor builds and the final SCons signature check is
up to date. Sixteen minimal scenarios (including Area and shadowed Omni/Spot)
pass strict positive/restoration controls: 84 exact restored images and five
restricted-light oracles. All 180 before/after-engine comparison images match
exactly. Six actual-city day/night/night-blue comparisons also match exactly.

Frame-time acceptance is rejected: the attempted process ABBA was deliberately
stopped after the first complete pair, following 8 and 2 measured major faults.
The original ABBA declaration is retained as incomplete, not relabelled as a
passing comparison. Process read_bytes did not increase in the first faulted
interval; the cause remains unproven. Optional per-thread diagnostics are now available in the game-side sampler, off
by default. A separate six-case run attributes all three major faults in one
measured night interval to the named gdrv0/gl0 workers rather than the main
thread, using conservatively contained counter-read windows. This identifies
threads, not a faulting address, stack trace or disk/JIT/GPU-memory cause. Kernel
settings were not changed.

After binary SHA256:
`6db5db84447d0e2db210612ad40733a39b2919c12847af0a85daf7a259456591`.
The prior selection-candidate binary `cb5f1ae6...` remains immutable in the local
matched-build cache. Older candidate-engine.json is historical; the working
bin/ path has now been rebuilt. Neither binary has been installed into the game.

The game-side review is docs/test-reviews/light-instance-lookup-20261216/README.md.
Normal gameplay, accepted timing and SDK/Vulkan/platform gates remain open.
No external issue/PR, commit, push, release, engine pin or application-default change.

## Follow-up with bounded observed-quiet warmup

A complete matched ABBA now has 3,072 focused frames and zero precise timed
major-fault deltas. All 24 within-case, 12 repeated same-engine and 24
cross-engine image comparisons are exact. Four view comparisons pass every
unchanged host-pressure gate. Their mean frame-time changes are +0.045%,
+0.383%, +0.145% and +0.112%; several pair directions disagree. There is **no
demonstrated FPS benefit** from this lookup change. Do not activate it as a
performance improvement on this evidence.

Two blue-light view comparisons are excluded because three intervals exceed
the host I/O stall gate (14.96%, 1.73%, 21.74%), despite process read_bytes delta
zero. They do not rescue the performance claim. The optional Linux diagnostic
waits for three seconds of observed major-fault/named shader-worker CPU quiet,
with a 45-second bound and one-second maximum observation gap. It adds no
reads inside timed frames. Unknown workers/GPU/JIT completion are not proven;
zero faults in this run do not establish warmup as their sole cause.

Game review: docs/test-reviews/render-warmup-20261216/README.md. This compares
the prior correctness candidate with the lookup candidate, not the original
unfixed engine with the selection fix. The original fix's adoption gates,
normal driving, SDK/Vulkan/platform work and Windows/RTX4060 remain open.
Installed engine and game pin unchanged; no commit, push or release.
