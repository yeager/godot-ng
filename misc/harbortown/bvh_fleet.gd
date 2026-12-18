extends SceneTree
## Alternating traffic on two concentric tracks. Time updates and subsequent
## spatial queries separately, then check two queries per step by brute force.
const VEHICLES := 16
const PARTS := 128
const STEPS := 240

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene := root.world_3d.scenario
	var mesh := BoxMesh.new()
	mesh.size = Vector3(.35,.25,.6)
	var offsets: Array[Vector3] = []
	var boxes: Array[RID] = []
	var ids := {}
	var owners: Array[RefCounted] = []
	var poses: Array[Transform3D] = []
	var regions: Array[AABB] = []
	for i in PARTS:
		offsets.append(Vector3((i%4-.5*3)*.51, (i/4%4)*.36, (i/16-3.5)*.57))
	for i in VEHICLES * PARTS:
		var owner := RefCounted.new()
		owners.append(owner)
		ids[owner.get_instance_id()] = i
		var box := RenderingServer.instance_create2(mesh.get_rid(), scene)
		RenderingServer.instance_attach_object_instance_id(box, owner.get_instance_id())
		boxes.append(box)
		poses.append(Transform3D.IDENTITY)
	for i in 64:
		var center := Vector3.RIGHT.rotated(Vector3.UP, TAU*i/64) * (12 if i%2 else 16)
		regions.append(AABB(center - Vector3(1,1,1), Vector3(2,3,2)))
	# Offset each additional ring to avoid repeating the same 64 queries.
	var extra: Array[AABB] = []
	for ring in range(1, 32):
		var rotation := Basis(Vector3.UP, TAU*ring/2048)
		for region in regions:
			extra.append(AABB(rotation * region.get_center() - region.size*.5, region.size))
	var totals := {64: [], 512: [], 2048: []}
	var updates := PackedInt64Array()
	var queries := PackedInt64Array()
	var digest := 0
	var hits := 0
	var valid := true
	for step in STEPS + 20:
		for vehicle in VEHICLES:
			var angle := TAU*vehicle/VEHICLES + step*(.016 if vehicle%2 else -.012)
			var basis := Basis(Vector3.UP, angle)
			var center := basis.x * (12 if vehicle%2 else 16)
			for j in PARTS:
				poses[vehicle*PARTS+j] = Transform3D(basis, center + basis * offsets[j])
		var start := Time.get_ticks_usec()
		for i in boxes.size():
			RenderingServer.instance_set_transform(boxes[i], poses[i])
		RenderingServer.instances_cull_aabb(AABB(Vector3.ONE*50,Vector3.ONE), scene)
		var ready := Time.get_ticks_usec()
		var samples := []
		for region in regions:
			samples.append(RenderingServer.instances_cull_aabb(region, scene))
		var end := Time.get_ticks_usec()
		var probe := step * 97 % extra.size()
		var extra_result := PackedInt64Array()
		var middle := 0
		for index in extra.size():
			var found := RenderingServer.instances_cull_aabb(extra[index], scene)
			if index == probe:
				extra_result = found
			if index == 447:
				middle = Time.get_ticks_usec()
		var finish := Time.get_ticks_usec()
		if step < 20:
			continue
		updates.append(ready-start)
		queries.append(end-ready)
		totals[64].append(end-start)
		totals[512].append(middle-start)
		totals[2048].append(finish-start)
		var selected := step % regions.size()
		for extended in [false, true]:
			var result: PackedInt64Array = extra_result if extended else samples[selected]
			var area := extra[probe] if extended else regions[selected]
			var seen := {}
			for id in result:
				if not ids.has(id) or seen.has(ids[id]):
					valid = false
					break
				seen[ids[id]] = true
			for i in boxes.size():
				if area.intersects(poses[i] * mesh.get_aabb()) and not seen.has(i):
					printerr("Missing part ", i, " step ", step)
					valid = false
					break
			if not valid:
				break
			var ordered := seen.keys()
			ordered.sort()
			hits += ordered.size()
			digest = hash([digest, ordered])
		if not valid:
			break
	for box in boxes:
		RenderingServer.free_rid(box)
	if not valid or hits == 0:
		quit(1)
		return
	updates.sort()
	queries.sort()
	print("Fleet us update median/p95 ", updates[119], "/", updates[227], " queries ", queries[119], "/", queries[227])
	for count in totals:
		var times: Array = totals[count]
		times.sort()
		print("Fleet us combined ", count, " median/p95 ", times[STEPS/2-1], "/", times[STEPS*95/100-1])
	print("BVH fleet hits ", hits, " digest ", digest)
	quit()
