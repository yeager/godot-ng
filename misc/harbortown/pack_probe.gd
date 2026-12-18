extends SceneTree

func _initialize() -> void:
	var pack := PCKPacker.new()
	if pack.pck_start("probe.pck") != OK:
		quit(1)
		return
	for path in ["project.godot", ".godot/global_script_class_cache.cfg", OS.get_cmdline_user_args()[0]]:
		if pack.add_file("res://" + path, "res://" + path) != OK:
			quit(1)
			return
	quit(pack.flush())
