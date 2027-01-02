# godot-ng

An independent [Godot Engine](https://godotengine.org) fork focused on rendering correctness, practical performance and reproducible engine improvements. Its first user is the game [Harbortown Rollabout](https://github.com/yeager/harbortownrollabout), which keeps its own measurements and engine notes in [its repository](https://github.com/yeager/harbortownrollabout/tree/main/docs/engine). The engine is based on **Godot 4.8 stable**. This fork is maintained in [yeager/godot-ng](https://github.com/yeager/godot-ng) and is not an official Godot distribution.

## What has changed

The following changes are present in this repository. Implemented functionality and its verification limits are listed separately so that a compiled feature is not mistaken for proven hardware support or an FPS gain.

| Change | Behavior and verification |
| --- | --- |
| **Perspective occlusion far plane** | Corrects the ray's far limit for a camera-space far plane, preventing corner objects from disappearing without a blocking occluder. Orthographic rays are unchanged. The asset-free regression and local camera checks are described in the [historical occlusion notes](misc/harbortown/OCCLUSION_FAR_PLANE.md). Those notes describe the original RC2 experiment; the current base is stable 4.8. |
| **Large-scene index-resource capacity** | Raises the index-buffer and index-array RID pool ceilings to 4,194,304 with on-demand allocation. The [capacity notes and lifecycle probe](misc/harbortown/INDEX_CAPACITY.md) document crossing the former limit and releasing resources. This is a startup/capacity correction, not an FPS result. |
| **Uniform reuse in the Compatibility renderer** | Resolves uniform locations from the bound shader and skips per-draw uniforms that match the previous draw. Images and draw counts were identical in a probe and eight Harbortown Rollabout views. Render-thread CPU medians fell in 15 of 16 software runs. See the [measurements and limits](misc/harbortown/UNIFORM_REUSE.md). GPU and Windows runs remain. |
| **Collaborative wait for worker pool groups** | A thread that waits for a group of pool tasks now runs its elements too. Before, a game could freeze with `--render-thread separate` when pool tasks read meshes while the render thread waited for pool workers, and nested groups could freeze on their own. Two probes froze before and finish now. See the [cases and checks](misc/harbortown/GROUP_WAIT.md). |
| **Occluder vertex padding** | The occlusion culling module counted its padding element as a vertex, so Embree read four bytes past the buffer each time occluders were rebuilt. AddressSanitizer reported it when Harbortown Rollabout started. With the correct count that game ran a full start, three lightings and shutdown without a report. |
| **Receiver floor for directional shadows** | An optional project setting leaves out casters whose shadow lands before the visible shadow range. City views with a low sun drew 18–26% fewer primitives in three of four cases, with matching images. Off by default. See the [rules, measurements and limits](misc/harbortown/SHADOW_RECEIVER_FLOOR.md). GPU runs remain. |
| **Mipmaps for glTF textures loaded at run time** | `GLTFDocument` now generates mipmaps when a running game loads a GLB or glTF file, as the samplers expect. Without them, distant textures flickered. They add a third to texture memory and some load time. A [probe](misc/harbortown/gltf_runtime_mipmaps_probe.gd) covers PNG, JPEG and WebP. The separate FBX loader is unchanged. |
| **Optional Compatibility mesh cache** | Set `rendering/gl_compatibility/static_mesh_cache_mib` before launch to reuse small static uploads during mesh reads. Defaults to zero. See the [memory tradeoff and test steps](misc/harbortown/STATIC_MESH_CACHE.md). |
| **Single mesh surface read** | `RenderingServer.mesh_surface_get_arrays_with_lods` returns decoded arrays, vertex count and packed detail levels together. This avoids fetching the same buffers twice when building distant vehicles. GPU readback can still stall rendering. The [surface probe](misc/harbortown/surface_read_probe.gd) checks compressed geometry and both index widths on Linux headless, OpenGL and Vulkan. |
| **Recorded index buffers in the Compatibility renderer** | Skips index buffer binds that a mesh's vertex array already holds and evaluates sun scatter once per list. Two probes and four Harbortown Rollabout views were image-identical, and software render-thread CPU medians fell in all 16 runs. See the [rules, measurements and limits](misc/harbortown/INDEX_BINDING.md). GPU and Windows runs remain. |
| **VRS palette conversion and capability queries** | Corrects the documented fragment-shading-rate palette and reciprocal density-map encoding; exposes attachment-VRS and multiview capability enums to scripts. [Production-shader conversion tests](misc/harbortown/VRS.md) cover ordinary and two-view output. Actual attachment-VRS execution, XR output and performance still need hardware validation. |
| **Optional Vulkan upscaling** | Adds NVIDIA DLSS Super Resolution and experimental support for Intel XeSS, AMD FidelityFX SDK 2.4 and NVIDIA DLSS Ray Reconstruction. See [build options and verification](#optional-vulkan-upscaling). |
| **Wayland activation without an input seat** | Guards missing seat state before reading event serials and omits optional seat data when none exists. The [activation notes and graphical probe](misc/harbortown/WAYLAND_ACTIVATION.md) cover a seatless compositor and ordinary X11/Wayland requests, with explicit verification limits. |
| **Wayland shutdown** | Checks the stop flag before blocking for events so the last window can close even if the shutdown roundtrip has finished. See the [four-frame probe and results](misc/harbortown/WAYLAND_SHUTDOWN.md). |
| **Matched desktop build workflow** | Builds a Linux editor and matching debug/release export templates for Linux, Windows and macOS, with a fork-specific template identity, source manifest and checksums. Linux builds target the Ubuntu 22.04 ABI baseline. [The workflow](.github/workflows/harbortown-engine.yml) checks the required glibc version and permits desktop artifact reuse only after verifying the exact source, workflow and successful jobs. |
| **Packaging integrity and licensing** | Pins external runtime versions/checksums and includes their license/provenance notices. Windows runtime checks reject missing, modified, symlinked or unlisted DLLs and mismatched notices. Engine releases are staged as drafts for archive inspection. See [runtime verification](misc/harbortown/VRS.md) and [engine release notes](misc/harbortown/ENGINE_RELEASE.md). |
| **Fork contribution policy** | Explicitly welcomes human-written, AI-assisted and AI-generated patches, with disclosure, maintainer review and the same technical and licensing standards. See [CONTRIBUTING.md](CONTRIBUTING.md). |

Godot's existing upstream features remain part of the engine; this table identifies fork-specific work. A higher resource ceiling, an exposed enum or an optional SDK integration does not establish a general performance improvement. Claims must name the workload, renderer, hardware, driver and measurement method. There is no verified universal speedup over upstream Godot or a verified RTX 4060 performance gain.

## Optional Vulkan upscaling

The default build works without vendor SDKs. To enable a backend, pass its SDK path to SCons and stage the corresponding Vulkan runtime with the executable. Use a single-view **Forward+ Vulkan** viewport and check the relevant `RenderingServer` method after renderer initialization.

| Feature | Build targets (x86_64) | SCons option | Runtime check |
| --- | --- | --- | --- |
| [DLSS Super Resolution](misc/harbortown/DLSS.md) | Linux, Windows (MSVC) | `ngx_sdk_path` | `is_dlss_supported()` |
| [XeSS 3.0.2](misc/harbortown/xess_sdk.md) | Windows | `xess_sdk_path` | `is_xess_supported()` |
| [FidelityFX SDK 2.4](misc/harbortown/UPSCALING.md) | Windows | `fidelityfx_sdk_path` pointing to `Kits/FidelityFX` | `is_fidelityfx_supported()` |
| DLSS Ray Reconstruction | Linux, Windows (MSVC) | `ngx_sdk_path` | `is_dlss_rr_supported()` |

**Ray Reconstruction** requires a separate runtime and a compositor that supplies noisy ray-traced color and calls `RenderSceneBuffersRD.set_ray_reconstruction_guides()` every frame. Missing guides reset temporal history and trigger fallback scaling. See the [guide requirements and runtime staging instructions](misc/harbortown/UPSCALING.md).

Linux software Vulkan and OpenGL tests exercised fallback rendering. XeSS and FidelityFX passed Windows object cross-compilation and staging checks. Full Windows linking for those integrations, vendor GPU execution, image quality and performance remain unverified.

`has_dlss_support()` reports a compiled DLSS backend on an NVIDIA adapter. `has_xess_support()` and `has_fidelityfx_support()` report the other compiled backends, so a game running on OpenGL can offer them before a restart into Forward+ Vulkan. The [query probe](misc/harbortown/upscaler_query_probe.gd) checks all three pairs without a GPU.

### Not implemented

| Feature | Constraint |
| --- | --- |
| Frame generation: DLSS Frame Generation, FSR Frame Generation, XeSS Frame Generation | Each takes over presentation and frame pacing, which the engine does not yet hand to an SDK. FSR SDK 2.4 supports frame generation on Vulkan. XeSS Frame Generation is DirectX 12 on Windows only. DLSS Frame Generation goes through Streamline and depends on Reflex |
| Low latency: NVIDIA Reflex, AMD Anti-Lag 2, Intel XeLL | Not integrated. Streamline 2.14.0 uses `VK_NV_low_latency2` for Reflex on Vulkan. XeLL is DirectX 12 only |
| Ray-traced lighting for Ray Reconstruction or FSR Ray Regeneration | The engine exposes ray-query APIs but has no scene-level ray-traced lighting to denoise |

Harbortown Rollabout keeps a per-vendor status in its [vendor feature matrix](https://github.com/yeager/harbortownrollabout/blob/main/docs/graphics-modernization.md#vendor-feature-matrix-2027-01-01).

## Open investigations

These were measured with a local diagnostic patch that is not in this repository. Both ran on a two-core machine with Mesa software rendering, so neither is a GPU result. Details are in Harbortown Rollabout's [trial notes](https://github.com/yeager/harbortownrollabout/blob/main/docs/test-reviews/draw-order-and-small-part-trials-20270101.md).

| Idea | Result so far |
| --- | --- |
| Skip instances in the GLES3 colour pass whose bounds project below a pixel threshold | In Harbortown Rollabout's city, a 0.5 px threshold removed 3–22% of draw calls and changed at most seven of 729,600 pixels. With Mesa's no-op driver, frame CPU time fell 9–15% in the three views that completed. Distant lamps can lose a glint at night, and motion was not tested. Needs a driving-route comparison on a real GPU |
| Group Compatibility materials with equal content | Sorting by content lowered software CPU medians by 3–10% in four views, but one coplanar vehicle marking disappeared. Skipping equal binds without sorting gave nothing above the noise. See the [trial and next steps](https://github.com/yeager/harbortownrollabout/blob/main/docs/engine/material-content-trial.md) |
| Logarithmic instead of linear depth layers in the GLES3 opaque sort key | Shaded fragments fell 29% in one view and changed by under 2.5% in five others. Frame time stayed within noise. No demonstrated gain |

## Archived experiments

Development happens on [main](https://github.com/yeager/godot-ng/tree/main). Send patches against that branch. The [archive tags](https://github.com/yeager/godot-ng/tags) preserve earlier work, including the Linux RTX, motion vector, DLSS and custom upscaler prototypes. Each tag uses the prefix `archive/` followed by the former branch name.

The snapshots below use different engine revisions and overlap in the renderer. Compare each with its own baseline before adopting a change. To inspect an experiment in a separate directory without creating a branch, run

```sh
git fetch origin --tags
git worktree add --detach ../godot-ng-lights refs/tags/archive/codex/stable-local-light-selection
```

| Snapshot | What to review |
| --- | --- |
| [Local lights and moving objects](https://github.com/yeager/godot-ng/tree/0b6d218ae7113c6e31c503cf7857d89dbd13c167/misc/harbortown) | Deterministic OpenGL light selection across camera passes, shader caching, particle updates, UV2 material readiness and moving-object BVH updates. The Linux Vulkan build with the NVIDIA SDK exercised the non-RTX fallback. RTX execution remains unverified. |
| [Rendering and I/O profiling](https://github.com/yeager/godot-ng/tree/7165095c6642db631589857d404b22e588af982a/misc/harbortown) | Scene update counters, mesh bounds, OpenGL binary caching and Windows cache replacement tests. The notes include rejected experiments. |
| [Renderer diagnostics](https://github.com/yeager/godot-ng/tree/dcdd5e3f9efa02e1878cfe348bce14ea2ab6c678/misc/harbortown) | Reproduction projects and candidate patches for transparency ordering, instance pairing and shadow submission, plus checks for sky cleanup and missing glyphs. |

### How to interpret the driving tests

In the [moving-object comparison](https://github.com/yeager/godot-ng/blob/0b6d218ae7113c6e31c503cf7857d89dbd13c167/misc/harbortown/BVH_MOTION.md), 310 of 360 paired frames were faster with a preloaded shader cache. The first pair’s 99th-percentile frame time rose from 64.64 to 69.12 ms, so the slowest frames still need attention. Fresh-profile runs gave mixed results. Both builds were local Linux development builds. A Windows test on an RTX 4060 is still needed.

## Open AI and contribution policy

Fork-specific development includes **AI-generated and AI-assisted code**. We welcome contributions written by people, with AI assistance, or by AI agents, regardless of the model or tool used. AI involvement alone is not a reason to reject a patch. A proposal declined elsewhere may still be considered independently here.

Acceptance is based on correctness, maintainability, performance, licensing and reproducible evidence. Generated output does not bypass review, and an AI-generated test result or explanation is not proof that a check ran.

- Disclose material AI involvement and identify who is responsible for the contribution, including when an agent acts on someone's behalf.
- Explain the problem and resulting behavior. Report the checks that actually ran and identify untested platforms, hardware and limitations.
- Preserve source attribution and applicable licenses. AI assistance does not waive copyright or third-party SDK requirements.
- Keep credentials, private configuration, personal data and material you cannot license out of patches, logs and reproduction projects. Disclosure does not require publishing private prompts or conversations.
- Maintainers decide what to accept and remain responsible for review. Human-written and AI-generated changes face the same standards; acceptance is not automatic.

The full [contribution and patch policy](CONTRIBUTING.md) applies. Send [issues](https://github.com/yeager/godot-ng/issues) and [pull requests](https://github.com/yeager/godot-ng/pulls) to **this fork**. This project's workflow does not open issues or pull requests against official Godot or its proposal tracker.

## Builds and compatibility

Use this fork's [releases](https://github.com/yeager/godot-ng/releases) and their source manifests/checksums. Match the editor and export templates from the same engine build; do not substitute official Godot templates for a fork-specific build. A project should pin one engine release and its checksums independently of later branch changes. Release `harbortown-4.8-stable-2` (`26443087b`) includes DLSS Super Resolution and predates the XeSS, FidelityFX and Ray Reconstruction work.

For source builds, see the [Godot compilation documentation](https://docs.godotengine.org/en/latest/engine_details/development/compiling/) and the [fork build workflow](.github/workflows/harbortown-engine.yml).

The engine retains the [MIT license](LICENSE.txt). Third-party components remain subject to their own notices and licenses. The upstream project description and attribution are preserved below.

---

# Godot Engine

<p align="center">
  <a href="https://godotengine.org">
    <img src="misc/logo/logo_outlined.svg" width="400" alt="Godot Engine logo">
  </a>
</p>

## 2D and 3D cross-platform game engine

**[Godot Engine](https://godotengine.org) is a feature-packed, cross-platform
game engine to create 2D and 3D games from a unified interface.** It provides a
comprehensive set of [common tools](https://godotengine.org/features), so that
users can focus on making games without having to reinvent the wheel. Games can
be exported with one click to a number of platforms, including the major desktop
platforms (Linux, macOS, Windows), mobile platforms (Android, iOS), as well as
Web-based platforms and [consoles](https://godotengine.org/consoles).

## Free, open source and community-driven

Godot is completely free and open source under the very permissive [MIT license](https://godotengine.org/license).
No strings attached, no royalties, nothing. The users' games are theirs, down
to the last line of engine code. Godot's development is fully independent and
community-driven, empowering users to help shape their engine to match their
expectations. It is supported by the [Godot Foundation](https://godot.foundation/)
not-for-profit.

Before being open sourced in [February 2014](https://github.com/godotengine/godot/commit/0b806ee0fc9097fa7bda7ac0109191c9c5e0a1ac),
Godot had been developed by [Juan Linietsky](https://github.com/reduz) and
[Ariel Manzur](https://github.com/punto-) for several years as an in-house
engine, used to publish several work-for-hire titles.

![Screenshot of a 3D scene in the Godot Engine editor](https://raw.githubusercontent.com/godotengine/godot-design/master/screenshots/editor_tps_demo_1920x1080.jpg)

## Getting the engine

### Binary downloads

Official binaries for the Godot editor and the export templates can be found
[on the Godot website](https://godotengine.org/download).

### Compiling from source

[See the official docs](https://docs.godotengine.org/en/latest/engine_details/development/compiling)
for compilation instructions for every supported platform.

## Community and contributing

Godot is not only an engine but an ever-growing community of users and engine
developers. The main community channels are listed [on the homepage](https://godotengine.org/community).

The best way to get in touch with the core engine developers is to join the
[Godot Contributors Chat](https://chat.godotengine.org).

To get started contributing to the project, see the [contributing guide](CONTRIBUTING.md).
This document also includes guidelines for reporting bugs.

## Documentation and demos

The official documentation is hosted on [Read the Docs](https://docs.godotengine.org).
It is maintained by the Godot community in its own [GitHub repository](https://github.com/godotengine/godot-docs).

The [class reference](https://docs.godotengine.org/en/latest/classes/)
is also accessible from the Godot editor.

We also maintain official demos in their own [GitHub repository](https://github.com/godotengine/godot-demo-projects)
as well as the [Asset Store](https://store.godotengine.org/).

There are also a number of other
[learning resources](https://docs.godotengine.org/en/latest/community/tutorials.html)
provided by the community, such as text and video tutorials, demos, etc.
Consult the [community channels](https://godotengine.org/community)
for more information.

[![Code Triagers Badge](https://www.codetriage.com/godotengine/godot/badges/users.svg)](https://www.codetriage.com/godotengine/godot)
[![Translate on Weblate](https://hosted.weblate.org/widgets/godot-engine/-/godot/svg-badge.svg)](https://hosted.weblate.org/engage/godot-engine/?utm_source=widget)
