extends SceneTree
# Loads a GLB from memory as a running game would and checks that its textures have mipmaps,
# that the decoded source image is unchanged, and that a distant checkerboard averages out.
# Usage: godot-ng --display-driver x11 --rendering-method gl_compatibility \
#   --script misc/harbortown/gltf_runtime_mipmaps_probe.gd


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var failures := 0
	for size: Vector2i in [Vector2i(256, 256), Vector2i(300, 77), Vector2i(1, 1)]:
		for format in ["PNG", "JPEG", "Lossless WebP"]:
			var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
			for y in size.y:
				for x in size.x:
					image.set_pixel(x, y, Color.WHITE if (x + y) % 2 else Color.BLACK)
			var material := StandardMaterial3D.new()
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.albedo_texture = ImageTexture.create_from_image(image)
			var plane := PlaneMesh.new()
			plane.material = material
			var node := MeshInstance3D.new()
			node.mesh = plane
			var writer := GLTFDocument.new()
			writer.image_format = format
			var source := GLTFState.new()
			assert(writer.append_from_scene(node, source) == OK)
			var bytes := writer.generate_buffer(source)
			node.free()

			var state := GLTFState.new()
			var reader := GLTFDocument.new()
			assert(reader.append_from_buffer(bytes, "", state) == OK)
			var loaded: Image = state.get_images()[0].get_image()
			var wanted := size != Vector2i(1, 1)
			var detail := "levels %d" % loaded.get_mipmap_count()
			if wanted:
				var last := loaded.get_mipmap_offset(loaded.get_mipmap_count())
				detail += ", last %s" % loaded.get_data().slice(last, last + 3)
			var ok := loaded.get_size() == size and (loaded.has_mipmaps() or not wanted)
			if size.x == 256 and format != "JPEG":
				# The base level must stay exact.
				var base := loaded.duplicate() as Image
				base.clear_mipmaps()
				base.convert(Image.FORMAT_RGB8)
				ok = ok and base.get_data() == image.get_data()
			print("%s %s %s: %s" % ["PASS" if ok else "FAIL", size, format, detail])
			failures += int(not ok)

			if size.x == 256 and format == "PNG":
				var body := reader.generate_scene(state) as Node3D
				root.add_child(body)
				var camera := Camera3D.new()
				root.add_child(camera)
				camera.look_at_from_position(Vector3(0, 9, .01), Vector3.ZERO)
				camera.make_current()
				for i in 3:
					await RenderingServer.frame_post_draw
				var shot := root.get_texture().get_image()
				var c := shot.get_size() / 2
				var low := 1.0
				var high := 0.0
				for y in range(-20, 20):
					for x in range(-20, 20):
						var value := shot.get_pixel(c.x + x, c.y + y).r
						low = minf(low, value)
						high = maxf(high, value)
				var flat := high - low < .05
				print("%s distant checkerboard range %.3f" % ["PASS" if flat else "FAIL", high - low])
				failures += int(not flat)
				body.free()
				camera.free()
	print("glTF run-time mipmaps: %d failures" % failures)
	quit(mini(failures, 1))
