extends SceneTree
## Technical renderer fixture, not a game asset. Compare off/on PNG bytes and counters.

var world: Node3D
var boxes: Array[MeshInstance3D] = []
var omni: OmniLight3D
var spot: SpotLight3D
var reflection: ReflectionProbe
var decal: Decal
var output := ""
var trace: Array[Dictionary] = []
var first_image: PackedByteArray

func _initialize() -> void:
	run.call_deferred()

func material(color: Color, metal := false) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.metallic = .8 if metal else .0
	result.roughness = .2 if metal else .6
	return result

func box(position: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(.7, 1.2, .7)
	node.mesh = mesh
	node.material_override = material(color)
	node.position = position
	world.add_child(node)
	return node

func capture(stage: String) -> void:
	for frame in 24:
		await process_frame
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	assert(image != null and not image.is_empty() and image.get_size() == Vector2i(640, 480))
	assert(image.save_png(output.path_join(stage + ".png")) == OK)
	trace.append({"stage": stage,
		"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)})
	if stage == "initial": first_image = image.get_data()
	elif stage == "moved": assert(image.get_data() != first_image)
	print("Pair lifecycle captured: ", stage)

func run() -> void:
	assert(DisplayServer.get_name() != "headless")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="): output = arg.trim_prefix("--output=")
	assert(output.is_absolute_path())
	assert(DirAccess.make_dir_recursive_absolute(output) == OK)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(640, 480)
	root.msaa_3d = Viewport.MSAA_DISABLED
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	root.use_taa = false
	world = Node3D.new()
	root.add_child(world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(.08, .1, .14)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(.12, .12, .12)
	environment.environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	world.add_child(environment)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 9
	world.add_child(camera)
	camera.position = Vector3(6, 6, 9)
	camera.look_at(Vector3(0, .5, 0))
	camera.current = true
	camera.cull_mask = 3
	var floor := box(Vector3(0, -.2, 0), Color(.55, .55, .55))
	(floor.mesh as BoxMesh).size = Vector3(12, .4, 9)
	for i in 4:
		boxes.append(box(Vector3(-2.2 + i * 1.4, .6, 0), Color(.7, .7, .7)))
	boxes[3].material_override = material(Color(.55, .6, .7), true)
	omni = OmniLight3D.new()
	omni.position = Vector3(-2, 2, 1)
	omni.omni_range = 4
	omni.light_color = Color(.95, .18, .07)
	omni.light_energy = 3
	omni.shadow_enabled = true
	world.add_child(omni)
	spot = SpotLight3D.new()
	spot.position = Vector3(2, 3, 2)
	spot.spot_range = 7
	spot.spot_angle = 40
	spot.light_color = Color(.12, .3, 1)
	spot.light_energy = 5
	spot.shadow_enabled = true
	world.add_child(spot)
	spot.look_at(Vector3.ZERO)
	reflection = ReflectionProbe.new()
	reflection.position = Vector3(0, 1, 0)
	reflection.size = Vector3(8, 4, 6)
	reflection.max_distance = 12
	world.add_child(reflection)
	decal = Decal.new()
	decal.position = Vector3(0, .8, 0)
	decal.size = Vector3(3, 2, 3)
	var pixels := Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)
	pixels.fill(Color(.1, .9, .4, .5))
	decal.texture_albedo = ImageTexture.create_from_image(pixels)
	world.add_child(decal)
	await capture("initial")
	boxes[0].position.x = 2.8
	boxes[0].rotation.y = .8
	boxes[1].position.z = -1.7
	await capture("moved")
	omni.position.x = 2.5
	spot.position.x = -2.5
	spot.look_at(Vector3(1, .2, 0))
	reflection.position.x = 2
	decal.position.x = -1.5
	await capture("volumes-moved")
	boxes[0].hide()
	omni.hide()
	await capture("hidden")
	boxes[0].position = Vector3(-1, .6, 1.2)
	boxes[0].scale = Vector3(1.7, .7, 1.2)
	boxes[0].show()
	omni.show()
	await capture("restored")
	boxes[0].layers = 2
	omni.light_cull_mask = 1
	spot.light_cull_mask = 1
	await capture("masked")
	boxes[0].layers = 1
	omni.light_cull_mask = 3
	spot.light_cull_mask = 3
	(boxes[1].mesh as BoxMesh).size = Vector3(2, 2, 1)
	reflection.size = Vector3(4, 5, 8)
	decal.size = Vector3(5, 2, 4)
	await capture("resized")
	boxes[2].mesh = SphereMesh.new()
	boxes[2].custom_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 4, 8))
	await capture("replaced-custom")
	boxes[2].custom_aabb = AABB()
	boxes[2].extra_cull_margin = 1
	boxes[2].position.z = 1.5
	await capture("custom-cleared")
	spot.free()
	reflection.free()
	decal.free()
	boxes[1].free()
	boxes[1] = box(Vector3(1.5, .6, 1), Color(.8, .65, .35))
	omni.light_color = Color(.1, 1, .2)
	omni.omni_range = 3.5
	await capture("freed-recreated")
	for step in 90:
		boxes[0].position.x = -3 + float(step) / 15
		omni.position.x = 2.5 - float(step) / 15
		await process_frame
		await RenderingServer.frame_post_draw
	await capture("crossed-boundaries")
	world.free()
	for frame in 4: await process_frame
	var file := FileAccess.open(output.path_join("trace.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(trace, "\t"))
	file.close()
	print("Pair lifecycle fixture passed: move, visibility, masks, bounds, resource replacement and removal")
	quit()
