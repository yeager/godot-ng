extends SceneTree
## Measure draw span including directional shadows with stationary layer-zero geometry.
## Add -- --out-of-range to exercise range rejection on visible layers.
## Run with a real renderer, VSync off, fixed FPS and a blank project.

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	var camera := Camera3D.new()
	root.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.directional_shadow_max_distance = 60
	root.add_child(sun)
	var mesh := BoxMesh.new()
	var anchor := MeshInstance3D.new()
	anchor.mesh = mesh
	anchor.position.z = -4
	root.add_child(anchor)
	var limited := "--out-of-range" in OS.get_cmdline_user_args()
	var instances: Array[RID] = []
	var scenario := root.world_3d.scenario
	for i in 24000:
		var rid := RenderingServer.instance_create2(mesh.get_rid(), scenario)
		if limited:
			RenderingServer.instance_geometry_set_visibility_range(rid, 0, 2, 0, 0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
		else:
			RenderingServer.instance_set_layer_mask(rid, 0)
		var pos := Vector3((i % 80 - 40) * .2, (i / 80 % 30 - 15) * .2, -5 - (i / 2400) * 2)
		RenderingServer.instance_set_transform(rid, Transform3D(Basis.IDENTITY, pos))
		instances.append(rid)
	var passed := true
	for cascades in [0, 1, 4, 0]:
		sun.shadow_enabled = cascades > 0
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if cascades == 4 else DirectionalLight3D.SHADOW_ORTHOGONAL
		var samples := PackedFloat64Array()
		for frame in 110:
			await RenderingServer.frame_pre_draw
			var started := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			if frame < 10:
				continue
			samples.append((Time.get_ticks_usec() - started) * .001)
			var visible := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			var shadows := root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			passed = passed and visible == 1 and (shadows == 0 if cascades == 0 else shadows > 0 and shadows <= cascades)
		samples.sort()
		print("Draw span cascades ", cascades, " median ms ", (samples[49] + samples[50]) * .5, " p95 ", samples[94])
		passed = passed and samples[49] > 0
	for rid in instances:
		RenderingServer.free_rid(rid)
	quit(0 if passed else 1)
