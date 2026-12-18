extends SceneTree
func _initialize():run.call_deferred()
func run():
	root.size=Vector2i(640,400)
	root.use_occlusion_culling=false
	var scene:=Node3D.new()
	root.add_child(scene)
	var environment:=WorldEnvironment.new()
	environment.environment=Environment.new()
	environment.environment.background_mode=Environment.BG_COLOR
	environment.environment.background_color=Color.BLACK
	environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_energy=0
	scene.add_child(environment)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=28
	scene.add_child(camera)
	camera.position=Vector3(.13,30,.27)
	camera.look_at(Vector3(.13,0,.27),Vector3.FORWARD)
	camera.current=true
	var centers:Array[Vector3]=[]
	var order:Array[int]=[]
	for index in 40:order.append(index)
	if "--reverse" in OS.get_cmdline_user_args():order.reverse()
	for index in order:
		var at:=Vector3((index%10-4.5)*2.5,0,(index/10-1.5)*2.5)
		centers.append(at)
		var mesh:=MeshInstance3D.new()
		mesh.mesh=BoxMesh.new()
		mesh.mesh.size=Vector3(1.2,.1,1.2)
		mesh.material_override=StandardMaterial3D.new()
		mesh.material_override.roughness=1
		scene.add_child(mesh)
		mesh.position=at-Vector3.UP*.05
		var light:Light3D
		if "--spot" in OS.get_cmdline_user_args():
			light=SpotLight3D.new()
			light.set_param(Light3D.PARAM_SPOT_ANGLE,40)
			light.rotation_degrees.x=-90
		elif "--area" in OS.get_cmdline_user_args():
			light=AreaLight3D.new()
			light.set("area_size",Vector2(.2,.2))
			light.rotation_degrees.x=-90
		else:light=OmniLight3D.new()
		light.set_param(Light3D.PARAM_RANGE,1.8)
		if "--tight-area" in OS.get_cmdline_user_args() and light is AreaLight3D:
			light.set("area_size",Vector2(.1,.1))
			light.set_param(Light3D.PARAM_RANGE,1.7)
		light.light_energy=3
		light.shadow_enabled=false
		scene.add_child(light)
		light.position=at+Vector3.UP
	# All tiles remain inside the orthographic view throughout the sweep.
	for camera_x in [0.13, -8.13, 8.13, 0.13]:
		camera.position.x = camera_x
		print("Camera x ", camera_x)
		for frame in 24:
			await process_frame
			await RenderingServer.frame_post_draw
		var picture:=root.get_texture().get_image()
		var bright:=0
		var lit:Array[int]=[]
		var nearest:Array[int]=[]
		for index in centers.size():nearest.append(index)
		nearest.sort_custom(func(a,b):return camera.position.distance_squared_to(centers[a]+Vector3.UP)<camera.position.distance_squared_to(centers[b]+Vector3.UP))
		nearest.resize(mini(40,int(ProjectSettings.get_setting("rendering/limits/opengl/max_renderable_lights"))))
		nearest.sort()
		for at in centers:
			var pixel:=camera.unproject_position(at)
			assert(Rect2i(Vector2i.ZERO, picture.get_size()).has_point(Vector2i(pixel)))
			var color:=picture.get_pixelv(Vector2i(pixel))
			if color.r>.1:
				bright+=1
				lit.append(centers.find(at))
		var capacity:int=ProjectSettings.get_setting("rendering/limits/opengl/max_renderable_lights")
		print("Light capacity ",capacity,"; illuminated tiles ",bright," / 40")
		assert(bright==mini(capacity,40))
		print("Nearest selected: ",lit==nearest,"; selected ",lit,"; expected ",nearest)
		assert(lit==nearest,"Over-budget lights must select the nearest set")
	quit()
