# Optional NVIDIA DLSS Super Resolution

The godot-ng 4.8 branch implements DLSS Super Resolution through NVIDIA NGX on desktop Vulkan (Linux x86_64 and Windows x86_64 with MSVC). It does not implement frame generation or ray reconstruction. The engine's existing scaling values remain stable: Nearest is 5, DLSS is 6.

## Build and runtime files

The SDK stays outside the source tree. No NVIDIA SDK headers or binaries are committed here. `dlss_sdk.json` pins the official [NVIDIA/DLSS](https://github.com/NVIDIA/DLSS) revision and SHA256 hashes. The SDK and its runtime retain the [NVIDIA RTX SDK license](https://github.com/NVIDIA/DLSS/blob/9981c6350dc58c0ce21f024fd65e31e851c31689/LICENSE.txt).

Linux example:

```sh
python3 misc/harbortown/dlss_sdk.py --platform linuxbsd --output /absolute/cache/ngx-sdk --stage-runtime bin
scons platform=linuxbsd target=editor ngx_sdk_path=/absolute/cache/ngx-sdk
```

Windows builds use `--platform windows` and an absolute SDK cache path passed as `ngx_sdk_path=...`. Use MSVC and the matching static or dynamic CRT configuration. Build without `ngx_sdk_path` for an SDK-free engine; the capability methods then report no compiled backend and requested DLSS viewports fall back safely. Debug template tests require `disable_path_overrides=no` to use `--path` and `--script`.

Keep the staged release runtime, `NVIDIA-DLSS-LICENSE.txt` and `NVIDIA-DLSS-PROVENANCE.json` beside the executable. CI stages these in the Linux editor archive and under `templates/dlss/linuxbsd` / `templates/dlss/windows` for game exports. The SDK is optional and separately licensed; the fork's MIT license does not relicense NVIDIA components.

## Availability and fallback

`RenderingServer.has_dlss_support()` reports the compiled backend. `RenderingServer.is_dlss_supported()` reports the initialized NGX Super Resolution capability for the active Forward+ Vulkan device and driver. OpenGL, Mobile, Metal, D3D12, non-RTX hardware, unavailable runtimes and unsupported multiview configurations use the ordinary scaling path. A compiled enum or an NVIDIA vendor string alone does not establish runtime support.

The game can offer the choice on an NVIDIA desktop while currently using OpenGL. Selecting it stores Forward+ and Vulkan for the next launch, including the Windows driver override. After restart the real NGX capability query determines activation. Missing support restores ordinary graphics without overwriting the saved request. A later NGX creation/evaluation failure disables runtime availability; the game exits the temporal path on its next update.

The renderer decodes missing camera motion vectors into a separate texture, preserving the original velocity buffer. Per-frame callback data retains its context. External SDK allocations retire after GPU frame fences, and engine shutdown submits outstanding callbacks and drains GPU work before teardown. Size changes create new accumulation state; large camera cuts reset accumulation. A prefilled spatial fallback is always available, and failed NGX output is never published.

## Verification status

Local Linux compilation passes with the SDK and without it. Immutable texture snapshots, queued callback cleanup and GPU retirement compile in the SDK-enabled build. The system Vulkan loader resolution is exercised successfully on the local non-RTX Vulkan device. Both real OpenGL and Vulkan non-RTX probes pass three size configurations with exact fallback/restoration images. The Vulkan GPU motion-decoder test passes an odd 13x9 extent, static camera and translated reprojection while preserving source vectors. Game tests cover portable saved settings, Vulkan selection, unavailable hardware and recovery without losing the saved selection.

Windows/macOS CI and real game checks against the published matched engine artifacts are still pending. Actual NVIDIA feature creation/evaluation, RTX image quality, driver validation and frame-time improvements remain unverified. Do not describe the non-RTX fallback tests as working DLSS or a proven RTX performance gain.

Probe commands (use a fresh XDG_DATA_HOME and a graphical display):

```sh
python3 -m unittest discover -s misc/harbortown -p test_dlss_sdk.py
godot-ng --rendering-method gl_compatibility --path misc/harbortown --script res://dlss_probe.gd -- --output=/absolute/cache/dlss-gl
godot-ng --rendering-method forward_plus --rendering-driver vulkan --path misc/harbortown --script res://dlss_probe.gd -- --output=/absolute/cache/dlss-vulkan
```

No issues or pull requests are opened against official Godot. Fork collaboration follows [CONTRIBUTING.md](../../CONTRIBUTING.md).

## Additional full-build evidence — 2026-12-16

[Full Linux SDK/Vulkan editor link and non-RTX fallback](ngx-vulkan-full-20261216/README.md) now passes after the NGX archive relocation. Both renderer probes, GPU motion decoding and saved game settings pass on AMD hardware. Actual NVIDIA feature execution, candidate platform builds and performance remain unverified.
