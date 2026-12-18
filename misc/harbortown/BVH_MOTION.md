# Contained motion in DynamicBVH

Local trial on top of the cached directional visibility check. When a changed
leaf remains inside its parent, write the new volume in place and refit the
ancestors up to the first unchanged union. A single root leaf and a move
outside the parent retain the previous remove and reinsert path. No expansion
of query volumes or change to the approximate no-op comparison.

Run each script with a fresh blank project, X11 Compatibility, VSync off,
fixed 60 and separate user data. Tests used local Linux editor builds on
Renoir. Copy the script to the project root and use --script res://bvh_motion.gd
or --script res://bvh_setup.gd.

- bvh_motion.gd moves 256 boxes through 48 poses including teleports and
  visibility changes. Each pose has 32 spatial queries. Flush transforms
  before checking the renderer. Quantized bounds may return extra objects.
  Reject missed real overlaps, duplicate hits or hidden objects. Both builds
  gave 17071 hits with sorted per-query digest 2200259879.
- bvh_setup.gd alternates positions of 4096 boxes inside larger neighbours.
  Time transform submission plus the query that flushes pending updates.
  After ten warmups, 100 samples per run gave the following microseconds.

| Build in run order | Median | p95 |
| --- | ---: | ---: |
| Control A | 4299 | 5179 |
| Refit B | 1359.5 | 2475 |
| Refit C | 1304.5 | 1864 |
| Control D | 4383.5 | 5705 |

This workload favours contained moves. Tree topology and traversal order
can differ. Check other DynamicBVH consumers including editor picking and
soft bodies before promotion. No engine pin change.

## Sunset display drive

Four partially seeded 240-frame runs in control, refit, refit, control order,
100 m range, half resolution, near sun shadows, no adaptation. Both pairs
matched route checksums, visible and shadow draws and primitive counts
frame by frame. All four final PNGs had identical SHA-256.

| Paired median saving, ms | A vs B | D vs C |
| --- | ---: | ---: |
| Frame | 7.432 | 2.349 |
| Render span | 5.335 | 2.123 |
| CPU setup | 3.958 | 2.007 |
| Game update | 0.760 | 0.079 |

Intervals over the 30 FPS budget fell from 225 to 116 and 171 to 122.
B had a 418.5 ms hitch on frame five. C had no comparable stall.
Host I/O pressure varied widely. Do not extrapolate to Windows or claim
that this eliminates long frames.

## Cache follow-up

The original seed contained only 383 specializations in 58 files. Both refit
runs finished with 429 in 66 files. Four cache file mtimes coincided with
frame five of B (418.478 ms total, 406.955 ms render span, 5.423 ms setup).
The cache writer runs asynchronously. These timestamps cannot identify the
compilation frame or establish causality.

Repeated the display route in refit then control order using copies of B's
completed profile cache, with draw/update scheduler counters and external
thread sampling enabled for both. The cache inventory checker matched all
429 entries in both runs. No final cache mtime fell in the measured route.
Frame five took 32.007 ms refit versus 31.673 ms control. Maximum intervals
were 51.4 and 51.1 ms. The refit median paired saving was 2.943 ms overall
and 2.135 ms in CPU setup across 240 matched frames. This does not rule
out future stalls.

## Selection and deformation coverage

Run `python3 misc/harbortown/compare_bvh.py BASELINE TRIAL` from the fork
on Linux with X11. Each binary and scenario gets an isolated temporary
project and user profile. The runner compares the full result lines and
fails on engine errors or divergent signatures.

Both local builds matched in two passes. The motion test now also sends
six bounding planes through the convex query and alternates vertical and
oblique ray segments. All 1536 convex queries gave the same 17071 hits
and digest as the box queries. The 1536 ray queries gave 3072 hits with
digest 1293960778. The tests validate membership independently against
exact boxes and sort broad-phase hits before hashing. They exercise the
query types used by the editor, not editor selection ordering or UI.

The GodotPhysics3D cloth probe pins four corners of an 81-point plane,
then queries three rays per physics tick across 90 ticks. Both builds
returned 270 hits, digest 2087044235 for height samples rounded to 1e-5,
and minimum centre height -0.62258523702621. No collision contacts with
other soft bodies or Jolt behaviour are covered by this test.

### Windows template comparison under Wine

Run with a graphical display and a disposable WINEPREFIX. Use an editor
matching the templates. The helper packs a temporary project and registers
the script as its main loop because release templates ignore script overrides.

