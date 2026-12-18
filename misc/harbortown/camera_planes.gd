extends SceneTree
## Rotate through six camera planes with scattered visible and distant boxes.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	var camera := Camera3D.new()
	root.add_child(camera)
	var mesh := BoxMesh.new()
	var boxes: Array[RID] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 751
	for i in 96000:
		var rid := RenderingServer.instance_create2(mesh.get_rid(), root.world_3d.scenario)
		var distance := rng.randf_range(3, 42) if i % 64 == 0 else rng.randf_range(70, 180)
		var point := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized() * distance
		RenderingServer.instance_set_transform(rid, Transform3D(Basis.IDENTITY, point))
		boxes.append(rid)
	for mode in [0,1,2]:
		match mode:
			0: camera.set_perspective(65,.3,35)
			1: camera.set_orthogonal(16,.3,35)
			2: camera.set_frustum(.3,Vector2(.05,-.02),.3,35)
		var counts := PackedInt32Array()
		var samples := PackedInt64Array()
		var pictures := PackedInt32Array()
		for frame in range(-12,120):
			camera.rotation = Vector3(sin(frame*.1)*.5, TAU*frame/120, .15)
			await RenderingServer.frame_pre_draw
			var start := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			if frame < 0:
				continue
			samples.append(Time.get_ticks_usec()-start)
			counts.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
			if frame % 15 == 0:
				pictures.append(hash(root.get_texture().get_image().get_data()))
		samples.sort()
		if counts[0] <= 0 or counts.count(counts[0]) == counts.size():
			quit(1)
			return
		print("Projection ", mode, " draws ",hash(counts)," images ",hash(pictures)," median us ",samples[60]," p95 ",samples[113])
	for rid in boxes:
		RenderingServer.free_rid(rid)
	quit()
