extends SceneTree
# Compares directional shadows with and without the receiver floor for several light angles.
# The images must match with a correct floor, and a floor set too high must lose shadows.
# Usage: godot-ng --display-driver x11 --rendering-method gl_compatibility \
#   --script misc/harbortown/shadow_receiver_floor_probe.gd

const KEY := "rendering/lights_and_shadows/directional_shadow/receiver_floor"


func _initialize() -> void:
	run.call_deferred()


func add_box(size: Vector3, at: Vector3, color: Color) -> void:
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	box.material_override = material
	box.position = at
	root.add_child(box)


func capture(floor_at: float) -> Array:
	ProjectSettings.set_setting(KEY, floor_at)
	for i in 3:
		await RenderingServer.frame_post_draw
	return [root.get_texture().get_image().get_data(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]


func run() -> void:
	# A raised square, a lower basin and towers up to 200 m away in every direction.
	add_box(Vector3(500, 1, 500), Vector3(0, -2.5, 0), Color.DIM_GRAY)
	add_box(Vector3(60, 2, 60), Vector3(0, -1, 0), Color.LIGHT_GRAY)
	for ring in range(1, 9):
		for step in 12:
			var angle := TAU * (step + ring * .5) / 12.0
			var height := 2.0 + float((ring * 5 + step * 3) % 9) * 2.0
			add_box(Vector3(2, height, 2), Vector3(cos(angle) * ring * 24, height * .5 - 2, sin(angle) * ring * 24),
				Color.from_hsv(step / 12.0, .5, .9))
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45
	root.add_child(sun)
	var camera := Camera3D.new()
	root.add_child(camera)
	var failures := 0
	var saved := 0
	var detected := 0
	for mode in [DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS]:
		sun.directional_shadow_mode = mode
		for elevation in [1.0, 6.0, 12.0, 30.0, 60.0, 90.0]:
			for turn in 4:
				sun.rotation = Vector3(-deg_to_rad(elevation), turn * 1.7, 0)
				camera.look_at_from_position(Vector3(0, 6, 0), Vector3(cos(turn * 1.1) * 20, -1, sin(turn * 1.1) * 20))
				var before: Array = await capture(-100000.0)
				var after: Array = await capture(-2.1)
				var wrong: Array = await capture(8.0)
				if before[0] != after[0]:
					failures += 1
					printerr("Changed image: mode %d, elevation %.0f, turn %d" % [mode, elevation, turn])
				saved += before[1] - after[1]
				detected += int(before[0] != wrong[0])
	print("Receiver floor: 72 views, %d changed, %d draws saved, a wrong floor changed %d views" % [failures, saved, detected])
	quit(0 if failures == 0 and saved > 0 and detected > 0 else 1)
