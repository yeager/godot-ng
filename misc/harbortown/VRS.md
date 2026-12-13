# VRS conversion and script capabilities

Godot-ng keeps the documented input palette: per-axis bytes `0`, `85`, `170`, `255` represent fragment sizes `1`, `2`, `4`, `8`. The Vulkan fragment-shading-rate path decodes this logarithmic palette independently of the hardware's maximum size. Previously multiplying by the maximum exponent (2) made `85` decode to exponent 0, so a documented 2x2 request remained 1x1; `170` became 2x2 instead of 4x4.

The fragment-density-map path now writes reciprocal sizes (1, 1/2, 1/4, 1/8), rather than subtracting the palette color from 1. Its UNORM8 output has the expected quantization. Existing shading-rate maximum-size and 2:1 aspect handling remain in place. No renderer defaults change.

`RenderingDevice.SUPPORTS_ATTACHMENT_VRS` and `SUPPORTS_MULTIVIEW` are now bound to scripts at their existing enum values 2 and 0. Query actual device support with `has_feature()`; Metal rasterization rate maps have the separate existing `SUPPORTS_RASTERIZATION_RATE_MAP` flag. No GPU vendor-name assumption is needed.

## Verification

`vrs_palette_probe.gd` loads the actual production vertex/fragment shader, compiles it, renders all 16 palette pairs into ordinary offscreen targets, and reads back the result. It covers integer shading-rate and normalized-density outputs with one and two views; the second view reverses the input X palette to catch layer mix-ups. All 96 output pixel pairs pass on local RADV Renoir. The old production shader fails the same probe at the first incorrect requested rate. The corrected native cache build compiles, exposes the capability names and repeats the GPU probe successfully. That cache binary is not a tagged/pinned engine release.

```sh
# Use a fresh XDG_DATA_HOME and a graphical Vulkan display.
godot-ng --audio-driver Dummy --rendering-method forward_plus --rendering-driver vulkan \
  --path misc/harbortown --script res://vrs_palette_probe.gd -- --require-capabilities
python3 -m unittest discover -s misc/harbortown -p test_windows_runtime.py
```

The palette probe does not require attachment VRS hardware. It verifies conversion, not actual coarsened scene shading, game quality, timing, XR headset output or a particular GPU's supported shading rates. These remain separate hardware acceptance gates. Linux CI runs the same production-shader probe and checks logged errors, not just its final message.

## Sources

- [Godot VRS palette and usage](https://docs.godotengine.org/en/latest/tutorials/3d/variable_rate_shading.html)
- [Godot Viewport texture palette](https://docs.godotengine.org/en/latest/classes/class_viewport.html#class-viewport-property-vrs-texture)
- [Vulkan fragment shading rate](https://docs.vulkan.org/spec/latest/chapters/primsrast.html#primsrast-fragment-shading-rate)
- [Vulkan fragment density map](https://docs.vulkan.org/refpages/latest/refpages/source/VK_EXT_fragment_density_map.html)

Windows export-template packaging also now verifies both pinned Direct3D 12 DLLs and includes their complete Microsoft runtime license/provenance inside the template archive. `test_windows_runtime.py` rejects missing, additional, modified or symlinked DLLs and modified notices. This is package integrity, not Windows GPU execution.
