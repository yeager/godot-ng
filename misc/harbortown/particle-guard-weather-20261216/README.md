# Actual weather rendering with particle guard — 2026-12-16

Immutable uninstalled24b6ab59 Linux SDK/Vulkan candidate. Existing shelter and full-game tram scenarios reused, fresh saves, fixed60Hz simulation. These are correctness tests, not FPS benchmarks. No production game/asset/translation change.

## Results

| Backend | Small shelter (unprotected / sheltered / unrelated central pixels) | Actual tram interior (unprotected / sheltered / resumed) | Outdoor particles |
|---|---|---|---|
| Compatibility/OpenGL |1543 /0 /1550|95 /0 /0|All stages positive|
| Forward+/Vulkan |1544 /0 /1551|95 /0 /0|All stages positive|

Small512×512 images independently recounted; all outside counts>1000. Actual game1920×1080 uses real rain/snow emitters, original weather materials and14tram shelters; diagnostic-only magenta tint and6000particles/emitter (five times normal) distinguish precipitation from furnishings. Existing unprotected/protected aisle/window-region gates remain unchanged. Actual tram images independently recounted; all six final/unprotected/resumed images reviewed in contact sheet plus full-size GL sheltered/unprotected views. This covers the tested regions and geometric carriage/joint/cab checks, not every interior pixel or universal weather visuals.

Optional --pause-resume-check adds: actual game pause setter stops emitter speed,16-frame readback drain then exact held AABB equality; global Engine.time_scale0 with the paused bounds held; unpause at global0 and explicitly simulate.5seconds on BOTH emitters; finite populated GPU bounds and actual advancement; restore global1 and verify renewed movement. Both renderers pass. Bounds are serialized as rounded diagnostic strings; full-precision equality/finite/volume checks are assertions in retained executed GDScript. Independent Python audit also checks parsed finite/nonempty bounds and stage progression.

Owned24088(GLsmall),52421(GLgame),86997(Vulkansmall),68878(Vulkangame) all terminal0/collected. Both independent audits exit0. Driver strings explicitly confirm OpenGL versus Vulkan1.4.354 Forward+ on AMD Renoir; folder names are not renderer evidence. Guarded executed test/main/weather source hashes unchanged; engine source/binary identity retained.

One mistakenly configured extra GL run was named “vulkan”; it completed0 before cancellation inspection, is explicitly EXCLUDED and does not count as Vulkan coverage. Correct distinct Forward+ Vulkan commands/results above replace it. The optional pause test is an extension of the existing scenario; default behavior retained and no duplicate world harness created.

No RTX, Windows/macOS, DLSS runtime, temporal artifact guarantee, FPS or installation/adoption claim. Remaining platform/performance gates stay open. No commit/push/release.
