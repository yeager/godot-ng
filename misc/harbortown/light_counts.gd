extends SceneTree
## Render adjacent instances sharing a shader with different light lists.

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() != "gl_compatibility":
		quit(2)
		return
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 5
	root.add_child(camera)
	var mesh := BoxMesh.new()
	var lights: Array[Light3D] = []
	for i in 3:
		var box := MeshInstance3D.new()
		box.mesh = mesh
		box.position = Vector3((i - 1) * 2, 0, -4)
		root.add_child(box)
		var light: Light3D
		if i == 1:
			var spot := SpotLight3D.new()
			spot.spot_range = 1.6
			light = spot
		else:
			var omni := OmniLight3D.new()
			omni.omni_range = 1.6
			light = omni
		light.light_color = [Color.RED, Color.GREEN, Color.BLUE][i]
		light.light_energy = 3
		light.position = box.position + Vector3.BACK * 1.3
		root.add_child(light)
		lights.append(light)
	var passed := true
	for mask in [7, 5, 0, 2, 7]:
		for i in 3:
			lights[i].visible = bool(mask & (1 << i))
		for frame in 4:
			await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.save_png("user://lights-%d.png" % mask)
		for i in 3:
			var point := camera.unproject_position(Vector3((i - 1) * 2, 0, -4))
			var color := image.get_pixelv(Vector2i(point))
			var contrast: float = color[i] - maxf(color[(i + 1) % 3], color[(i + 2) % 3])
			print(mask, " ", i, " ", color)
			passed = passed and (contrast > .1 if lights[i].visible else absf(contrast) < .02)
	quit(0 if passed else 1)
