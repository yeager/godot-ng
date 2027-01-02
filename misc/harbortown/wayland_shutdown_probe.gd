extends SceneTree

# The harness must check process exit as well as this script's final message.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name() != "Wayland":
		printerr("This check requires a native Wayland window.")
		quit(1)
		return

	var panel := ColorRect.new()
	panel.size = Vector2(180, 110)
	root.add_child(panel)
	for i in 4:
		panel.color = Color(.25 * i, .6, .3)
		await RenderingServer.frame_post_draw
	print("SHUTDOWN after four frames")
	quit()
