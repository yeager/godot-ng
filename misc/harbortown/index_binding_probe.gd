extends SceneTree
# Exercises the index buffer recorded for each mesh vertex array in the Compatibility
# renderer: LOD changes, meshes created between frames, a mesh shared by 2D
# and 3D, skinning and unindexed surfaces. Run it on two engine builds and
# compare the images; they must be identical.
# Usage: godot-ng --display-driver x11 --rendering-method gl_compatibility \
#   --script misc/harbortown/index_binding_probe.gd -- --output=/absolute/directory

var output := ""
var world: Node3D
var camera: Camera3D

func _initialize() -> void:
	run.call_deferred()

func lod_sphere(color: Color) -> ArrayMesh:
	var source := SphereMesh.new()
	source.radial_segments = 48
	source.rings = 24
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, source.get_mesh_arrays(), [], coarse_lods(source), material(color))
	return importer.get_mesh()

# Every second and every fourth triangle pair stands in for a simplified mesh. The
# holes make each LOD easy to tell apart in the image.
func coarse_lods(source: Mesh) -> Dictionary:
	var indices: PackedInt32Array = source.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var lods := {}
	for step in [2, 4]:
		var kept := PackedInt32Array()
		for start in range(0, indices.size() - 5, 6 * step):
			kept.append_array(indices.slice(start, start + 6))
		lods[.02 * step] = kept
	return lods

func material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.cull_mode = BaseMaterial3D.CULL_DISABLED
	return result

func place(mesh: Mesh, position: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = position
	world.add_child(part)
	return part

func shot(label: String) -> bool:
	for frame in 3:
		await RenderingServer.frame_post_draw
	var capture := root.get_texture().get_image()
	print(label, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" primitives ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		" md5 ", capture.get_data().hex_encode().md5_text())
	return capture.save_png(output.path_join(label + ".png")) == OK

func run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	if not output.is_absolute_path() or RenderingServer.get_current_rendering_method() != "gl_compatibility":
		printerr("Needs --output=/absolute/directory and the Compatibility renderer")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 600)
	world = Node3D.new()
	root.add_child(world)
	camera = Camera3D.new()
	world.add_child(camera)
	camera.position = Vector3(0, 2, 8)
	camera.look_at(Vector3.ZERO)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var ok := true

	# No sky: a mesh vertex array is the last one the scene pass binds.
	var sphere := lod_sphere(Color(.9, .5, .2))
	for index in 5:
		place(sphere, Vector3(index * 1.6 - 3.2, -.5, -index * 4.0))
	var boxes := place(BoxMesh.new(), Vector3(0, 1.4, 0))
	boxes.material_override = material(Color(.3, .7, .9))
	ok = await shot("lods_near") and ok
	# The same vertex arrays need other index buffers, then the first ones again.
	camera.position = Vector3(0, 3, 40)
	ok = await shot("lods_far") and ok
	camera.position = Vector3(0, 2, 8)
	ok = await shot("lods_near_again") and ok

	# Uploads bind and unbind index buffers between scene passes.
	for index in 4:
		place(lod_sphere(Color.from_hsv(index / 4.0, .7, 1)), Vector3(index * 1.5 - 2.2, 2.6, -1))
		await RenderingServer.frame_post_draw
	ok = await shot("created_between_frames") and ok

	# A surface without LODs or compression, added between scene passes.
	var grid := ArrayMesh.new()
	var arrays := PlaneMesh.new().get_mesh_arrays()
	grid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	grid.surface_set_material(0, material(Color(.9, .2, .5)))
	place(grid, Vector3(-3.5, 1, 2)).rotation_degrees.x = 60
	ok = await shot("plane") and ok

	# The 2D renderer binds and clears index buffers on vertex arrays of the same surface.
	var flat := MeshInstance2D.new()
	flat.mesh = sphere
	flat.position = Vector2(120, 120)
	flat.scale = Vector2(80, 80)
	root.add_child(flat)
	ok = await shot("shared_with_2d") and ok
	flat.free()
	ok = await shot("after_2d") and ok

	# Skinned surfaces own separate vertex arrays that alternate between buffers.
	var skeleton := Skeleton3D.new()
	world.add_child(skeleton)
	skeleton.add_bone("root")
	skeleton.add_bone("tip")
	skeleton.set_bone_parent(1, 0)
	var skinned := BoxMesh.new()
	skinned.size = Vector3(.6, 2, .6)
	skinned.subdivide_height = 6
	var bent := skinned.get_mesh_arrays()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for vertex: Vector3 in bent[Mesh.ARRAY_VERTEX]:
		bones.append_array([0, 1, 0, 0])
		var weight := clampf(vertex.y * .5 + .5, 0, 1)
		weights.append_array([1 - weight, weight, 0, 0])
	bent[Mesh.ARRAY_BONES] = bones
	bent[Mesh.ARRAY_WEIGHTS] = weights
	var body := ArrayMesh.new()
	body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bent)
	body.surface_set_material(0, material(Color(.4, .9, .4)))
	var limb := MeshInstance3D.new()
	limb.mesh = body
	limb.position = Vector3(3.2, .6, 2)
	skeleton.add_child(limb)
	limb.skeleton = limb.get_path_to(skeleton)
	for step in 4:
		skeleton.set_bone_pose_rotation(1, Quaternion(Vector3.BACK, step * .25))
		await RenderingServer.frame_post_draw
	ok = await shot("skinned") and ok

	# An unindexed surface between indexed ones leaves the recorded buffers alone.
	var loose := ArrayMesh.new()
	var triangle := []
	triangle.resize(Mesh.ARRAY_MAX)
	triangle[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0)])
	triangle[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	loose.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, triangle)
	loose.surface_set_material(0, material(Color.WHITE))
	for index in 3:
		place(loose, Vector3(index - 1.5, -2, 2))
	ok = await shot("unindexed") and ok

	# Free meshes so later surfaces can reuse their GL names.
	for child in world.get_children():
		if child is MeshInstance3D and child.mesh is ArrayMesh and child.mesh != sphere and child.mesh != loose:
			child.free()
	for index in 6:
		place(lod_sphere(Color.from_hsv(index / 6.0, .4, 1)), Vector3(index * 1.3 - 3.3, 1.4, 1.5))
	ok = await shot("reused_names") and ok
	if not ok:
		printerr("Could not save every image")
	quit(0 if ok else 1)
