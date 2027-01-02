# Compatibility primitive counts for instanced geometry

The GLES3 LOD path counted a MultiMesh surface once regardless of visible copies. The non-LOD path also counted a zero-copy batch once. Both counters now use the visible instance count, preserving the negative sentinel for ordinary single meshes. This changes statistics only.

Run the graphical regression from the engine root with an isolated user profile.

```sh
bin/godot.linuxbsd.editor.x86_64 --path misc/harbortown --resolution 960x600 --rendering-method gl_compatibility --script res://multimesh_primitives_probe.gd
```

On AMD Linux, build 2 (26443087b) and unmodified fork 15940af3c5 reported two triangles for six two-triangle LOD quads. The corrected editor reported twelve. Both detail settings passed single-mesh, one, six, zero, three and all-visible checks. This probe checks the visible pass. It does not measure FPS. Recheck historical LOD primitive comparisons involving MultiMesh before using them to choose a batching strategy.
