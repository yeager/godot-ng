# Full Linux SDK/Vulkan build and non-RTX fallback — 2026-12-16

A complete Linux editor build now links with Vulkan and the locked NVIDIA SDK after the NGX implementation/stub archive relocation. Current source includes both the stable light-selection correction and the separate per-iteration GL lookup experiment. This binary is **not installed or accepted as an FPS improvement**.

## Build evidence

SCons configuration and exact source hashes are in build-manifest.json: Linux x86_64 editor, debug_symbols=no, lto=none, Vulkan=yes, pinned external ngx_sdk_path. Full j4 build session46795 exits 0 with unchanged source hashes. Immutable binary SHA256: 466b52069d949db540387d24307f132e6674de7a63e7821d36adb05a724b2b92; size 155,440,448 bytes. The binary and NVIDIA files remain cache artifacts, not repository files. Archive inspection confirms exactly one ngx_dlss object in libservers and none in libdrivers, avoiding a stale driver-archive member masking the relocation.

The preceding j2 build was deliberately interrupted after checking spare CPU/RAM, then continued with four jobs and the completed SCons objects. Its exit 2 is recorded separately and is not described as successful or as a compiler failure. The j4 continuation took 23 minutes 41 seconds; this is build duration, not a game performance metric. See interrupted-build-manifest.json and parallelism-change.json.

## Runtime and independent audit

The owned post-build controller 28339 only started probes after the actual build's clean exit and immutable binary check. Three launcher processes exit 0 with fresh isolated user data: Compatibility fallback, Forward+/Vulkan fallback, and the game's headless DLSS settings scenario. All uniform caches and geometry proxy margin were0. Dummy audio was used. Exact commands, actual child PIDs and times are in status.json. Runtime/license/provenance files were verified before staging beside the private cache binary; no vendor SDK headers or binaries are included here.

The independent audit passes 18 images across both renderers and three viewport sizes (640×480,653×489,640×480). All 12 within-renderer DLSS-fallback/restoration comparisons are pixel-identical. Each reference has 4,900 / 5,183 / 4,900 positive red-object pixels, excluding an empty/black false pass. The odd-sized Compatibility and Vulkan images were manually inspected: a red box appears against a dark background, with no clipping. Cross-renderer image equality is not asserted.

Vulkan log confirms the system Vulkan loader was resolved. The GPU motion-decoder test passes an odd 13×9 extent, static camera and translated reprojection while preserving source vectors. The game settings scenario confirms Vulkan restart selection, saved request preservation and fallback/recovery. Pre/post binary, engine-source, probe and game-settings source guards pass. audit.json and the executed audit/source snapshots retain the controls. The audit was executed from its original cache location; its local-path guards identify the exact tested checkout.

## Limits and remaining gates

Hardware: AMD Renoir, Mesa 26.2.4. The backend reports compiled=true and runtime supported=false in both renderers. The NVIDIA runtime is staged but the source rejects this non-NVIDIA device before NVIDIA feature initialization. This proves safe fallback and system Vulkan-loader resolution, **not RTX feature creation/evaluation, DLSS image quality or frame generation**.

The probes render a static test object; they are not full-city Vulkan gameplay, long-session, performance or memory tests. Windows/MSVC and macOS builds remain unverified for this candidate. The earlier short city driving smoke used the separate SDK-free cb5f binary. No engine distribution is produced, installed, pushed or released. Installed engine SHA256 remains bf9563e2ba546cf18d3a38067ff3a1219ae1eeecd4a538afbc3c03ddd9a83b65.

![Vulkan unsupported-device fallback at odd viewport size](vulkan/1-dlss.png)
