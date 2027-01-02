# Perspective occlusion far plane

The perspective occlusion ray generator used a radial far limit for a
camera-space far plane. Objects near a screen corner could disappear even
with no occluder in front of them. Convert the far limit by the ray's forward
dot product, as the near limit already does. Orthographic rays are unchanged.

The corrected source matches the separately compiled local RC2 runtime used
for the project's verification. A two-box probe passes on Compatibility,
Forward+ and Mobile, and a 20-case camera matrix passes.

## Reproduce the regression

The asset-free diagnostic project is in `misc/harbortown`. Run a stock RC2
runtime with:

```sh
godot-4.8 --headless --editor --path misc/harbortown --import
godot-4.8 --path misc/harbortown --script res://occlusion_far_plane_probe.gd -- --expect-rc2-bug
```

Run the corrected runtime with `--expect-fixed` instead. A graphical renderer
is required. Each test checks the corner object, a nearer control object and
an orthographic view; it uses no game assets or player saves.

The local runtime build used SCons 4.11.1:

```sh
BUILD_NAME=occlusion_test GODOT_VERSION_STATUS=rc2 scons platform=linuxbsd target=template_debug disable_path_overrides=no debug_symbols=no lto=none -j4
```

This target builds a test runtime, not the editor. An editor build needs
`target=editor`. Installed editors and released export templates have not
been replaced by this branch.
