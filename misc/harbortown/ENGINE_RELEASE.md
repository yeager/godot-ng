Godot-ng 4.8 RC 2, Harbortown engine build 2.

Adds optional NVIDIA DLSS Super Resolution through NGX for the Forward+ Vulkan renderer on Linux x86_64 and Windows x86_64. The matched editor/templates include release DLSS runtimes with their NVIDIA license and checksum provenance. SDK source and static libraries are not included in the archives. The source also builds without the optional SDK.

Includes capability queries, ordinary-rendering fallback, per-viewport accumulation state, motion-vector decoding and GPU-safe resource retirement. Existing scaling enum values are preserved. This does not enable frame generation or ray reconstruction.

Linux compilation, OpenGL/Vulkan non-RTX fallback images, resize/restoration checks, the GPU motion-vector decoder and SDK packaging integrity tests passed locally. These checks do not establish successful DLSS evaluation or a performance gain on RTX hardware. Real NVIDIA image quality, driver validation and frame-time measurements remain outstanding; the integration is experimental.

Retains the perspective occlusion far-plane correction. Includes a Linux editor and matched debug/release templates for Linux x86_64, Windows x86_64 and macOS Intel/Apple Silicon. macOS does not include NGX. Exact source revision, template version and artifact hashes are recorded in engine-build.json and SHA256SUMS.

Fork-specific development includes AI-generated and AI-assisted code, with an open contribution policy in CONTRIBUTING.md. No issues or pull requests are opened against official Godot. Android and iPad signing remain deferred.
