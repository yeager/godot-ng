Godot-ng 4.8 stable, Harbortown stable engine build 3.

Build 3 collects the Compatibility renderer, culling and threading work since build 2. Every change below has an asset-free probe or notes under misc/harbortown. The new code was checked on Linux with software rendering, and part of it on AMD integrated graphics. It has not run on Windows, macOS or a discrete GPU, so no frame-rate gain is claimed for those.

The Compatibility scene renderer resolves uniform locations from the bound shader, skips per-draw uniforms and light counts that match the previous draw, skips index buffer binds that a mesh's vertex array already holds, and evaluates sun scatter once per list. Images and draw counts matched in the probes and in game views. Render-thread CPU fell in software runs. A Radeon comparison of the uniform and index changes showed no clear frame-time difference.

A thread that waits for a group of worker pool tasks now runs the group's elements as well. This removes a freeze with a separate render thread on machines with few hardware threads, where pool tasks waited for the render thread while it waited for pool workers.

The occlusion culling module no longer counts its padding element as a vertex. Embree previously read four bytes past the occluder buffer on each rebuild, which AddressSanitizer reported at game start.

An optional project setting, rendering/lights_and_shadows/directional_shadow/receiver_floor, leaves out casters whose shadow lands before the visible shadow range. It is off by default. Shadow casters are also tested against the cascade volume before the tighter light culler.

GLTFDocument generates mipmaps for textures in GLB and glTF files that a running game loads. This adds about a third to the memory of those textures.

Nearby renderer volume queries are cached per scenario and invalidated on any volume change. RenderingServer.mesh_surface_get_arrays_with_lods returns arrays, vertex count and packed detail levels from one surface read. An optional cache for small static Compatibility mesh uploads is off by default. Primitive statistics count visible instances with and without LOD.

Adds experimental Vulkan support for Intel XeSS, AMD FidelityFX SDK 2.4 and NVIDIA DLSS Ray Reconstruction beside DLSS Super Resolution, and reports the compiled backends on every renderer. These paths are build options and have not been evaluated on the hardware they target. The packaged runtimes are unchanged from build 2.

Wayland: the last window can close even if the shutdown roundtrip has already finished.

Uses the template identity 4.8.stable_harbortown3. Build 2 and older releases are unchanged.

Earlier builds, retained:

Adds an opt-in scene-authored simulation clock for GPUParticles3D in GLES3 and RenderingDevice. Harbortown uses it for rain and snow so duplicate renderer draws do not advance weather beyond the submitted game state. Emitters that do not opt in retain the existing renderer clock. A submitted gap is capped at 0.1 seconds to avoid a catch-up burst, and activation or restart rebases the particle clock. Invalid and backward clock values are rejected before changing the node state.

GLES3 now keeps the nearest eligible lights when a scene exceeds its per-view light limit. Linux AMD gameplay, graphical and export checks are documented in the game repository; they do not establish Windows or macOS frame-rate gains.

Updates the engine base through a preserving merge onto official Godot 4.8-stable (6b1d9928daae3867beddb1110a99468b4b09cf34), released on December 10, 2026. Retains the fork’s optional NGX Super Resolution, index-resource capacity, perspective occlusion correction, VRS conversion fixes and AI/open contribution policy. Uses a new stable-specific template identity; older RC2 engine releases are unchanged. Exact upstream and fork source revisions are recorded in the build manifest.

Corrects the documented VRS palette conversion: 85/85/0 now encodes 2x2 fragment shading, and density-map output uses reciprocal fragment sizes. Exposes attachment-VRS and multiview capability flags to scripts without changing enum values. Production-shader GPU tests cover 16 input colors in both ordinary and two-view passes; the former shader fails the same test. This verifies conversion, not actual attachment-VRS execution or game performance.

Windows templates include pinned Microsoft Direct3D 12 runtime license/provenance. Packaging rejects missing, modified, symlinked or unlisted DLLs and mismatched notices before creating archives.

Fixes large-city startup exhaustion of index-buffer/index-array RID pools. Both pools now allow 4194304 resources with on-demand object/GPU allocation. A local city replay crossed the former ceiling without errors and released its index resources; two 270000-resource lifecycle cycles also passed. This correction does not establish an FPS improvement.

Retains optional NVIDIA DLSS Super Resolution through NGX for the Forward+ Vulkan renderer on Linux x86_64 and Windows x86_64. The matched editor/templates include release DLSS runtimes with their NVIDIA license and checksum provenance. SDK source and static libraries are not included in the archives. The source also builds without the optional SDK.

Includes capability queries, ordinary-rendering fallback, per-viewport accumulation state, motion-vector decoding and GPU-safe resource retirement. Existing scaling enum values are preserved. This does not enable frame generation or ray reconstruction.

Linux compilation, OpenGL/Vulkan non-RTX fallback images, resize/restoration checks, the GPU motion-vector decoder and SDK packaging integrity tests passed locally. These checks do not establish successful DLSS evaluation or a performance gain on RTX hardware. Real NVIDIA image quality, driver validation and frame-time measurements remain outstanding; the integration is experimental.

Retains the perspective occlusion far-plane correction. Includes a Linux editor and matched debug/release templates for Linux x86_64, Windows x86_64 and macOS Intel/Apple Silicon. macOS does not include NGX. Exact source revision, template version and artifact hashes are recorded in engine-build.json and SHA256SUMS.

Fork-specific development includes AI-generated and AI-assisted code, with an open contribution policy in CONTRIBUTING.md. No issues or pull requests are opened against official Godot. Android and iPad signing remain deferred.
