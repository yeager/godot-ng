# Recorded index buffers in the Compatibility renderer

A vertex array object stores its index buffer binding. The scene renderer rebound the index buffer after every vertex array change anyway, which was the most expensive GL call on the render thread in a software profile of Harbortown Rollabout.

Each mesh surface version now records the index buffer its vertex array holds. The scene pass binds an index buffer only when the chosen LOD needs another one. Three rules keep the record true:

- Callers that do not maintain the record, such as the 2D renderer and skinning, clear it when they fetch the vertex array.
- A newly generated vertex array starts with no recorded buffer.
- The scene pass unbinds its last vertex array when a list ends. Before this, a mesh vertex array could stay bound, and uploading another mesh then cleared its index buffer. That was harmless only while every draw rebound it.

The same change evaluates the sun scatter condition once per render list. It was looked up under a mutex for every base pass draw.

## Checks

[index_binding_probe.gd](index_binding_probe.gd) covers LOD changes in both directions, meshes created between frames, a mesh shared by 2D and 3D, skinning, unindexed surfaces and GL names reused after freeing meshes. It and [uniform_reuse_probe.gd](uniform_reuse_probe.gd) produced identical images, draw counts and primitive counts on `70aa3b7b8` and this change, using Mesa llvmpipe 25.2.8. A build without the final unbind crashed in both probes.

Four Harbortown city views (two streets, the practice yard and one street at night) at 960 × 760 had zero differing pixels with the change switched on and off in one process.

## CPU measurement

Method as in [UNIFORM_REUSE.md](UNIFORM_REUSE.md), against `70aa3b7b8`, game `71ac70ea`. GL draw calls were empty, so driver draw cost and GPU time are excluded. Median frame ms, before → after:

| View | Draws | First order | Reversed order |
| --- | ---: | --- | --- |
| Spawn street | 19,146 | 49.2 → 45.9 (−6.8%) | 50.8 → 46.9 (−7.6%) |
| Spawn street, reverse | 18,209 | 38.3 → 34.9 (−8.9%) | 39.6 → 38.6 (−2.5%) |
| West avenue | 13,750 | 32.8 → 29.6 (−9.7%) | 32.6 → 30.6 (−6.3%) |
| Tram station | 22,313 | 52.4 → 50.9 (−2.9%) | 59.6 → 56.6 (−4.9%) |
| Bakery cross | 9,771 | 31.7 → 29.5 (−6.9%) | 31.6 → 29.8 (−5.8%) |
| Practice yard | 18,662 | 48.5 → 47.4 (−2.4%) | 50.6 → 49.1 (−3.0%) |
| Night spawn street | 18,929 | 57.1 → 52.6 (−8.0%) | 53.0 → 50.0 (−5.7%) |
| Night west avenue | 13,415 | 39.9 → 37.2 (−6.8%) | 34.9 → 34.0 (−2.6%) |

All sixteen medians fell, with a median change of −6.0%. An earlier reversed night west avenue run overlapped with compiler jobs, showed +7.7% and was replaced; a second repeat measured −7.2%. Blocks overlapped in about half the runs on this two-core host, so individual percentages are rough.

No GPU, Windows, macOS, mobile, web or multiview run has been made. This is not an FPS result.

## Radeon comparison

The game's [pickup route](https://github.com/yeager/harbortownrollabout/blob/main/docs/test-reviews/fitted-road-20270102.md#pickup-route) compared `84f437b4` with the pinned engine on an integrated Radeon under Weston. Images matched. Three road sections were faster and three slower, so the software result above has not been shown to help on a GPU.

Two `index_binding_probe.gd` runs on that machine stalled after writing the last image. The cause is unknown. The probe then finished 79 of 79 runs on later engines with Mesa llvmpipe: 39 under Xvfb and 40 under Weston with Xwayland, with and without a separate render thread.
