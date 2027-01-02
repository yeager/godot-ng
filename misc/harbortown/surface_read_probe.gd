extends SceneTree
## Compare decoded geometry and packed LOD bytes at the index width boundary.

func _initialize() -> void:
	var mesh := ArrayMesh.new()
	var box := BoxMesh.new().surface_get_arrays(0)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box, [], {
		0.2: box[Mesh.ARRAY_INDEX].slice(0, 6),
		0.4: box[Mesh.ARRAY_INDEX].slice(0, 3),
	}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	for count in [65536, 65537]:
		var points := PackedVector3Array()
		points.resize(count)
		points[1] = Vector3.RIGHT
		points[2] = Vector3.UP
		points[count - 1] = Vector3.BACK
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, count - 1])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {
			0.5: PackedInt32Array([0, 2, count - 1]),
		})
	for index in mesh.get_surface_count():
		var raw := RenderingServer.mesh_get_surface(mesh.get_rid(), index)
		var combined := RenderingServer.mesh_surface_get_arrays_with_lods(mesh.get_rid(), index)
		assert(combined.vertex_count == raw.vertex_count)
		assert(combined.arrays == mesh.surface_get_arrays(index))
		assert(combined.lods == raw.get("lods", []))
		assert(combined.lods.size() == [0, 2, 1, 1][index])
		if index >= 2:
			var data: PackedByteArray = combined.lods[0].index_data
			if index == 2:
				assert(data.size() == 6 and data.decode_u16(4) == 65535)
			else:
				assert(data.size() == 12 and data.decode_u32(8) == 65536)
	print("Surface read passed for plain, compressed, 16-bit and 32-bit geometry.")
	quit()
