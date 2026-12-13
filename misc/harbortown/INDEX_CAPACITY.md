# Index-resource capacity

RenderingDevice's thread-safe RID owners ordinarily allow about 262144 objects per pool. Mesh surfaces and their LODs each require an index buffer and index array. A large city can legitimately cross this count during startup even when its settled count is slightly lower.

The index-buffer and index-array pools now allow 4194304 objects, matching the scale of the scene-instance ceiling. The allocator reserves chunk-pointer tables for that ceiling; object chunks and GPU buffers still allocate on demand. This is not a GPU-memory reservation and does not guarantee that any hardware can hold four million actual buffers. Other memory/driver limits still apply. The two pools have diagnostic names so exhaustion identifies the resource type.

## Local verification

A diagnostic build reproduced index-buffer exhaustion in the original game scene. Its attached and shadow meshes alone declare 61976 base index buffers and 197213 LOD buffers. With the larger pools, the actual Forward+ Vulkan city replay reached 262165 index buffers and 262169 arrays, passed settings/seven-language and three daytime-image checks, and finalized with zero remaining index buffers/arrays and zero tracked buffer bytes. This was on Radeon/RADV Renoir with a local engine build; Windows and wider scene lifetime coverage remain pending.

The standalone fixture allocates 270000 initialized buffers and arrays twice, frees them and synchronizes delayed disposal. It checks tracked buffer bytes against the original baseline after each cycle. Both cycles passed on actual Vulkan; diagnostic finalization also reported zero resources. This verifies the exercised lifecycle, not every possible allocation failure or driver cache behavior. No FPS improvement is claimed.

Run with a graphical Vulkan device and a fresh user-data directory:

```sh
XDG_DATA_HOME=/absolute/path/to/fresh-test-profile godot-ng --audio-driver Dummy --rendering-method forward_plus --rendering-driver vulkan --path misc/harbortown --script res://index_capacity_probe.gd
```

The fixture requires a debug template with path overrides enabled, or an editor build. It deliberately exceeds the former ceiling and is expected to fail on engines with the old pool capacity. It allocates real GPU resources; run it separately from performance measurements.
