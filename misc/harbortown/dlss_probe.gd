extends SceneTree

var output := ""

func _initialize() -> void:
	run.call_deferred()

func motion_shader() -> void:
	if RenderingServer.get_current_rendering_driver_name() != "vulkan":
		return
	var rd := RenderingServer.create_local_rendering_device()
	assert(rd != null)
	var source_root := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	var shaders := source_root.path_join("servers/rendering/renderer_rd/shaders/effects")
	var code := FileAccess.get_file_as_string(shaders.path_join("dlss_motion.glsl"))
	code = code.replace("#[compute]", "").replace("#VERSION_DEFINES", "")
	code = code.replace('#include "motion_vector_inc.glsl"', FileAccess.get_file_as_string(shaders.path_join("motion_vector_inc.glsl")))
	var source := RDShaderSource.new()
	source.source_compute = code
	var spirv := rd.shader_compile_spirv_from_source(source)
	assert(spirv.get_stage_compile_error(RenderingDevice.SHADER_STAGE_COMPUTE).is_empty())
	var shader := rd.shader_create_from_spirv(spirv)
	var pipeline := rd.compute_pipeline_create(shader)
	var motion := PackedByteArray()
	motion.resize(13 * 9 * 4)
	var depth := PackedByteArray()
	depth.resize(13 * 9 * 4)
	for i in 13 * 9:
		motion.encode_half(i * 4, -1.0 if i % 2 == 0 else .25)
		motion.encode_half(i * 4 + 2, -1.0 if i % 2 == 0 else -.125)
		depth.encode_float(i * 4, .5)
	var format := RDTextureFormat.new()
	format.width = 13
	format.height = 9
	format.format = RenderingDevice.DATA_FORMAT_R16G16_SFLOAT
	format.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	var original := rd.texture_create(format, RDTextureView.new(), [motion])
	var decoded := rd.texture_create(format, RDTextureView.new())
	format.format = RenderingDevice.DATA_FORMAT_R32_SFLOAT
	var depths := rd.texture_create(format, RDTextureView.new(), [depth])
	var sets: Array[RID] = []
	for i in 3:
		var uniform := RDUniform.new()
		uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE if i == 0 else RenderingDevice.UNIFORM_TYPE_TEXTURE
		uniform.binding = 0
		uniform.add_id([decoded, original, depths][i])
		sets.append(rd.uniform_set_create([uniform], shader, i))
	for translation: Vector2 in [Vector2.ZERO, Vector2(.2, -.4)]:
		var constants := PackedFloat32Array([13,9,0,0, 1,0,0,0, 0,1,0,0, 0,0,1,0, translation.x,translation.y,0,1]).to_byte_array()
		var list := rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(list, pipeline)
		for i in 3: rd.compute_list_bind_uniform_set(list, sets[i], i)
		rd.compute_list_set_push_constant(list, constants, constants.size())
		rd.compute_list_dispatch(list, 2, 2, 1)
		rd.compute_list_end()
		rd.submit()
		rd.sync()
		var pixels := rd.texture_get_data(decoded, 0)
		assert(pixels.size() == motion.size())
		for i in 13 * 9:
			var expected: Vector2 = translation * .5 if i % 2 == 0 else Vector2(.25, -.125)
			assert(absf(pixels.decode_half(i * 4) - expected.x) < .001)
			assert(absf(pixels.decode_half(i * 4 + 2) - expected.y) < .001)
		assert(rd.texture_get_data(original, 0) == motion)
	for rid in sets: rd.free_rid(rid)
	for rid in [pipeline,shader,original,decoded,depths]: rd.free_rid(rid)
	rd.free()
	print("DLSS motion decode: odd 13x9 extent, static camera, camera reprojection and preserved input passed")

func capture(label: String) -> Image:
	for i in 8:
		await process_frame
		await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image()
	assert(result != null and not result.is_empty())
	assert(result.save_png(output.path_join(label + ".png")) == OK)
	return result

func run() -> void:
	assert(DisplayServer.get_name() != "headless")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="): output = arg.trim_prefix("--output=")
	assert(output.is_absolute_path())
	DirAccess.make_dir_recursive_absolute(output)
	assert(RenderingServer.has_method("has_dlss_support"))
	assert(RenderingServer.has_method("is_dlss_supported"))
	assert(ClassDB.class_get_integer_constant("Viewport", "SCALING_3D_MODE_DLSS") == 6)
	assert(Viewport.SCALING_3D_MODE_NEAREST == 5)
	assert(bool(RenderingServer.call("has_dlss_support")) == ("--expect-no-ngx" not in OS.get_cmdline_user_args()))
	var available: bool = RenderingServer.call("is_dlss_supported")
	if "--expect-unsupported" in OS.get_cmdline_user_args(): assert(not available)
	root.size = Vector2i(640, 480)
	root.msaa_3d = Viewport.MSAA_DISABLED
	root.use_taa = false
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	var world := Node3D.new()
	root.add_child(world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(.04,.06,.12)
	world.add_child(environment)
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.position = Vector3(0,0,5)
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(.8,.3,.1)
	box.material_override = material
	world.add_child(box)
	for i in 3:
		root.size = [Vector2i(640,480), Vector2i(653,489), Vector2i(640,480)][i]
		root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		root.scaling_3d_scale = 2.0 / 3.0
		var reference: Image = await capture("%d-reference" % i)
		for mode in ["XESS", "FIDELITYFX", "DLSS_RR"]:
			var value: int = {"XESS": 7, "FIDELITYFX": 8, "DLSS_RR": 9}[mode]
			assert(ClassDB.class_get_integer_constant("Viewport", "SCALING_3D_MODE_" + mode) == value)
			assert(ClassDB.class_get_integer_constant("RenderingServer", "VIEWPORT_SCALING_3D_MODE_" + mode) == value)
			var query := "is_%s_supported" % mode.to_lower()
			assert(RenderingServer.has_method(query))
			if not RenderingServer.call(query):
				root.set("scaling_3d_mode", value)
				assert(root.get("scaling_3d_mode") == value)
				var fallback: Image = await capture("%d-%s" % [i, mode])
				assert(reference.get_data() == fallback.get_data())
		root.set("scaling_3d_mode", 6)
		var candidate: Image = await capture("%d-dlss" % i)
		if not available: assert(reference.get_data() == candidate.get_data())
		else: assert(candidate.get_pixel(candidate.get_width()/2, candidate.get_height()/2).r > .15)
		root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		var restored: Image = await capture("%d-restored" % i)
		assert(reference.get_data() == restored.get_data())
	motion_shader()
	print("DLSS probe passed | compiled: ", RenderingServer.call("has_dlss_support"), " | runtime supported: ", available, " | renderer: ", RenderingServer.get_current_rendering_method())
	quit()
