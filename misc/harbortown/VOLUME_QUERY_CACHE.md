# Nearby geometry queries on AMD Linux

Moving vehicle parts often query the same lights. The candidate caches up to 32
volume leaves per scenario in BVH traversal order, expanding the query box by
two world units per side. Fully enclosed requests recheck the original indexed
bounds, including motion quantization, before ordinary pair filtering. A full
list with another hit, or an enclosure failure, falls back to the original
query. Volume insertion, movement, removal and tree reordering invalidate the
cache. Keep this invalidation rule for future changes to the volume index.

## Measurements

Measurements with Harbortown Rollabout as the workload are in that project's [engine measurements](https://github.com/yeager/harbortownrollabout/blob/main/docs/engine/measurements.md#volume-query-cache). In short: paired AMD Linux drives saved a few tenths of a millisecond per frame.

## Correctness checks

A separate diagnostic build compared the ordered leaf identities with an
uncached query. A Bakery sample of 1,100,000 requests included 1,029,443 cache
hits, 250 fallbacks and 3,722,946 matching leaf results. The 80-phase light
and mesh lifetime test produced identical images. A second probe moved 1,025
meshes and varied lights from 0 to 64, crossing the 32-entry limit in both
directions. All 468 images matched across three OpenGL light configurations.
With a scene limit of 96 lights all expected colors appeared. With the
default 32-light limit, some overloaded states were dark in both builds.
The diagnostic confirmed 12,300 fallbacks by 150,000 queries in each dense
test. Crowded scenes can pay for two traversals. Dense-scene performance
remains unmeasured.
