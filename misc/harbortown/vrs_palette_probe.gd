extends SceneTree
## Renders the production VRS conversion shader into ordinary offscreen targets.
## Requires Vulkan, not attachment VRS; this does not prove a VRS performance gain.

func _initialize() -> void:
	run.call_deferred()

func check_variant(rd: RenderingDevice, code: String, density: bool, multiview: bool) -> bool:
	var defines := ("#define SPLIT_RG\n" if density else "") + ("#define USE_MULTIVIEW\n" if multiview else "")
	var stages := code.split("#[fragment]")
	var source := RDShaderSource.new()
	source.source_vertex = stages[0].replace("#[vertex]", "").replace("#VERSION_DEFINES", defines)
	source.source_fragment = stages[1].replace("#VERSION_DEFINES", defines)
	var spirv := rd.shader_compile_spirv_from_source(source)
	for stage in [RenderingDevice.SHADER_STAGE_VERTEX, RenderingDevice.SHADER_STAGE_FRAGMENT]:
		assert(spirv.get_stage_compile_error(stage).is_empty(), spirv.get_stage_compile_error(stage))
	var shader := rd.shader_create_from_spirv(spirv)
	assert(shader.is_valid())
	var layers := 2 if multiview else 1
	var format := RDTextureFormat.new()
	format.width = 4
	format.height = 4
	format.array_layers = layers
	format.texture_type = RenderingDevice.TEXTURE_TYPE_2D_ARRAY if multiview else RenderingDevice.TEXTURE_TYPE_2D
	format.format = RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM
	format.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	var data: Array[PackedByteArray] = []
	for layer in layers:
		var pixels := PackedByteArray()
		for y in 4:
			for x in 4:
				pixels.append_array(PackedByteArray([(x if layer == 0 else 3 - x) * 85, y * 85, 0, 255]))
		data.append(pixels)
	var input := rd.texture_create(format, RDTextureView.new(), data)
	format.format = RenderingDevice.DATA_FORMAT_R8G8_UNORM if density else RenderingDevice.DATA_FORMAT_R8_UINT
	format.usage_bits = RenderingDevice.TEXTURE_USAGE_COLOR_ATTACHMENT_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	var output := rd.texture_create(format, RDTextureView.new())
	var framebuffer := rd.framebuffer_create([output], -1, layers)
	var blend := RDPipelineColorBlendState.new()
	blend.attachments = [RDPipelineColorBlendStateAttachment.new()]
	var pipeline := rd.render_pipeline_create(shader, rd.framebuffer_get_format(framebuffer), -1,
		RenderingDevice.RENDER_PRIMITIVE_TRIANGLES, RDPipelineRasterizationState.new(),
		RDPipelineMultisampleState.new(), RDPipelineDepthStencilState.new(), blend)
	assert(pipeline.is_valid())
	var sampler := rd.sampler_create(RDSamplerState.new())
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	uniform.binding = 0
	uniform.add_id(sampler)
	uniform.add_id(input)
	var set := rd.uniform_set_create([uniform], shader, 0)
	var constants := PackedFloat32Array([2.0, 0.0, 0.0, 0.0]).to_byte_array()
	var list := rd.draw_list_begin(framebuffer, 0, [Color.BLACK])
	rd.draw_list_bind_render_pipeline(list, pipeline)
	rd.draw_list_bind_uniform_set(list, set, 0)
	rd.draw_list_set_push_constant(list, constants, constants.size())
	rd.draw_list_draw(list, false, 1, 3)
	rd.draw_list_end()
	rd.submit()
	rd.sync()
	# Independent expected palette from the documented sizes and Vulkan bit layout.
	# Unsupported 1x4/4x1 requests keep the renderer's existing 2:1 aspect clamp.
	var rates := [[0, 4, 9, 9], [1, 5, 9, 9], [6, 6, 10, 10], [6, 6, 10, 10]]
	var densities := [255, 128, 64, 32]
	for layer in layers:
		var actual := rd.texture_get_data(output, layer)
		assert(actual.size() == 16 * (2 if density else 1))
		for y in 4:
			for x in 4:
				var requested_x := x if layer == 0 else 3 - x
				if density:
					assert(absi(actual[(y * 4 + x) * 2] - densities[requested_x]) <= 1,
						"Wrong X density at %d,%d: %d" % [x, y, actual[(y * 4 + x) * 2]])
					assert(absi(actual[(y * 4 + x) * 2 + 1] - densities[y]) <= 1)
				else:
					assert(actual[y * 4 + x] == rates[y][requested_x],
						"Wrong shading rate at %d,%d: %d, expected %d" % [x, y, actual[y * 4 + x], rates[y][requested_x]])
	for rid in [set, pipeline, framebuffer, output, input, sampler, shader]: rd.free_rid(rid)
	rd.submit()
	rd.sync()
	print("VRS palette: ", "density" if density else "shading rate", ", ", layers, " view(s), 16 colors per view passed")
	return true

func run() -> void:
	assert(DisplayServer.get_name() != "headless")
	var source_root := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	var shader_path := source_root.path_join("servers/rendering/renderer_rd/shaders/effects/vrs.glsl")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shader="): shader_path = arg.trim_prefix("--shader=")
	var code := FileAccess.get_file_as_string(shader_path)
	assert(code.contains("#[fragment]"))
	var rd := RenderingServer.create_local_rendering_device()
	assert(rd != null)
	if "--require-capabilities" in OS.get_cmdline_user_args():
		assert(ClassDB.class_has_integer_constant("RenderingDevice", "SUPPORTS_ATTACHMENT_VRS"))
		assert(ClassDB.class_has_integer_constant("RenderingDevice", "SUPPORTS_MULTIVIEW"))
		assert(ClassDB.class_get_integer_constant("RenderingDevice", "SUPPORTS_ATTACHMENT_VRS") == 2)
		assert(ClassDB.class_get_integer_constant("RenderingDevice", "SUPPORTS_MULTIVIEW") == 0)
	for density in [false, true]:
		if not check_variant(rd, code, density, false):
			rd.free()
			quit(1)
			return
		# Enum slot 0 is also accepted by older matched engines that did not bind its name.
		if rd.has_feature(0):
			if not check_variant(rd, code, density, true):
				rd.free()
				quit(1)
				return
		else:
			print("VRS palette: multiview GPU unavailable; not verified")
	rd.free()
	print("VRS production conversion shader palette passed; attachment VRS performance not tested")
	quit()
