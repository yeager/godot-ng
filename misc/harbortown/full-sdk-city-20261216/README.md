# Full SDK engine: short city driving in two renderers — 2026-12-16

The immutable SDK/Vulkan-enabled Linux editor (SHA256466b52069d949db540387d24307f132e6674de7a63e7821d36adb05a724b2b92) now passes the existing normal-process city driving smoke in both Compatibility/OpenGL and Forward+/Vulkan on AMD Renoir. It remains uninstalled. This is a functional check, not an engine or renderer performance comparison.

Each renderer runs four independent six-second segments: daylight, night with blue lights, night without blue lights, daylight with blue lights. All game/child/physics/animation clocks run normally. The driver starts at the same road position per segment. Real-time traffic differs between runs, so frames, positions and screenshots are not paired comparisons. Adaptive graphics and three uniform caches are disabled, geometry proxy margin0, viewport960×600, vsync off, Dummy audio and fresh isolated save data. --baseline means uniform caches0, not an original engine binary.

## Result

Owned controller89534 and both launchers exit0. Binary and four guarded source files remain unchanged. The fixture only gains renderer, driver and DLSS capability metadata; all existing focus, clock, viewport, motion and minimum-frame gates are retained. The independent audit confirms actual drivers opengl3/vulkan, compiled DLSS backend=true and runtime supported=false, continuous focused frame records, preserved viewport/settings, changing blink-phase samples and real movement measured independently from recorded endpoints.

Compatibility: 310 frames across four segments, reported travel41.88/43.76/44.88/45.13m. Vulkan: 280 frames, travel44.84/44.88/44.94/38.41m. These counts describe coverage; they are not a benchmark. Startup focus/pause recovery occurred before the Compatibility capture. No focus loss/pause is accepted during recorded segments.

All eight final960×600screenshots were manually inspected: day/night streets, buildings and ambulance remain visible, blue contribution appears during lit phases, and no blanket cyan covering appears in these stills. Vulkan and Compatibility have different tone/lighting results; cross-renderer pixel equality is not asserted. Eight stills do not rule out every transient artifact. No ObjectDB/resource leak text or errors were found in either log.

## Remaining work

This closes a short SDK-enabled city smoke gate, not broad map/vehicle/long-session gameplay. Controlled CPU/GPU/memory experiments, extended driving and Windows/MSVC/macOS validation remain before adoption. The local AMD device does not execute NVIDIA DLSS. No FPS improvement, default renderer change, installation, push or release is claimed.

![Vulkan city at night with blue lights](vulkan/phase-1.png)
