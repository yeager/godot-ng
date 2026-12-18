extends SceneTree
## Use GodotPhysics3D, not Jolt, and fixed 60 FPS.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if ProjectSettings.get_setting("physics/3d/physics_engine") != "GodotPhysics3D":
		quit(2)
		return
	var plane := PlaneMesh.new()
	plane.size = Vector2(4,4)
	plane.subdivide_width = 7
	plane.subdivide_depth = 7
	var cloth := PhysicsServer3D.soft_body_create()
	PhysicsServer3D.soft_body_set_space(cloth, root.world_3d.space)
	PhysicsServer3D.soft_body_set_mesh(cloth, plane.get_rid())
	for corner in [0,8,72,80]:
		PhysicsServer3D.soft_body_pin_point(cloth, corner, true)
	var hits := 0
	var digest := 0
	var low := 0.0
	for tick in 90:
		await physics_frame
		var point := PhysicsServer3D.soft_body_get_point_global_position(cloth,40)
		low = minf(low, point.y)
		for x in [-.47,.07,.53]:
			var pos := Vector3(x,0,.13)
			var query := PhysicsRayQueryParameters3D.create(pos + Vector3.UP*5, pos + Vector3.DOWN*5)
			var hit := root.world_3d.direct_space_state.intersect_ray(query)
			if not hit.is_empty() and hit.rid == cloth:
				hits += 1
				digest = hash([digest, roundi(hit.position.y * 100000)])
	PhysicsServer3D.free_rid(cloth)
	print("Cloth hits ", hits, " digest ", digest, " lowest centre ", low)
	quit(0 if hits == 270 and low < -.01 else 1)
