# Dirty scene update diagnostic

This opt-in experiment measures work inside `RendererSceneCull::update_dirty_instances`. It is instrumentation, not an optimization. It is not enabled in the installed engine or the public game.

Apply `dirty_scene_probe.patch` to a separate clean engine checkout before building. Keep the engine revision and build flags with the results. The current local diagnostic build uses `platform=linuxbsd target=template_debug accesskit=no debug_symbols=no`. For a new diagnostic build, also pass `disable_path_overrides=no` so `--path` and `--script` work. The current cached build instead applies `diagnostic_path_overrides.patch` to the two Linux compilation units that use this define; this avoids recompiling unrelated objects and is local diagnostic configuration only. Do not compare its frame times against a differently configured release engine as proof of a performance improvement.

With the resulting graphical binary and a fresh user-data directory, run `dirty_scene_probe.gd` first with `HARBORTOWN_SCENE_UPDATE_PROBE` absent, then with it set to `1`. The first run should complete without diagnostic records. The enabled run should emit at least two records, nonzero instance/bounds/dependency counts, and nonzero instance time. Both must finish without script or engine errors. An isolated project needs an empty `.godot/global_script_class_cache.cfg` containing `list=[]` if run directly with a template binary.

The synthetic workload creates 100 boxes, moves one per frame and periodically changes their shared material. It checks instrumentation and shutdown only; its intentional delay makes it unsuitable for frame-rate comparisons.

Next run the game's `tools/city_render_cost.gd -- --adaptive-drive --output-dir=/absolute/cache/path` with the same environment variable and the game's fresh-profile scenario wrapper. Preserve the graphical renderer, GPU identity, focus checks, route coverage, CSV and full engine log. The on/off verification must pass before interpreting the game diagnostic.

Analyze emitted records with:

```sh
python3 misc/harbortown/summarize_dirty_scene.py /absolute/cache/path/engine.log
```

All complete windows are included by default, including startup. `--skip-windows N` explicitly excludes the first N complete records. Record that choice in any report. The trailing partial window is never emitted and cannot be recovered by the analyzer.

`instance_us` and `resource_us` are separate CPU wall times inside the measured calls. `window_us` is actual elapsed time, not an assumed one-second interval. Counts cover repeated updates and are not counts of unique scene nodes. Bounds and dependency updates can occur for the same instance, so do not sum them as disjoint work. These counters do not measure GPU time, frame time, focus, or rendering outside this function. Instrumentation has overhead and should be disabled for final performance comparisons.

The diagnostic also appends `hidden` and `zero_layers` counters. These groups may overlap; both are subsets of instance updates and must not be added as disjoint work. Set `HARBORTOWN_PROBE_HIDDEN_PARTS=1` for the synthetic workload to use ten hidden and ten zero-layer boxes. Ordinary hidden transforms may already be suppressed by the scene layer before reaching this diagnostic.
