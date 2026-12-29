# Optional XeSS Super Resolution

The backend targets Windows x86-64, Vulkan and Forward+. It uses the [Intel XeSS SDK 3.0.2](https://github.com/intel/xess/tree/8fe81bdbbaf00b3c1b733fd0d830c333dc84e6f0). Keep the checkout outside the engine. Resolve Git LFS files before verifying. The SDK helper checks header, runtime and notice hashes. Review the [Intel license](https://github.com/intel/xess/blob/8fe81bdbbaf00b3c1b733fd0d830c333dc84e6f0/LICENSE.txt) before redistribution.

From the engine root, with the SDK path in `XESS_SDK`, run

```sh
python3 misc/harbortown/xess_sdk.py "$XESS_SDK"
scons platform=windows arch=x86_64 target=template_release vulkan=yes xess_sdk_path="$XESS_SDK"
python3 misc/harbortown/xess_sdk.py "$XESS_SDK" --stage bin
```

For exports, stage the DLL and notices in the exported executable's directory as well. Without the build option, the driver has no Intel SDK dependency.

In a single-view Forward+ viewport, check `RenderingServer.is_xess_supported()` before selecting `Viewport.SCALING_3D_MODE_XESS`. Test with a 0.5 or 0.667 scale and then change the window size. The backend chooses the closest quality setting within the SDK's reported resolution limits. It uses reversed depth and low-resolution motion vectors following the [integration guide](https://github.com/intel/xess/blob/8fe81bdbbaf00b3c1b733fd0d830c333dc84e6f0/doc/xess_sr_developer_guide_english.md). Unsupported sizes and failed dispatches retain the renderer's spatially scaled output.

For GPU verification, inspect a capture for an XeSS dispatch and successful copy to the viewport. Check still frames, moving edges, camera cuts, resize and shutdown with validation enabled. Repeat with the DLL absent to verify fallback. A successful capability query alone only proves that the SDK created a context.
