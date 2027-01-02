# Static surface reads in Compatibility

A mesh read can force OpenGL to wait for work in flight. Projects that build distant geometry at runtime may read hundreds of small surfaces per vehicle, often only once. Keeping the original packed upload avoids the first readback as well as later ones.

Set `rendering/gl_compatibility/static_mesh_cache_mib` in the project before launch. The default is zero. Only the OpenGL Compatibility renderer uses the setting. The project can restrict it to a tested platform with a feature override such as `.linux`.

Eligible surfaces have up to 64 KiB of vertex, attribute, index and detail level data combined. Dynamic uploads, skin buffers and blend shapes bypass the cache. Uploads share the existing copy-on-write vectors. The renderer keeps live metadata and uses the vertex data from before GL padding. All region updates discard the entry. Removing a surface returns its budget, including when a whole mesh is cleared. A cache miss uses the original GL path.

The budget covers packed payloads, with additional bookkeeping and allocator costs. Upload order determines which entries fit. The limit can fill before the last vehicle loads. Larger limits can increase resident memory even when the frame rate stays unchanged. Measure real routes before enabling it.

## Verification

Run the editor with a test project containing the following setting.

```ini
[rendering]
gl_compatibility/static_mesh_cache_mib=256
```

From the engine checkout, supply the project path and run the probes with a display.

```sh
for probe in static_mesh_cache_probe surface_read_probe
do
    bin/godot.linuxbsd.editor.x86_64 --path "$PROJECT" --rendering-method gl_compatibility --script "$PWD/misc/harbortown/$probe.gd"
done
```

Check for both success messages and any assertion errors. Repeat with the budget set to zero. The first probe updates vertices, attributes and indices independently and compares an adjacent surface after each change. A normals-only upload checks GL padding against the buffer after invalidation. The second probe covers compressed geometry and both index widths.
