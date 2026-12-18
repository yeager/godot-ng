# Stable equal-depth alpha ordering candidate

`candidate.patch` is an independent 61-line, two-file GLES3 candidate. It applied cleanly to the current local godot-ng fork without applying the shadow multi-draw experiment and is now present in that worktree, off by default. Reverse apply-check passes. The fork combination has not yet been rebuilt, installed or published. The cache runtime includes the candidate, gated by `HARBORTOWN_ALPHA_STABLE_TIES=1` (default off).

The existing transparent comparator orders by material priority and camera depth but has no tie breaker when both values are exactly equal. Changes to unrelated culled geometry can then reorder coplanar transparent surfaces. The candidate retains priority and depth precedence, resolving exact ties with existing shader/material/geometry/surface keys, then a renderer-local monotonically increasing geometry-instance ID and full surface index. It does not use heap addresses or approximate depth equality. A freed/reallocated geometry instance receives a new ID. Geometry creation is serialized through the renderer's existing instance allocation path; the ID is not a new game object identifier.

## Actual game reproduction, 2026-12-13

A frozen 960×600 city view follows the fire engine on the curved avenue. A diagnostic disables only models which cannot enter the camera frustum directly or through an infinite directional-shadow extrusion. Hidden models keep their logical traffic actors; both main and independent avenue registries remain simulated. At one pose nine off-view models are selected. Hiding them individually leaves the image unchanged; hiding them together changes nine pixels in a visible SUV window (20 RGB channels, maximum 5).

Disabling all positional lights does not remove the discrepancy (19 channels), and disabling shadows as well does not remove it (29 channels). This rejects the initial light-selection/shadow-projection explanations for this reproduction.

The **same binary** with the candidate enabled gives exact paired images for all three configurations, including restoration. Setting the switch back to `0` reproduces 20/19/29 changed channels. Both controls completed with clean exit, full focus and restored model visibility. A subsequent clean member-layout rebuild also passed three 8-block staged comparisons using the actual repository visibility helper: all 24 captures match their view's reference exactly. Four subsequent 480-frame normal simulations match recorded player/camera/both-traffic/wheel state, native geometry/draw counts and final RGBA.

This is evidence for the reported tied-alpha instability, not an explanation for all earlier blue-surface artifacts. The initial paired images use the old renderer's arbitrary tie order as a reference only; material authors should continue to use explicit render priority when an ordering is required.

The visibility experiment reduced scene preparation by about 2 ms in staged motion; sequential full-drive wall times drifted from 30.2 to 38.5 ms, so no robust FPS gain is established. This alpha patch is a correctness prerequisite for exact comparisons, not itself an FPS optimization.

## Remaining gates

The isolated fixture now passes those shared-mesh/material, multi-surface, deletion/recreation and unequal-depth/priority checks (22 stages per off/on run). Run `probe.gd` graphically with fresh profiles and each flag value, then run `python3 verify.py --help` for comparison arguments. Enabled images stay exact under clutter hiding/restoration; disabled controls reproduce 172,800 changed channels in affected stages. Primary depth/priority controls and primitive counts match across the switch. This is verified on the local OpenGL backend; the negative control may differ on other drivers. Review close vehicle glass day/night and other supported GL platforms. Preserve the tie-only scope. Forward+/Mobile sorting is outside this patch. No upstream PR is intended.

Full logs/images/scripts stay in the local owned `pairedmodels/` cache: `traffic-shadow-frustum-ablation-20261213-*`, `traffic-shadow-frustum-shadow-isolation-20261213-*`, `traffic-alpha-stable-isolation-20261213-*`, `traffic-alpha-unstable-control-20261213-*`, `traffic-visibility-helper-staged-20261213-*`, `traffic-visibility-drive-20261213-*`. Both build logs and pre-candidate source backups are retained there. The game's review records the timing limitations and next measurement gate.

Reversed interleaved live-driving controls subsequently show 7.8–11.6% local median frame reductions for the visibility diagnostic, with matching state and quality-replay checkpoints. That gain belongs to model preparation pruning, not this tie-only correctness patch. Whole-city and Windows performance remain unverified.
