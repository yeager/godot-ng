extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var font := ThemeDB.fallback_font.duplicate() as FontFile
	assert(font != null)
	font.allow_system_fallback = false
	var unsupported := 0x1F680
	assert(not font.has_char(unsupported))
	var label := Label3D.new()
	label.font = font
	label.text = "Missing glyph: " + String.chr(unsupported)
	label.font_size = 64
	label.pixel_size = .008
	label.position.y = .65
	root.add_child(label)
	var regular := Label3D.new()
	regular.font = font
	regular.text = "Normal text 123 ÅÄÖ"
	regular.font_size = 64
	regular.pixel_size = .008
	root.add_child(regular)
	var msdf := Label3D.new()
	var msdf_font := font.duplicate() as FontFile
	msdf_font.multichannel_signed_distance_field = true
	msdf.font = msdf_font
	msdf.text = "MSDF text 123"
	msdf.font_size = 64
	msdf.pixel_size = .008
	msdf.position.y = -.65
	root.add_child(msdf)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position.z = 5
	root.size = Vector2i(960,600)
	await process_frame
	await process_frame
	assert(label.get_aabb().size.x > 0)
	if DisplayServer.get_name() != "headless":
		for frame in 6: await RenderingServer.frame_post_draw
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--output="):
				assert(root.get_texture().get_image().save_png(arg.trim_prefix("--output=")) == OK)
	regular.queue_free()
	msdf.queue_free()
	camera.queue_free()
	label.queue_free()
	await process_frame
	print("Missing-glyph Label3D workload completed")
	quit()
