# Optional Vulkan upscalers

Use Forward+ with a single view. Build with SDKs outside the checkout. The default build needs no vendor headers. Select a mode only when the corresponding RenderingServer query returns true on the active device.

| Viewport mode | Runtime query | Build option |
| --- | --- | --- |
| 7, XESS | is_xess_supported() | xess_sdk_path pointing at [XeSS 3.0.2](https://github.com/intel/xess/releases/tag/v3.0.2) |
| 8, FIDELITYFX | is_fidelityfx_supported() | fidelityfx_sdk_path pointing at Kits/FidelityFX from [FSR SDK 2.4](https://github.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/releases/tag/v2.4.0) |
| 9, DLSS_RR | is_dlss_rr_supported() | ngx_sdk_path as described in [DLSS](DLSS.md) with the [NVIDIA](https://github.com/NVIDIA/DLSS) reconstruction runtime |

XeSS and FidelityFX target Windows x86_64 Vulkan. Use the vendor Vulkan runtime files alongside the executable and observe the SDK licenses. Built-in FSR 1 and 2 and NVIDIA Super Resolution retain their existing numeric modes. No frame generation is requested.

## Reconstruction input contract

The raster scene alone cannot supply ray-traced data. A compositor must write noisy ray-traced color into the internal color buffer before temporal scaling. Keep camera depth, pixel motion, projection and jitter consistent with the guides. Call RenderSceneBuffersRD.set_ray_reconstruction_guides every frame before upscaling. Pass linear diffuse and specular albedos, signed world normal with linear roughness, and world-space specular hit distance (maximum finite value for sky) as described in the class reference. Supply independent sampleable textures and retain them through GPU execution. Guides are consumed once. Missing guides discard temporal history and preserve a scaled color image.

## Verification

A successful SDK-free build only checks fallback behavior. Verify each vendor path with its matching runtime, device and driver. Inspect vendor evaluation results, GPU validation messages and captures during motion, camera cuts, resize and viewport destruction. A visible image by itself cannot prove vendor execution because the renderer prepares a fallback before the callback.

## Staging and test scope

Use the [XeSS staging instructions](xess_sdk.md). For AMD, run `python3 misc/harbortown/fidelityfx_sdk.py /path/to/Kits/FidelityFX --stage /path/to/windows-export`. For NVIDIA, add `--ray-reconstruction` to the SDK preparation command. Keep optional runtimes separate from Super Resolution-only exports.

The experimental integration passed Linux editor builds with and without NGX, five NGX SDK tests and Linux software Vulkan fallback captures at three sizes. OpenGL fallback also passed with NGX compiled. XeSS and FidelityFX passed Windows x64 object cross-compilation and staging checks. Hardware execution, full Windows linking, performance and reconstructed image quality remain unverified.

## Compiled-backend queries

`RenderingServer.has_dlss_support()`, `has_xess_support()` and `has_fidelityfx_support()` report what the build contains on any renderer, including OpenGL and headless. The matching `is_*_supported()` methods report the active Forward+ Vulkan device. Run [upscaler_query_probe.gd](upscaler_query_probe.gd) with the expected backends as arguments, for example

```sh
godot-ng --headless --script misc/harbortown/upscaler_query_probe.gd -- xess fidelityfx
```

On a Linux build without vendor SDKs the probe passed with no expected backends and failed, as intended, when told to expect XeSS. Builds containing the XeSS or FidelityFX SDK have not run it.
