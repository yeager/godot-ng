# Recorded index buffers in the Compatibility renderer

A vertex array object stores its index buffer binding. The scene renderer rebound the index buffer after every vertex array change anyway, which was the most expensive GL call on the render thread in a software profile of Harbortown Rollabout.

Each mesh surface version now records the index buffer its vertex array holds. The scene pass binds an index buffer only when the chosen LOD needs another one. Three rules keep the record true:

- Callers that do not maintain the record, such as the 2D renderer and skinning, clear it when they fetch the vertex array.
- A newly generated vertex array starts with no recorded buffer.
- The scene pass unbinds its last vertex array when a list ends. Before this, a mesh vertex array could stay bound, and uploading another mesh then cleared its index buffer. That was harmless only while every draw rebound it.

The same change evaluates the sun scatter condition once per render list. It was looked up under a mutex for every base pass draw.

## Checks

[index_binding_probe.gd](index_binding_probe.gd) covers LOD changes in both directions, meshes created between frames, a mesh shared by 2D and 3D, skinning, unindexed surfaces and GL names reused after freeing meshes. It and [uniform_reuse_probe.gd](uniform_reuse_probe.gd) produced identical images, draw counts and primitive counts on `70aa3b7b8` and this change, using Mesa llvmpipe 25.2.8. A build without the final unbind crashed in both probes.

## Measurements

Measurements with Harbortown Rollabout as the workload are in that project's [engine measurements](https://github.com/yeager/harbortownrollabout/blob/main/docs/engine/measurements.md#recorded-index-buffers). In short: four views were image-identical, software render-thread CPU medians fell by about 6%, and an integrated Radeon showed no clear difference.

## Open: probe stalls at exit

Two `index_binding_probe.gd` runs on a workstation with an integrated Radeon stalled after writing the last image. The cause is unknown. The probe then finished 79 of 79 runs on later engines with Mesa llvmpipe: 39 under Xvfb and 40 under Weston with Xwayland, with and without a separate render thread.
