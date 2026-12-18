extends SceneTree

# The GL renderer reports leftover allocations on shutdown, after quit().
# The workflow checks both the success marker and the full process log.
func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	assert(RenderingServer.get_current_rendering_method() == "gl_compatibility")
	for removed in 3:
		var skies: Array[Sky] = []
		for i in 3:
			skies.append(Sky.new())
			skies[i].process_mode = Sky.PROCESS_MODE_INCREMENTAL
		# Test tail, middle, and head removal before the next renderer update.
		skies[removed] = null
		await RenderingServer.frame_post_draw
		for sky in skies:
			if sky:
				sky.process_mode = Sky.PROCESS_MODE_QUALITY
		skies.clear()
		await RenderingServer.frame_post_draw
	print("Sky release probe passed")
	quit()
