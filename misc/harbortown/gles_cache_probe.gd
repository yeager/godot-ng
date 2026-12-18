extends SceneTree
## Use a fresh profile and --verbose with Compatibility. Each tile has
## a distinct shader source. Quit immediately after the first readback.

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() != "gl_compatibility":
		quit(2)
		return
	var view := SubViewport.new()
	view.size = Vector2i(320, 320)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 16
	view.add_child(camera)
	var tile := QuadMesh.new()
	for i in 256:
		var material := ShaderMaterial.new()
		material.shader = Shader.new()
		material.shader.code = """shader_type spatial;
			uniform float level_%d = 0.6;
			void fragment() { EMISSION = vec3(level_%d, 0.1, 0.01); }""" % [i, i]
		var instance := MeshInstance3D.new()
		instance.mesh = tile
		instance.material_override = material
		instance.position = Vector3(i % 16 - 7.5, floori(i / 16.0) - 7.5, -2)
		view.add_child(instance)
	root.add_child(view)
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	var count := 0
	for y in 16:
		for x in 16:
			var pixel := image.get_pixel(x * 20 + 10, y * 20 + 10)
			if pixel.r > pixel.g and pixel.g > pixel.b:
				count += 1
	print("GLES3 cache tiles ", count, "/256")
	quit(0 if count == 256 else 1)
