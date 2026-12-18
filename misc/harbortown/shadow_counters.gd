extends SceneTree
## Run in a blank project using the Compatibility renderer.

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() != "gl_compatibility":
		quit(2)
		return
	var camera := Camera3D.new()
	root.add_child(camera)
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.position.z = -4
	root.add_child(box)
	var sun := DirectionalLight3D.new()
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 12
	root.add_child(sun)
	var passed := true
	for state in ["off", "on", "no_cast", "excluded", "hidden", "too_far", "on", "too_close", "on", "off"]:
		sun.shadow_enabled = state != "off"
		sun.shadow_caster_mask = 2 if state == "excluded" else 1
		box.visibility_range_end = 2 if state == "too_far" else 0
		box.visibility_range_begin = 8 if state == "too_close" else 0
		box.layers = 0 if state == "hidden" else 1
		box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if state == "no_cast" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in 5:
			await RenderingServer.frame_post_draw
		var total := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		for counter in [Viewport.RENDER_INFO_OBJECTS_IN_FRAME, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
			var visible := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, counter)
			var shadow := root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, counter)
			var expected := 12 if counter == Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME else 1
			print("Shadows ", state, " counter ", counter, " visible ", visible, " shadow ", shadow, " total draws ", total)
			passed = passed and visible == (0 if state in ["hidden", "too_far", "too_close"] else expected) and shadow == (expected if state == "on" else 0)
			if counter == Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME:
				passed = passed and total == visible + shadow
	quit(0 if passed else 1)
