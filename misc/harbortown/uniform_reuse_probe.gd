extends SceneTree
# Renders draws that share one shader program but differ in each per-draw uniform the
# Compatibility renderer may reuse. Run the same script on two engine builds and compare
# the images; they must be identical.
# Usage: godot-ng --display-driver x11 --rendering-method gl_compatibility \
#   --script misc/harbortown/uniform_reuse_probe.gd -- --output=/absolute/directory

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var output := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	if not output.is_absolute_path() or RenderingServer.get_current_rendering_method() != "gl_compatibility":
		printerr("Needs --output=/absolute/directory and the Compatibility renderer")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 600)

	var world := Node3D.new()
	root.add_child(world)
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.position = Vector3(0, 7, 13)
	camera.look_at(Vector3(0, 0, 0))
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(.1, .14, .2)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = .25
	world.add_child(environment)
	# The sun lights layer 1 only, so the layer mask uniform changes the image.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_cull_mask = 1
	world.add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(3, 2, 2)
	lamp.omni_range = 6
	lamp.light_color = Color(1, .4, .2)
	world.add_child(lamp)

	var image := Image.create(4, 4, false, Image.FORMAT_RGB8)
	for y in 4:
		for x in 4:
			image.set_pixel(x, y, Color.from_hsv((x + y * 4) / 16.0, .6, 1))
	var texture := ImageTexture.create_from_image(image)

	# One shader with an instance uniform covers the instance offset.
	var shader := Shader.new()
	shader.code = "shader_type spatial;\nuniform sampler2D art;\ninstance uniform vec4 tint : source_color = vec4(1.0);\nvoid fragment() { ALBEDO = texture(art, UV).rgb * tint.rgb; }\n"
	var shared := ShaderMaterial.new()
	shared.shader = shader
	shared.set_shader_parameter("art", texture)

	# Alternate compressed and uncompressed vertices, mesh bounds and UV ranges.
	var meshes: Array[ArrayMesh] = []
	for index in 6:
		var box := BoxMesh.new()
		box.size = Vector3(.5 + index * .12, .6 + (index % 3) * .3, .5)
		var arrays := box.get_mesh_arrays()
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		for uv in uvs.size():
			uvs[uv] *= 1.0 + index * .7
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if index % 2 == 0 else 0)
		mesh.surface_set_material(0, shared)
		meshes.append(mesh)
	for index in 60:
		var part := MeshInstance3D.new()
		part.mesh = meshes[index % meshes.size()] if index < 30 else meshes[(index / 5) % meshes.size()]
		part.position = Vector3((index % 10) * 1.3 - 5.8, 0, (index / 10) * 1.5 - 4)
		part.rotation.y = index * .37
		part.layers = 1 if index % 3 else 2
		if index % 4 == 0:
			part.scale = Vector3(1, 1.6, .7)
		if index % 5 != 0:
			part.set_instance_shader_parameter("tint", Color.from_hsv(index / 60.0, .5, 1))
		world.add_child(part)
	# A MultiMesh uses the instanced variant and its own flags.
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = meshes[1]
	multi.instance_count = 8
	for index in 8:
		multi.set_instance_transform(index, Transform3D(Basis(), Vector3(index * 1.5 - 5.2, 1.6, -5)))
		multi.set_instance_color(index, Color.from_hsv(index / 8.0, .8, 1))
	var crowd := MultiMeshInstance3D.new()
	crowd.multimesh = multi
	world.add_child(crowd)
	# Transparent draws go through the second color template.
	for index in 6:
		var pane := MeshInstance3D.new()
		pane.mesh = meshes[index]
		var glass := StandardMaterial3D.new()
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color = Color(.3, .8, 1, .4)
		glass.albedo_texture = texture
		pane.material_override = glass
		pane.position = Vector3(index * 1.8 - 4.5, 1.4, 4)
		pane.layers = 1 if index % 2 else 2
		world.add_child(pane)

	for state in ["plain", "shadows"]:
		# Shadows add the depth template and one additive pass per light.
		sun.shadow_enabled = state == "shadows"
		lamp.shadow_enabled = state == "shadows"
		for frame in 12:
			await RenderingServer.frame_post_draw
		var capture := root.get_texture().get_image()
		if capture.save_png(output.path_join(state + ".png")) != OK:
			printerr("Could not save ", state)
			quit(1)
			return
		print(state, " ", capture.get_size(), " draws ",
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" md5 ", capture.get_data().hex_encode().md5_text())
	quit()
