extends SceneTree

var scene: Node3D
var output := ""
var clutter: Array[MeshInstance3D] = []
var records: Array[Dictionary] = []

func _initialize():
	call_deferred("run")

func flat_material(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = colour
	return material

func build_group(mode: int) -> Array[MeshInstance3D]:
	var panes: Array[MeshInstance3D] = []
	var quad := QuadMesh.new()
	quad.size = Vector2(2,2)
	var shader := Shader.new()
	shader.code = "shader_type spatial; render_mode unshaded, cull_disabled; instance uniform vec4 tint : source_color = vec4(1.0); void fragment(){ ALBEDO=tint.rgb; ALPHA=tint.a; }"
	var shared := ShaderMaterial.new()
	shared.shader = shader
	var coloured := ShaderMaterial.new()
	var vertex_shader := Shader.new()
	vertex_shader.code = "shader_type spatial; render_mode unshaded, cull_disabled; void fragment(){ ALBEDO=COLOR.rgb; ALPHA=COLOR.a; }"
	coloured.shader = vertex_shader
	var two_surfaces := ArrayMesh.new()
	for colour in [Color(.9,.1,.2,.13), Color(.1,.3,.9,.13)]:
		var arrays := quad.get_mesh_arrays()
		var colours := PackedColorArray()
		colours.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		colours.fill(colour)
		arrays[Mesh.ARRAY_COLOR] = colours
		two_surfaces.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		two_surfaces.surface_set_material(two_surfaces.get_surface_count()-1,coloured)
	for index in 24:
		var pane := MeshInstance3D.new()
		pane.mesh = two_surfaces if mode==2 else quad
		var colour := Color.from_hsv(float(index)/24,.9,.8,.14)
		if mode==0: pane.material_override=flat_material(colour)
		elif mode==1: pane.material_override=shared
		scene.add_child(pane)
		if mode==1: pane.set_instance_shader_parameter("tint",colour)
		panes.append(pane)
	return panes

func capture(label: String) -> Image:
	for frame in 8:
		await process_frame
		await RenderingServer.frame_post_draw
	assert(root.has_focus())
	var result := root.get_texture().get_image()
	assert(result.save_png(output.path_join(label+".png"))==OK)
	records.append({"stage":label,
		"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)})
	print("Alpha ordering stage: ",label)
	return result

func run():
	DisplayServer.window_set_title("Harbortown alpha ordering diagnostic")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=120
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):output=arg.trim_prefix("--output=")
	assert(output.is_absolute_path() and DirAccess.make_dir_recursive_absolute(output)==OK)
	scene=Node3D.new()
	root.add_child(scene)
	var environment:=WorldEnvironment.new()
	environment.environment=Environment.new()
	environment.environment.background_mode=Environment.BG_COLOR
	environment.environment.background_color=Color(.04,.04,.04)
	scene.add_child(environment)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=4
	camera.far=30
	camera.position=Vector3(0,0,5)
	scene.add_child(camera)
	camera.current=true
	for index in 96:
		var box:=MeshInstance3D.new()
		box.mesh=BoxMesh.new()
		box.position=Vector3(60+index%12, float(index/12), -index%5)
		scene.add_child(box)
		clutter.append(box)
	for mode in 3:
		for box in clutter:box.show()
		var panes:=build_group(mode)
		await capture("%d-base"%mode)
		for box in clutter:box.hide()
		await capture("%d-hidden"%mode)
		for index in clutter.size():clutter[index].visible=index%2==0
		await capture("%d-half"%mode)
		for index in range(clutter.size()-1,-1,-1):clutter[index].show()
		await capture("%d-restored"%mode)
		for index in panes.size():panes[index].position.z=-.03*index
		await capture("%d-depth"%mode)
		if mode==0:
			for index in panes.size():
				panes[index].position.z=0
				panes[index].material_override.render_priority=24-index
			await capture("0-priority")
		for pane in panes:pane.queue_free()
		panes.clear()
		await process_frame
		panes=build_group(mode)
		await capture("%d-recreated"%mode)
		for box in clutter:box.hide()
		await capture("%d-recreated-hidden"%mode)
		for pane in panes:pane.queue_free()
		panes.clear()
		await process_frame
	var file:=FileAccess.open(output.path_join("records.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(records,"\t"))
	file.close()
	scene.queue_free()
	await process_frame
	quit()
