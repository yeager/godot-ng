# Opaque render-list inventory, 15 December 2026

## Scope and identity

Local experimental Godot NG binary SHA256 `e62bae72dc40e1a9b9bf58a21646e435094c342c9ec2e114c8aaf4938625748b`, Linux AMD Renoir, Compatibility renderer. Installed pinned engine, templates and game defaults remain unchanged. The retained renderer diff includes earlier local work; it is a provenance snapshot, not an isolated patch ready for publication.

The opt-in native observer writes one opaque color render list after `GODOT_NG_OPAQUE_PROFILE_READY=1`, to a fresh absolute `GODOT_NG_OPAQUE_PROFILE_PATH`. It does not change rendering. It captures list entries before per-light passes/readiness skips: these are not actual GL draw counts. File I/O is inside that frame; this run deliberately records no frame-time samples.

## Verified evidence

Inventory-only city fixture exited 0 without ERROR/SCRIPT ERROR. Metadata records the frozen near-yard camera and original city state. `inventory.png` was inspected: original police-yard vehicles, glazing, facade and surroundings are present. This image is contextual evidence, not a paired fidelity test. Separate three-cube smoke exited 0: three entries, two keys and one adjacent repeated pair, as expected.

The city list contains 15,046 surface entries. Strict no-object-specific-state tier: 4,387 candidates, 3,901 keys, at most 486 entry reductions. Allowing local lights only when their exact ordered omni/spot/area signatures match: 14,825 candidates, 13,613 keys, at most 1,212 global or **1,139 contiguous** entry reductions (391 runs, longest 32). Contiguous accounting preserves list order.

Keys retain mesh/material/shader identity, source surface, exact native LOD, primitive, surface/instance/base flags, mirror, layers, depth layer, projector and soft-shadow flags. Blocker flags exclude non-mesh, deformation, instance uniforms, additive positional passes, probes, lightmaps, decals, fades, preexisting instancing and alpha/screen/depth/normal reads. Other shader/input-layout/transform semantics still need review before any batching implementation. These counts are upper bounds, not proven batches or FPS gains.

`key-barriers.json` removes required fields only as an offline hypothesis: removing geometry/surface/LOD identity leaves 3,078 keys; removing material identity leaves 12,719. Neither establishes compatible geometry/materials. Do not use these numbers as achievable draw savings.

## Reproduction

From the authoritative game worktree, use the experimental binary above, a fresh XDG_DATA_HOME under the local test cache, and a fresh output directory:

```
GODOT_NG_OPAQUE_PROFILE_PATH=/tmp/FRESH/inventory.csv godot-experimental --path . --script res://tools/police_display_profile.gd -- --stockholm-pass --near-guard-pass --opaque-inventory-only --output-dir=/tmp/FRESH
python3 tools/analyze_opaque_inventory.py /tmp/FRESH/inventory.csv --output /tmp/FRESH/audit.json
```

Unset inherited `GODOT_NG_OPAQUE_PROFILE_READY` before starting. The standalone fixture is `tools/opaque_inventory_smoke.gd`. Analyzer uses exclusive output creation. CSV resource IDs are local to the capture, not stable asset identifiers.

## Rejected attempts and next work

The first b086c1f... capture produced boolean `%d` formatting errors: rejected. Numeric casts corrected this; corrected short capture passed. A later extended-schema timing run lost focus and exited 1: rejected as performance evidence. The separate inventory-only path avoids collecting invalid timing evidence and completed cleanly. No failed run is promoted to a performance pass.

Most exact keys are unique. Review native submission/uniform cost and instance-transform/custom-shader semantics before implementing a batching prototype. Preserve exact per-source LOD, lighting and visibility; earlier geometry merge/LOD sweeps are not validated replacements. Windows RTX 4060 acceptance and normal-driving performance remain open. No release, push or installed-engine change.
