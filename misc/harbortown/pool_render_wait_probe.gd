extends SceneTree
# Pool tasks read a mesh while the renderer runs occlusion culling on a separate render thread.
# The renderer then waits for pool workers that are all waiting for the renderer. Before the
# collaborative group wait this froze, so run it with a time limit:
#   timeout 120 godot-ng --render-thread separate --display-driver x11 \
#     --rendering-method gl_compatibility --script misc/harbortown/pool_render_wait_probe.gd
# Exit code 0 and "finished" mean it did not freeze.

var stop := false
var reads := 0
var guard := Mutex.new()


func _initialize() -> void:
	run.call_deferred()


func read_loop(mesh: ArrayMesh) -> void:
	while not stop:
		mesh.surface_get_arrays(0)
		guard.lock()
		reads += 1
		guard.unlock()


func run() -> void:
	root.use_occlusion_culling = true
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.look_at_from_position(Vector3(0, 2, 8), Vector3.ZERO)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, BoxMesh.new().surface_get_arrays(0))
	for i in 40:
		var box := MeshInstance3D.new()
		box.mesh = mesh
		box.position = Vector3(i % 8 - 3.5, 0, -i / 8 * 2.0)
		root.add_child(box)
	var wall := OccluderInstance3D.new()
	var shape := BoxOccluder3D.new()
	shape.size = Vector3(4, 3, .2)
	wall.occluder = shape
	wall.position = Vector3(0, 0, 2)
	root.add_child(wall)
	for i in 5:
		await process_frame
	# One task per worker, so no worker stays free for the renderer.
	var tasks := []
	for i in OS.get_processor_count():
		tasks.append(WorkerThreadPool.add_task(read_loop.bind(mesh)))
	for frame in 300:
		camera.rotation.y = sin(frame * .05) * .3
		await process_frame
	stop = true
	for task in tasks:
		# A last read may still wait for this thread to serve it.
		while not WorkerThreadPool.is_task_completed(task):
			RenderingServer.force_sync()
			OS.delay_msec(1)
		WorkerThreadPool.wait_for_task_completion(task)
	print("Pool and render thread probe finished: 300 frames, %d mesh reads." % reads)
	quit()
