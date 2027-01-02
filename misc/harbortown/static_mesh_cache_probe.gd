extends SceneTree
## Exercise independently invalidated uploads on the Compatibility renderer.

func _initialize() -> void:
	var rs := RenderingServer
	var mesh := ArrayMesh.new()
	var box := BoxMesh.new().surface_get_arrays(0)
	var lod := {0.25: box[Mesh.ARRAY_INDEX].slice(0, 6)}
	for i in 4:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box, [], lod)
	var rid := mesh.get_rid()
	var original := rs.mesh_get_surface(rid, 0)
	for i in 3:
		var expected := original.duplicate(true)
		var field: String = ["vertex_data", "attribute_data", "index_data"][i]
		var bytes: PackedByteArray = expected[field]
		var patch := bytes.slice(0, 4)
		patch[0] = patch[0] ^ 1
		bytes[0] = patch[0]
		expected[field] = bytes
		assert(rs.mesh_get_surface(rid, i) == original)
		match i:
			0: rs.mesh_surface_update_vertex_region(rid, i, 0, patch)
			1: rs.mesh_surface_update_attribute_region(rid, i, 0, patch)
			2: rs.mesh_surface_update_index_region(rid, i, 0, patch)
		assert(rs.mesh_get_surface(rid, i) == expected)
		assert(rs.mesh_get_surface(rid, 3) == original)
	mesh.clear_surfaces()
	# ArrayMesh generates missing tangents. Use the raw API for a normals-only buffer.
	var raw := rs.mesh_create()
	var padded := original.duplicate(true)
	padded.format &= ~Mesh.ARRAY_FORMAT_TANGENT
	var data: PackedByteArray = original.vertex_data.slice(0, original.vertex_count * 12)
	for i in original.vertex_count:
		var offset: int = original.vertex_count * 12 + i * 8
		data.append_array(original.vertex_data.slice(offset, offset + 4))
	padded.vertex_data = data
	rs.mesh_add_surface(raw, padded)
	assert(rs.mesh_get_surface(raw, 0) == padded)
	rs.mesh_surface_update_vertex_region(raw, 0, 0, data)
	assert(rs.mesh_get_surface(raw, 0) == padded)
	rs.free_rid(raw)
	print("Upload invalidation passed for vertices, attributes, indices and padded normals.")
	quit()
