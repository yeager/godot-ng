# GLES3 viewport shadow counters

The local editor used the visible bucket for both object and draw-call counters in the shadow pass. Select the bucket at compile time from PASS_MODE_SHADOW. Primitive counters were already split. The viewport totals still sum both buckets. Depth and motion-vector passes remain excluded.

Run shadow_counters.gd in an empty project using a Compatibility window and an isolated XDG_DATA_HOME. One box and one orthographic directional light exercise shadows off, on, casting disabled, excluded caster mask, zero object layers, restored and off. Visible draw counts should be 1/1/1/1/0/1/1 and shadow draws 0/1/0/0/0/1/0. Each draw submits twelve primitives. On Linux Renoir the previous local editor failed with two visible calls and zero shadow calls when enabled. The corrected build passed.

With the game's station_frame_times.gd --shadow-counters, both local builds also matched all 240 total call counts, total and per-pass primitive counts, route checks and final PNG on the 100 m police approach. Every old visible count equalled the new sum. This is diagnostic only. The installed editor and release templates remain unchanged.

## Directional caster filtering experiment

The local scene culler skips cascade plane checks when casting is disabled or no visible layer matches the light's caster mask. Instances needing visibility dependency checks retain the old path. The probe matched on both builds in all seven states. Linux GLES station drive ABBA with render timers and shadow counters matched all per-pass draw and primitive counts and final images. Paired frame medians improved by 0.103 and 0.639 ms, but setup savings were inconsistent (−0.076 and +0.207 ms). Keep experimental pending isolated profiling and other renderers.

### Isolated layer-zero geometry

Copy caster_setup.gd to a blank project and run each editor with a fresh XDG_DATA_HOME and the following arguments.

    --display-driver x11 --rendering-method gl_compatibility --resolution 320x240 --disable-vsync --fixed-fps 60 --script res://caster_setup.gd

The 24,000 stationary instances use zero layers. One visible anchor checks that shadows actually render. Each phase discards ten frames and validates visible and shadow draw counts on 100 measured frames. Measure frame_pre_draw through frame_post_draw. RenderingServerDefault records frame_setup_time after scene and canvas updates, before draw_viewports, so it cannot isolate cascade culling.

| Linux Renoir build | Off | One cascade | Four cascades | Off again |
| --- | ---: | ---: | ---: | ---: |
| Control A | 0.2155 | 0.3780 | 0.6295 | 0.2380 |
| Filter B | 0.2125 | 0.3170 | 0.2985 | 0.2390 |
| Filter C | 0.2130 | 0.2815 | 0.3385 | 0.2595 |
| Control D | 0.2050 | 0.3775 | 0.6750 | 0.2225 |

Median draw spans in milliseconds. Four cascades saved 0.3310 and 0.3365 ms in this stress case. These are whole draw spans, not direct CPU function timings or predicted game frame rates.

## Cached visibility rejection

The visibility result belongs to one instance in one cull pass. Stop walking
directional lights and cascades only once VIS_CHECK has returned false. An
untested instance (-1) must still be processed even if it missed the camera
frustum. Do not move range checks earlier or skip subsequent SDFGI handling.
The existing caster layer filter remains in effect.

Run caster_setup.gd with -- --out-of-range to leave all 24,000 instances on
layer one beyond their two-metre visibility range. Use GLES, VSync off and
fixed 60. The extended shadow_counters.gd also switches a single caster
through near and far rejection and restores it after each. Visible and
shadow counter traces matched across all four runs.

| Linux Renoir, draw span median ms | Off | One cascade | Four cascades | Off again |
| --- | ---: | ---: | ---: | ---: |
| Previous filter A | 0.5225 | 0.5540 | 0.9125 | 0.3630 |
| Cached rejection B | 0.4395 | 0.4775 | 0.4100 | 0.3735 |
| Cached rejection C | 0.5090 | 0.4580 | 0.4120 | 0.3635 |
| Previous filter D | 0.4440 | 0.5610 | 0.8300 | 0.3505 |

The stress scene deliberately maximizes range rejection. The saved 0.5025
and 0.4180 ms with four cascades do not predict ordinary gameplay gains.

The paired 240-frame sunset display route matched player, traffic and tram
checksums, visible and shadow draw/primitive counts at every frame, and the
final PNG checksum. Paired median savings were 0.274 ms overall but only
0.018 ms for the render span. One comparison does not establish a gameplay
improvement. No change to the installed editor or release templates.