```sh
export WINEPREFIX="$(mktemp -d)/prefix" WINEDLLOVERRIDES='mscoree,mshtml='
t="$HOME/.local/share/godot/export_templates/4.8.stable_harbortown1"
python3 misc/harbortown/compare_bvh.py --wine --packer godot-ng \
  "$t/windows_debug_x86_64.exe" "$t/windows_release_x86_64.exe"
```

Both pinned a1e61e917 templates matched all four digests above on Wine64
with Mesa Renoir. Only the Wine dispatcher queue error 0x80004001 is
allowed in Wine mode. Linux baseline and refit editors matched again.
This tests the Windows baseline only. Native Windows with the refit,
NVIDIA performance and macOS remain unverified.

## Moving fleet and subsequent spatial queries

The comparison script now includes bvh_fleet.gd. Run compare_bvh.py with
the two editors in both orders. This Linux test used rangecheck and refit
on X11 Compatibility. The earlier Wine run did not include this probe.

Sixteen groups of 128 parts travel in opposite directions on concentric
circles. After 20 warmups, measure 240 steps of submitting transforms and
flushing changes, followed by 64 box queries per step. Pose construction
and validation are outside both timers. At each step, one rotating query
is checked against all 2,048 transformed bounds. Reject missing overlaps
and duplicate or unknown IDs. Broad-phase extras are permitted. All four
runs gave 9,500 sampled hits and digest 2591118853.

| Linux run | Update median µs | Update p95 µs | 64 queries median µs | Queries p95 µs |
| --- | ---: | ---: | ---: | ---: |
| Control A | 806 | 874 | 96 | 114 |
| Refit B | 584 | 704 | 104 | 133 |
| Refit C | 599 | 659 | 106 | 127 |
| Control D | 832 | 903 | 99 | 117 |

Refitting reduced median submission and flush time by 27–28% while
median traversal time rose 7–8%. Check query-heavy workloads separately.
This synthetic test does not measure rendered frame rate.

### Query pressure follow-up

The extended bvh_fleet.gd now measures cumulative elapsed times from
submission through 64, 512 and 2048 box queries in the same step. The extra
31 rings have distinct angular offsets. A second rotating region drawn
from the additional queries is checked each step. This changes the expected
sample to 19,056 hits and digest 3442577401. All eight Linux runs matched.
These are medians of combined times in microseconds, measured directly.

| Run | 64 | 512 | 2048 |
| --- | ---: | ---: | ---: |
| Control A | 1084 | 1621 | 3398 |
| Refit B | 972 | 1570 | 3533 |
| Refit C | 933 | 1567 | 3672 |
| Control D | 1162 | 1703 | 3532 |
| Control E | 934 | 1463 | 3190 |
| Refit F | 712 | 1285 | 3162 |
| Refit G | 716 | 1296 | 3197 |
| Control H | 944 | 1468 | 3216 |

Compare adjacent pairs AB, DC, EF and HG. The refit won at 64 and 512
in all pairs. At 2048 it was about 4% slower in the first sequence and
less than 1% faster in the repeat. This is a stress case. The gameplay
scripts do not issue these explicit renderer queries. Renderer-internal
volume pairing has different query shapes and frequency. These figures
do not establish a universal crossover or justify switching the engine pin.

### Bakery drive with matched draw counts

Control rangecheck, refit, refit, control rangecheck on Linux Radeon Renoir
X11 Compatibility, 960 × 600, fixed simulation at 60 Hz. Fresh profiles
started with the same shader cache. Use station_frame_times.gd with
--bakery --drive --frames=180 --dry-night --view-100 --update-phases
--engine-times --no-adaptive-graphics --warm-equipment --no-radio
--require-focus and separate logs, CSVs and end images. Compare A/B and
D/C with tools/summarize_frame_capture.py --compare-engine. All paths,
per-frame total draw and primitive counts matched. All four final PNGs
had SHA-256 b1f214b01a24e13755d8929659e6d39da8a402e4f23458cfd098378cf14ba6d7.

| Control to refit | Mean FPS | Paired median saving | Frame p95 ms | Frames above 33.33 ms |
| --- | --- | --- | --- | --- |
| A to B | 24.50 to 27.79 | 5.270 ms | 48.37 to 45.22 | 180 to 133 |
| D to C | 26.42 to 27.89 | 1.901 ms | 46.84 to 41.48 | 179 to 147 |

310 of 360 paired frames improved. The first pair's p99 worsened from
64.64 to 69.12 ms. Neither refit drive sustained 30 FPS. This measures
two local development builds and does not compare stock Godot or Windows.
