extends SceneTree

var checks := 0

func _initialize() -> void:
	run.call_deferred()

func contains_part(part: MeshInstance3D, point: Vector3) -> bool:
	var ids := RenderingServer.instances_cull_aabb(AABB(point - Vector3.ONE * .01, Vector3.ONE * .02), part.get_world_3d().scenario)
	return part.get_instance_id() in ids

func check_bounds(part: MeshInstance3D, local_bounds: AABB) -> void:
	var world_bounds := part.global_transform * local_bounds
	for axis in 3:
		for direction in [-1, 1]:
			var point := world_bounds.get_center()
			point[axis] += direction * world_bounds.size[axis] * .4
			assert(contains_part(part, point), "Updated world bound lost its expected interior")
			checks += 1
	assert(not contains_part(part, world_bounds.get_center() + Vector3(1000, 1000, 1000)), "Remote query unexpectedly contains part")
	checks += 1

func run() -> void:
	var scene := Node3D.new()
	root.add_child(scene)
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(12, 2, 2)
	part.mesh = mesh
	scene.add_child(part)
	await process_frame
	for pose in 24:
		part.position = Vector3(pose * 30, pose % 3, 0)
		part.rotation = Vector3(.1 * pose, .17 * pose, .07 * pose)
		part.scale = Vector3(1 + .03 * pose, .8, 1.2)
		await process_frame
		check_bounds(part, mesh.get_aabb())
	mesh.size = Vector3(2, 18, 8)
	await process_frame
	check_bounds(part, mesh.get_aabb())
	var custom := AABB(Vector3(-20, -10, -5), Vector3(40, 20, 10))
	part.custom_aabb = custom
	await process_frame
	check_bounds(part, custom)
	part.extra_cull_margin = 8
	await process_frame
	check_bounds(part, custom.grow(8))
	part.custom_aabb = AABB()
	part.extra_cull_margin = 0
	await process_frame
	check_bounds(part, mesh.get_aabb())
	var replacement := BoxMesh.new()
	replacement.size = Vector3(3, 6, 15)
	part.mesh = replacement
	await process_frame
	check_bounds(part, replacement.get_aabb())
	print("Rigid mesh world bounds, resource resize, custom bounds, margin reset and mesh replacement verified: ", checks)
	quit()
