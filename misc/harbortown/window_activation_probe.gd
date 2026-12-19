extends SceneTree

# Completing requests is required; the compositor need not grant focus.
# Include a compositor with no input seat in graphical verification.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var backend := DisplayServer.get_name().to_lower()
	assert(backend != "headless")
	var options := OS.get_cmdline_user_args()
	if "--expect-wayland" in options:
		assert(backend == "wayland")
	if "--expect-x11" in options:
		assert(backend == "x11")
	for _iteration in 3:
		root.request_attention()
		root.grab_focus()
		await process_frame
	# Let the native window present a frame before testing graceful shutdown.
	await RenderingServer.frame_post_draw
	print("Window attention and focus requests completed on ", DisplayServer.get_name())
	quit(0)
