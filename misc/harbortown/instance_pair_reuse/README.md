# Instance pair record reuse experiment

Unapplied, default-off native prototype. Not part of a published or installed engine.
Baseline: `a97a563999a4aa03ecd8891c2d8aa2642824781c` (Godot-ng RC2 build 4).
The official 4.8 stable merge takes priority; this experiment must be revalidated
against that baseline before adoption.

RendererSceneCull currently allocates and frees pairing records even when a moving
geometry remains associated with the same light or volume. The candidate retains
those records and still calls the existing pair/unpair callbacks when membership
changes. A per-thread candidate vector replaces temporary allocator records.

Apply `candidate.patch` to a separate checkout with `git apply --check` first.
It includes optional diagnostics; remove those before evaluating a production patch.
Build and run the same binary with `HARBORTOWN_REUSE_INSTANCE_PAIRS=0` and `=1`.
`HARBORTOWN_SCENE_CPU_PROBE=1` prints HT_SCENE/HT_DIRTY/HT_SETUP/HT_PAIRS timings
and record counters. Leave it unset for frame-time comparisons.

## Lifecycle check

The standalone fixture uses technical primitives, not game artwork. Run it twice
with a real display, fresh XDG_DATA_HOME and the appropriate renderer:

```sh
HARBORTOWN_REUSE_INSTANCE_PAIRS=0 /path/to/candidate --path project \
  --audio-driver Dummy --rendering-method forward_plus --rendering-driver vulkan \
  --script res://probe.gd -- --output=/absolute/off
HARBORTOWN_REUSE_INSTANCE_PAIRS=1 /path/to/candidate --path project \
  --audio-driver Dummy --rendering-method forward_plus --rendering-driver vulkan \
  --script res://probe.gd -- --output=/absolute/on
python3 verify.py /absolute/off /absolute/on
```

Repeat with `gl_compatibility` / `opengl3`. Import the fixture with the matching
editor before using a template binary. Inspect logs for errors and resource leaks.
Python comparison requires Pillow, validates the complete eleven-stage trace,
positive rendering counters, exact draw/primitive counts and every RGBA byte.
RGB-only differences are detected even when the alpha channel is unchanged.

## Evidence and limits (2026-12-13)

- Vulkan and OpenGL, eleven lifecycle stages each: all 22 paired images match
  strictly, as do the native counters. Object/light movement, hide/show, masks,
  scale/bounds changes, replacement/free/recreation and volume crossings covered.
- An intentionally modified RGB channel is rejected by the verifier.
- Instrumented full-city fixed replay: 480 focused moving frames, 52.632528 m,
  identical recorded simulation/camera/background/settings and final image.
  Median pair allocations drop 5866 to 19; frees 5847 to 18; 5830 retained.
  Dirty-instance CPU median 11.795 to 10.793 ms. GPU times varied substantially;
  the single instrumented pair is not proof of an FPS improvement.
- Uninstrumented A/B/B/A city replays each pass 480 focused moving frames, all
  recorded state/counters and strict final RGBA equality. Frame medians in run
  order are 33.233 / 33.610 / 32.584 / 35.018 ms; scene setup medians
  9.699 / 9.750 / 9.363 / 10.306 ms. Differences overlap run-to-run variation:
  the first enabled run is slower than the first disabled control. This does
  not establish a stable FPS gain, so the prototype remains unadopted. No Windows,
  broad day/night, voxel-GI, particle-collider, threading or long-session gate
  has been passed. No default activation or release is justified yet.

Raw local outputs: `~/.cache/harbortown-tests/engine-native3-review/`.
