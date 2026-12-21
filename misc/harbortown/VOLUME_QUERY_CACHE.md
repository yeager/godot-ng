# Nearby geometry queries on AMD Linux

Moving vehicle parts often query the same lights. The candidate caches up to 32
volume leaves per scenario in BVH traversal order, expanding the query box by
two world units per side. Fully enclosed requests recheck the original indexed
bounds, including motion quantization, before ordinary pair filtering. A full
list with another hit, or an enclosure failure, falls back to the original
query. Volume insertion, movement, removal and tree reordering invalidate the
cache. Keep this invalidation rule for future changes to the volume index.

## Local driving results

A and B were local Linux editor builds from Godot NG `26443087b`, with only B
using the cache. Both used the same archived game `802f98f4`, Ryzen 9 9950X3D
96 MiB L3 cluster (CPUs 0–7 and 16–23), integrated AMD graphics, Mesa 26.2.4,
X11 OpenGL Compatibility under Weston, 960 × 600, separate render thread,
VSync off and fresh XDG profiles. Each row represents four runs. Positive
paired differences mean less wall time with the cache.

| Drive | Frames per run | A1 / B1 / B2 / A2 median ms | Paired median savings ms |
| --- | ---: | --- | --- |
| Bakery, evening rain | 120 | 12.35 / 11.92 / 12.01 / 12.34 | 0.30 / 0.41 |
| Bakery, evening rain | 600 | 12.81 / 12.40 / 12.41 / 13.33 | 0.33 / 0.80 |
| Station, dry midnight | 180 | 10.33 / 10.06 / 9.72 / 10.11 | 0.23 / 0.49 |

All 3,600 frames retained focus. Positions, traffic checksums, draw calls,
primitives and endpoint images matched within each series. The 10-second
kernel CPU pressure average was zero in both short series. Background work
raised it to 0.49% during the last long control. Treat that pair cautiously.
A separate unrestricted-affinity series overlapped other builds and was
discarded. The local evidence supports a typical saving of a few tenths of a
millisecond. Both variants still had frames longer than 62 ms. No package,
other platform or general performance claim follows.

With the matching editor on PATH as `godot`, run from the imported game
checkout. Use fresh absolute XDG data, config and cache paths per process.
Set OUT to a separate absolute output directory for each run.

```sh
taskset -c 0-7,16-23 godot --display-driver x11 --rendering-method gl_compatibility \
  --rendering-driver opengl3 --fixed-fps 60 --script res://tools/station_frame_times.gd -- \
  --bakery --drive --frames=120 --performance-settings --view-100 --scale-3d-75 \
  --short-sun-shadows --no-adaptive-graphics --warm-equipment --no-radio --require-focus \
  --csv="$OUT/frames.csv" --image="$OUT/end.png"
```

For long Bakery use 600 frames. For Station replace `--bakery` with
`--dry-night` and use `--frames=180 --view-130` in place of the corresponding
Bakery options.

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
