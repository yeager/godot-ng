extends SceneTree
## Compare sorted broad-phase hits across builds. Quantized bounds may give extra hits.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene := root.world_3d.scenario
	var mesh := BoxMesh.new()
	var boxes: Array[MeshInstance3D] = []
	var indices := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 52907
	var digests := [0, 0, 0]
	var hits := [0, 0, 0]
	for i in 256:
		var box := MeshInstance3D.new()
		box.mesh = mesh
		root.add_child(box)
		indices[box.get_instance_id()] = i
		boxes.append(box)
	for step in 48:
		for i in boxes.size():
			var box := boxes[i]
			if step % 8 == 0:
				box.position = Vector3(rng.randf_range(-10,10), rng.randf_range(-2,2), rng.randf_range(-10,10))
			else:
				box.position += Vector3(.21 if i % 2 else -.21, 0, .13)
			box.visible = (step + i) % 17 != 0
			box.force_update_transform()
		for query in 32:
			var region := AABB(Vector3(rng.randf_range(-12,10),-3,rng.randf_range(-12,10)),Vector3(3,6,3))
			var planes: Array[Plane] = []
			for axis: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
				planes.append(Plane(axis, axis.dot(region.end)))
				planes.append(Plane(-axis, -axis.dot(region.position)))
			var offset := Vector3(1.0, 5.0, -.75) if query % 2 else Vector3.UP * 5
			var start := region.get_center() - offset
			var end := region.get_center() + offset
			var results := [
				RenderingServer.instances_cull_aabb(region, scene),
				RenderingServer.instances_cull_convex(planes, scene),
				RenderingServer.instances_cull_ray(start, end, scene),
			]
			for kind in results.size():
				var ordered := PackedInt32Array()
				for id in results[kind]:
					var index: int = indices[id]
					if not boxes[index].visible or ordered.has(index):
						printerr("Hidden or duplicate hit ", index, " query type ", kind)
						quit(1)
						return
					ordered.append(index)
				for i in boxes.size():
					var box := boxes[i]
					if not box.visible or ordered.has(i):
						continue
					var bounds := box.transform * box.get_aabb()
					var overlap := bounds.intersects_segment(start, end) != null if kind == 2 else region.intersects(bounds)
					if overlap:
						printerr("Missed ", i, " at step ", step, " query type ", kind)
						quit(1)
						return
				ordered.sort()
				hits[kind] += ordered.size()
				digests[kind] = hash([digests[kind], ordered])
		await process_frame
	for kind in 3:
		print("BVH ", ["box", "convex", "ray"][kind], " queries 1536 hits ", hits[kind], " digest ", digests[kind])
	quit(1 if hits.has(0) else 0)
