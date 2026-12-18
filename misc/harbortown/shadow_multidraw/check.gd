extends SceneTree

var world: Node3D
var camera: Camera3D
var pieces: Array[MeshInstance3D] = []
var meshes: Array[ArrayMesh] = []
var records: Array[Dictionary] = []
var output := ""

func _initialize():
	call_deferred("run")

func box_mesh(index: int, alternate := false) -> ArrayMesh:
	var source := BoxMesh.new()
	source.size = Vector3(1.0, 1.5 + .13 * (index % 4), 1.0)
	var arrays := source.get_mesh_arrays()
	if alternate:
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for k in points.size():
			points[k].x *= .45
			points[k].z *= .65
		arrays[Mesh.ARRAY_VERTEX] = points
	var flags := Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if index >= 8 else 0
	var mesh := ArrayMesh.new()
	var lods := {0.35: (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).slice(0, 18)}
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods, flags)
	return mesh

func capture(label: String):
	for frame in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	var screenshot := root.get_texture().get_image()
	assert(screenshot.save_png(output.path_join(label + ".png")) == OK)
	records.append({"stage":label,
		"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"sha256":screenshot.get_data().hex_encode().sha256_text()})
	print("Lifecycle stage: ", label)

func run():
	DisplayServer.window_set_title("Harbortown shadow lifecycle diagnostic")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 120
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="): output=arg.trim_prefix("--output=")
	assert(output.is_absolute_path())
	assert(DirAccess.make_dir_recursive_absolute(output)==OK)
	world=Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color(.13,.16,.2)
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color.WHITE
	env.environment.ambient_light_energy=.18
	world.add_child(env)
	var ground:=MeshInstance3D.new()
	var slab:=BoxMesh.new()
	slab.size=Vector3(24,.2,18)
	ground.mesh=slab
	ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.position.y=-.12
	world.add_child(ground)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-52,-28,0)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=80
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_normal_bias=.5
	world.add_child(sun)
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=22
	camera.far=60
	camera.position=Vector3(14,18,20)
	world.add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.current=true
	for index in 16:
		var actor:=MeshInstance3D.new()
		var mesh:=box_mesh(index)
		actor.mesh=mesh
		actor.position=Vector3((index%4-1.5)*3,1.1,(index/4-1.5)*3)
		actor.lod_bias=1000
		world.add_child(actor)
		pieces.append(actor)
		meshes.append(mesh)
	await capture("00-initial")
	for index in pieces.size():
		pieces[index].rotation.y=.13*(index+1)
	await capture("01-transforms")
	for index in 8:
		var arrays:=meshes[index].surface_get_arrays(0)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		for k in vertices.size(): vertices[k].x*=.35
		meshes[index].surface_update_vertex_region(0,0,vertices.to_byte_array())
	await capture("02-vertex-update")
	for index in 8:
		var indices:PackedInt32Array=meshes[index].surface_get_arrays(0)[Mesh.ARRAY_INDEX]
		var bytes:=PackedByteArray()
		bytes.resize(indices.size()*2)
		for k in indices.size(): bytes.encode_u16(k*2, indices[k%18])
		RenderingServer.mesh_surface_update_index_region(meshes[index].get_rid(),0,0,bytes)
	await capture("03-index-update")
	for index in pieces.size():
		meshes[index].clear_surfaces()
		var replacement:=box_mesh(index,true)
		meshes[index].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,replacement.surface_get_arrays(0),[],{}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if index>=8 else 0)
	await capture("04-clear-replace")
	for index in pieces.size():
		pieces[index].mesh=null
		meshes[index]=null
	await capture("05-freed")
	for index in pieces.size():
		meshes[index]=box_mesh(index)
		pieces[index].mesh=meshes[index]
	await capture("06-free-reuse")
	for index in pieces.size(): meshes[index].shadow_mesh=box_mesh(index,true)
	await capture("07-shadow-override")
	for index in pieces.size(): meshes[index].shadow_mesh=null
	for actor in pieces: actor.lod_bias=.001
	await capture("08-native-lod")
	for actor in pieces: actor.lod_bias=1000
	for index in pieces.size():
		if index%3==0: pieces[index].hide()
		elif index%3==1: pieces[index].scale=Vector3(1.2,.7,.9)
		else: pieces[index].scale=Vector3(-1,1,1)
	await capture("09-visibility-scale")
	if "--budget" in OS.get_cmdline_user_args():
		for actor in pieces: actor.hide()
		var heavy: Array[MeshInstance3D] = []
		for index in 40:
			var arrays:=BoxMesh.new().get_mesh_arrays()
			var base_vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var base_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var vertices:=PackedVector3Array()
			var normals:=PackedVector3Array()
			vertices.resize(80016)
			normals.resize(80016)
			for k in vertices.size():
				vertices[k]=base_vertices[k%24]
				normals[k]=base_normals[k%24]
			arrays[Mesh.ARRAY_VERTEX]=vertices
			arrays[Mesh.ARRAY_NORMAL]=normals
			arrays[Mesh.ARRAY_TANGENT]=null
			arrays[Mesh.ARRAY_TEX_UV]=null
			var mesh:=ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			var actor:=MeshInstance3D.new()
			actor.mesh=mesh
			actor.position=Vector3((index%10-4.5)*1.8,1,(index/10-1.5)*2.8)
			world.add_child(actor)
			heavy.append(actor)
		await capture("10-budget-fallback-index32")
		for actor in heavy: actor.queue_free()
		heavy.clear()
		await process_frame
		for actor in pieces:
			actor.scale=Vector3.ONE
			actor.show()
		await capture("11-budget-recovery")
	var file:=FileAccess.open(output.path_join("records.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(records,"\t"))
	file.close()
	world.queue_free()
	await process_frame
	quit()
