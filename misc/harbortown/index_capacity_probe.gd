extends SceneTree
## Run graphically with Forward+ Vulkan and an isolated XDG_DATA_HOME.
## Covers the former ~262144 RID ceiling, delayed frees and reuse.

func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	var device := RenderingServer.create_local_rendering_device()
	assert(device != null)
	var baseline := device.get_memory_usage(RenderingDevice.MEMORY_BUFFERS)
	var count := 270000
	var data := PackedByteArray([0, 0, 1, 0, 2, 0])
	for cycle in 2:
		var buffers: Array[RID] = []
		var arrays: Array[RID] = []
		for index in count:
			var buffer := device.index_buffer_create(3, RenderingDevice.INDEX_BUFFER_FORMAT_UINT16, data)
			assert(buffer.is_valid(), "Index buffer failed at %d" % index)
			var array := device.index_array_create(buffer, 0, 3)
			assert(array.is_valid(), "Index array failed at %d" % index)
			buffers.append(buffer)
			arrays.append(array)
		device.submit()
		device.sync()
		assert(device.get_memory_usage(RenderingDevice.MEMORY_BUFFERS) == baseline + count * data.size())
		for array in arrays: device.free_rid(array)
		for buffer in buffers: device.free_rid(buffer)
		arrays.clear()
		buffers.clear()
		for frame in 4:
			device.submit()
			device.sync()
		assert(device.get_memory_usage(RenderingDevice.MEMORY_BUFFERS) == baseline)
		print("RD index capacity cycle ", cycle, ": ", count, " buffers/arrays allocated, freed and tracked bytes restored")
	device.free()
	print("RD index capacity/reuse probe passed")
	quit()
