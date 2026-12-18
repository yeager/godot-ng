# Rejected current-world transform uniform cache

The 15 December 2026 experiment is withdrawn from the active renderer. It cached exact float[16] WORLD_TRANSFORM values within a render list, keyed by shader data/version RID/variant/full specialization. It left previous-frame transforms and instance buffers alone. The final prototype reused an already serialized payload for the same glUniformMatrix4fv call on a miss.

Two implementations each passed20cityimages/15exact comparisons. Native opaque matrix requests dropped only7–10% (near14,980→13,522), without changing draw count/geometry. Final focused1,024sample balanced timing had on-minus-off medians−0.7415/+2.1245/−1.3860/+0.5340ms, two faster/two slower. No stable accepted benefit; do not repeat the unchanged protocol seeking a favorable result.

Only this isolated patch was reversed. Renderer bytes match the pre-experiment source. Restored52.53sbuild exits0 and returns exactly the previous binary SHA256 bd7c06593fc8611c281e7217e4424230854450be90ef3357a01b699c564e1c30. No transform-cache flag or per-draw overhead remains. All previous unrelated local renderer work is retained; installed pinned engine/templates/defaults/publication unchanged.

Game evidence `docs/test-reviews/transform-uniforms-20261215/` retains both exact patches/build identities,48images, raw native counters/timing CSV and auditors. Current diagnostic city fixture rejects the retired option rather than silently testing another cache. Broader dynamic/motion/Windows acceptance was not pursued for this rejected candidate. Reconsider only for a materially different workload or a newly justified implementation, not as a routine next gate.
