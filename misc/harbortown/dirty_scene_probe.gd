extends SceneTree
## Rendering diagnostic workload, not a frame-rate benchmark.

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene := Node3D.new()
	root.add_child(scene)
	var camera := Camera3D.new()
	scene.add_child(camera)
	camera.position = Vector3(0, 3, 10)
	camera.look_at(Vector3.ZERO)
	var mesh := BoxMesh.new()
	var finish := StandardMaterial3D.new()
	mesh.material = finish
	var parts: Array[MeshInstance3D] = []
	for i in 100:
		var part := MeshInstance3D.new()
		part.mesh = mesh
		if OS.has_environment("HARBORTOWN_PROBE_HIDDEN_PARTS"):
			if i < 10:
				part.hide()
			elif i >= 90:
				part.layers = 0
		part.position = Vector3((i % 10 - 5) * .3, (i / 10 - 5) * .3, 0)
		scene.add_child(part)
		parts.append(part)
	for frame in 240:
		parts[frame % parts.size()].position.z = sin(float(frame) * .1)
		if frame % 30 == 0:
			finish.albedo_color = Color(.5 + .4 * sin(frame), .4, .3)
		OS.delay_msec(10)
		await process_frame
	print("Dirty-scene diagnostic workload completed.")
	quit()
