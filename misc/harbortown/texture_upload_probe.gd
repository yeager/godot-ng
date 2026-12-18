extends SceneTree
## Run with --render-thread safe or --render-thread separate on a graphical renderer.
## In the latter case also pass -- --expect-separate to verify the actual thread.
## The render callback delays consumption until the source image is reused.
var gate := Semaphore.new()
var separate := false
var timed_out := false

func _initialize() -> void:
	check.call_deferred()

func delay_upload() -> void:
	separate = OS.get_thread_caller_id() != OS.get_main_thread_id()
	if separate:
		var deadline := Time.get_ticks_msec() + 2000
		while not gate.try_wait():
			if Time.get_ticks_msec() >= deadline:
				timed_out = true
				return
			OS.delay_msec(1)

func check() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Texture upload probe needs a GPU renderer.")
		quit(2)
		return
	var image := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color.BLUE)
	RenderingServer.call_on_render_thread(delay_upload)
	var texture := ImageTexture.create_from_image(image)
	image.fill(Color.GREEN)
	gate.post()
	var created := texture.get_image().get_pixel(0, 0)
	image.fill(Color.RED)
	RenderingServer.call_on_render_thread(delay_upload)
	texture.update(image)
	image.fill(Color.GREEN)
	gate.post()
	var updated := texture.get_image().get_pixel(0, 0)
	print("Separate rendering ", separate, ", created ", created, ", updated ", updated)
	if separate != ("--expect-separate" in OS.get_cmdline_user_args()):
		printerr("Unexpected rendering thread model.")
		quit(2)
		return
	if timed_out or created != Color.BLUE or updated != Color.RED:
		printerr("Texture upload did not preserve the submitted pixels or the queue timed out.")
		quit(1)
		return
	quit(0)
