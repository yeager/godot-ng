extends SceneTree
# Draws objects that share one shader but are lit by different numbers of omni and spot lights,
# so the per-draw light counts change between neighbours in the render list.
# Run it on two engine builds and compare the images; they must be identical.
# Usage: godot-ng --display-driver x11 --rendering-method gl_compatibility \
#   --script misc/harbortown/light_count_probe.gd -- --output=/absolute/directory

var output := ""


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	run.call_deferred()


func shot(label: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(output.path_join(label + ".png"))
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_MD5)
	digest.update(image.get_data())
	print(label, " md5 ", digest.finish().hex_encode(), " draws ",
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func run() -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.look_at_from_position(Vector3(0, 9, 10), Vector3.ZERO)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(.02, .02, .03)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(.1, .1, .12)
	root.add_child(environment)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(.8, .8, .8)
	var cube := BoxMesh.new()
	cube.size = Vector3(.8, .8, .8)
	cube.material = material
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(16, 16)
	floor_mesh.material = material
	var ground := MeshInstance3D.new()
	ground.mesh = floor_mesh
	root.add_child(ground)
	for i in 144:
		var box := MeshInstance3D.new()
		box.mesh = cube
		box.position = Vector3(i % 12 - 5.5, .4, i / 12 - 5.5) * 1.2
		root.add_child(box)
	# Small ranges: most boxes see no light, some one, a few several.
	var lights: Array[Light3D] = []
	for i in 7:
		var omni := OmniLight3D.new()
		omni.omni_range = 1.6 + (i % 3) * .5
		omni.light_color = Color.from_hsv(i / 7.0, .8, 1)
		omni.position = Vector3((i * 37 % 11) - 5, 1.2, (i * 53 % 11) - 5)
		root.add_child(omni)
		lights.append(omni)
	for i in 5:
		var spot := SpotLight3D.new()
		spot.spot_range = 5
		spot.spot_angle = 24
		spot.light_color = Color.from_hsv(.5 + i / 10.0, .5, 1)
		spot.position = Vector3((i * 29 % 9) - 4, 3, (i * 41 % 9) - 4)
		spot.rotation.x = -PI * .5
		root.add_child(spot)
		lights.append(spot)
	await shot("mixed_counts")
	for frame in 4:
		for i in lights.size():
			lights[i].position.x += sin(frame + i) * 1.3
			lights[i].position.z += cos(frame * 2 + i) * 1.1
		await shot("moved_%d" % frame)
	for i in lights.size():
		lights[i].visible = i % 2 == 0
	await shot("half_hidden")
	for light in lights:
		light.visible = false
	await shot("none")
	lights[3].visible = true
	lights[9].visible = true
	lights[9].shadow_enabled = true
	await shot("two_with_shadow")
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.8, .5, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	for i in lights.size():
		lights[i].visible = true
	await shot("with_sun")
	quit()
