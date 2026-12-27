extends SceneTree

# The same visible quad uses four triangles at full detail and two in its LOD.
func _initialize() -> void:
	check.call_deferred()


func visible_triangles() -> int:
	for frame in 5:
		await process_frame
		await RenderingServer.frame_post_draw
	return RenderingServer.viewport_get_render_info(root.get_viewport_rid(),
			RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)


func check() -> void:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() != "gl_compatibility":
		printerr("Run with a graphical Compatibility renderer.")
		quit(2)
		return
	var camera := Camera3D.new()
	camera.position.z = 5.0
	root.add_child(camera)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(-0.4, -0.4, 0), Vector3(-0.4, 0.4, 0),
		Vector3(0.4, 0.4, 0), Vector3(0.4, -0.4, 0), Vector3.ZERO])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 4, 1, 2, 4, 2, 3, 4, 3, 0, 4])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [],
			{0.00001: PackedInt32Array([0, 1, 2, 0, 2, 3])})
	var single := MeshInstance3D.new()
	single.mesh = mesh
	root.add_child(single)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = 6
	for i in multi.instance_count:
		multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(i - 2.5, 0, 0)))
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = multi
	root.add_child(batch)
	var failed := false
	for threshold in [1.0, 0.0]:
		root.mesh_lod_threshold = threshold
		single.show()
		batch.hide()
		var unit := await visible_triangles()
		var expected := 2 if threshold > 0 else 4
		print("Threshold ", threshold, " single ", unit)
		if unit != expected:
			failed = true
		single.hide()
		batch.show()
		for count in [1, 6, 0, 3, -1]:
			multi.visible_instance_count = count
			var total := await visible_triangles()
			var copies: int = multi.instance_count if count == -1 else count
			print("Copies ", copies, " triangles ", total, " expected ", expected * copies)
			if total != expected * copies:
				failed = true
	quit(1 if failed else 0)
