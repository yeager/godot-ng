# Dirty queue subphases, 15 December 2026

Experimental local binary SHA256 `064cd81c5280100c6747b2837c2bc610cb8980110949b1219998e3f65bd0e361`, successful41.71sbuild. Adds nested CPU-side spans to the existing default-off observer: local AABB refresh, full `_update_instance`, existing-index BVH update/bounds storage, and `PairInstances::pair`. BVH/pair spans are nested within update_instance, not additive to it. Extra clock reads/counter access add observer overhead; no uninstrumented timing or FPS claim.

Current-row pointer is saved/restored across nested queue invocations. Existing queue/geometry/lighting/dependency/pairing algorithms are unchanged. Capture is gated to stop before scene cleanup. Three dynamic standalone off/on observer image pairs are pixel-identical, both exits0 without ERROR;24rows/drop0. Every row passes aabb+update_instance≤queue and bvh+pair≤update_instance nesting bounds. Full-city attribution is collecting.

Source review: PairInstances::pair currently allocates a new pair record per overlap then frees prior records, including kept relationships. If pairing proves costly, consider recycling those records while preserving both endpoint list ordering and pair/unpair callback order. Simply keeping old lists in old order can change later removal order and unordered light-list behavior. Keep the actual BVH query/filtering/invalidation; stale overlap caching is not established by this study. No implementation or performance claim for record recycling yet.

## Accepted subphase attribution

Fresh full-city controlled driving exits0 without ERROR/SCRIPT ERROR.256focused frames/256joined batches, no drops/unmatched rows. Every actor/speed/camera/draw/primitive sample matches the prior startup driving baseline. All nested timing bounds pass. Both uniform caches disabled.

Per-frame medians: queue15.894ms, resources0.442ms, local AABB1.179ms, full update_instance13.527ms, existing BVH update/bounds storage6.246ms, spatial pairing1.253ms. Setup16.5595ms. Counts exactly match the coarse study:8,494instances/AABB,8,378plain meshes, median0dependency updates. Fine per-instance clocks add substantial overhead (coarse earlier queue9.156ms under different host conditions); these nested instrumented medians are attribution, not sum-ready independent phases, uninstrumented savings or an FPS regression.

The BVH update is the larger measured subphase. Source `DynamicBVH::update` removes/reinserts leaves when a changed volume is not approximately equal; current per-instance quantization still changes frequently for tiny moving detail meshes. Next investigate a conservative enlarged proxy retained while it contains the true current world bounds. Actual instance AABBs and narrow-phase volume tests must stay current. Review all BVH query consumers, visibility/shadows/pairing and invalidation before implementing; extra broad-phase candidates can affect ordering and cost. A fixed small margin is a prototype hypothesis, not a proven optimization. Pair-record recycling is lower priority given this attribution.

No new optimization/default activation/install/commit/push/release in this study. Larger game/Windows performance goal remains active.
