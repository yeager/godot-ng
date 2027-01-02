# Reusing per-draw uniforms in the Compatibility renderer

The Compatibility renderer sends about ten uniforms for each draw. Each call resolved the shader version through its RID owner and a specialization hash map, and most values matched the previous draw.

Two changes reduce that work without changing draw order, state or output:

- `ShaderGLES3` remembers which specialization the last successful bind selected. Uniform lookups for that exact version, variant and specialization read its location table directly. Binding, initializing or clearing any version of the same shader discards the record, because those operations can move or free specializations.
- `_render_list_template` keeps the last compressed AABB position and size, UV scale, model flags, instance offset and layer mask. While the same program stays bound it sends only values that differ. Every program bind sends all of them again.

The world transform is still sent for every draw.

## Checks

[uniform_reuse_probe.gd](uniform_reuse_probe.gd) draws one scene that varies each reused uniform under a shared program, with compressed and uncompressed meshes, instance uniforms, layer masks, a MultiMesh, transparency and shadow passes. On Mesa llvmpipe 25.2.8 a build of `b1d0a1c9e` and the same revision with this change produced identical images in two runs each, without and with shadows. A deliberately broken build that kept stale values after a program change produced different images.

## Measurements

Measurements with Harbortown Rollabout as the workload are in that project's [engine measurements](https://github.com/yeager/harbortownrollabout/blob/main/docs/engine/measurements.md#uniform-reuse). In short: images and counts matched in eight views, software render-thread CPU medians fell by about 6%, and an integrated Radeon showed no clear difference.

## Light counts

A profile of the game on `e775453c` showed `glUniform1ui` as the most expensive GL call left on the render thread, at 5.7% of its samples. Every base pass draw sent its omni, spot and area light counts, which are zero for most objects. They are now sent only when they differ from the previous draw with the same program.

[light_count_probe.gd](light_count_probe.gd) draws 144 boxes with one shader under seven omni and five spot lights with short ranges, moves and hides the lights, and adds shadows. Its nine images matched `e775453c`. A build that never resends the omni count changed seven of them. The index, uniform and material probes also matched.

Four game views showed lower render-thread CPU in software runs. Measurements with Harbortown Rollabout as the workload are in that project's [engine measurements](https://github.com/yeager/harbortownrollabout/blob/main/docs/engine/measurements.md#light-counts).

### Rejected: unchanged light index lists

The lists of omni, spot and area light indices were the next call in that profile, `glUniform1uiv` at 4.8%. A trial kept the lists last sent and skipped equal ones. The probe images matched, and a build that compared only the list length changed six of nine. Over four runs per engine the means changed by +1.7%, −3.4%, +1.3% and −1.3%, which is noise. Neighbouring draws seldom share a list, and the comparison costs about as much as the call. The trial was dropped.

### Rejected: unchanged world transforms

`glUniformMatrix4fv` for the world transform was 2.2% of render-thread samples. A counting build found that 9.5% of two million draws in four game views had the same transform as the previous draw with the same program. Skipping those would save about 0.2%, so no change was made.
