extends SceneTree
## Move small boxes inside larger neighbours. Force pending instance updates
## using an empty query outside the grid. Include transform submission time.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene := root.world_3d.scenario
	var mesh := BoxMesh.new()
	var boxes: Array[RID] = []
	var poses: Array[Vector3] = []
	var outside := AABB(Vector3(-10,-10,-10),Vector3.ONE)
	for i in 4096:
		var position := Vector3((i % 64) * 8, (i / 64) * 8, 1)
		poses.append(position)
		for scale_factor in [5, 1]:
			var box := RenderingServer.instance_create2(mesh.get_rid(), scene)
			RenderingServer.instance_set_transform(box, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale_factor), position))
			boxes.append(box)
	RenderingServer.instances_cull_aabb(outside, scene)
	var times := PackedInt64Array()
	for step in 110:
		var offset := Vector3.RIGHT * (.75 if step % 2 else -.75)
		var start := Time.get_ticks_usec()
		for i in poses.size():
			RenderingServer.instance_set_transform(boxes[i*2+1], Transform3D(Basis.IDENTITY, poses[i] + offset))
		RenderingServer.instances_cull_aabb(outside, scene)
		if step >= 10:
			times.append(Time.get_ticks_usec() - start)
	times.sort()
	print("Contained motion median us ", (times[49] + times[50]) * .5, " p95 ", times[94])
	for box in boxes:
		RenderingServer.free_rid(box)
	quit()
