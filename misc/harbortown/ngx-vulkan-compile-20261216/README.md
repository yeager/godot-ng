# Vulkan/NGX targeted compilation — 2026-12-16

The pending static-archive relocation places NGX implementation/stubs in servers rather than drivers. Previously a full Linux Compatibility build validated the stub link, but the SDK/Vulkan path remained unchecked after this change.

This continuation uses the existing locked NVIDIA SDK revision9981c6350dc58c0ce21f024fd65e31e851c31689. Its missing Linux static archive was fetched by the existing SDK tool and checked against pinned SHA256d3c50bb0d9624fc35e502a8e929b8fc1e2b505017ebdb84c0d5b627e11a235df. Four SDK packaging tests pass. No vendor headers/binaries are copied to Git.

Actual SCons targeted builds exit0:
- SDK-enabled NGX backend, Vulkan=yes.
- Five Vulkan-enabled engine callers/shared units: renderer_scene_cull, DLSS effect, rendering_server_default, renderer_viewport, render_forward_clustered. Required generated shaders/FSR dependencies were also built.
- SDK-free NGX stubs, Vulkan=no. nm confirms public initialize exists with no vendor API references.

A separate `g++ -r` relocatable link of the SDK-enabled backend plus the pinned static library exits0 and resolves all13 referenced NVSDK_NGX APIs. This is **not a full engine link**: engine/platform/C++ dependencies remain outside this control. It does not by itself prove final archive order, runtime availability or RTX feature execution.

Engine source currently also contains the separate per-iteration GL lookup experiment; the manifest hashes exact relevant sources. No source was changed by these compile checks. The immutable cb5f light candidate and installed pinned engine remain unchanged. No engine distribution is produced or installed. Full SDK-enabled engine link, Vulkan runtime/driver checks, Windows/MSVC and macOS builds, extended game tests and controlled timing/memory remain open before adoption. Local hardware is AMD Renoir, so actual DLSS creation/evaluation is unverified.

Object files and partial linked object are reproducible cache artifacts only, retained under ~/.cache/harbortown-ngx-vulkan-objects-20261216. Existing SCons stamps will rebuild units as needed when changing configurations. Logs and source hashes are retained here; no release or push.

## Follow-up

The subsequent [full Linux SDK/Vulkan build and non-RTX fallback](../ngx-vulkan-full-20261216/README.md) now passes. That later evidence closes the Linux full-link and AMD fallback gates; full-city runtime, RTX, other platforms and performance acceptance remain open. The partial-build results above are retained as the earlier verification stage.
