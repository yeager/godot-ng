extends SceneTree
# Checks that every element of a worker pool group runs exactly once when the waiting thread
# helps: from the main thread, from pool tasks, nested, with no elements and with more tasks
# than workers busy.
# Usage: godot-ng --headless --script misc/harbortown/group_wait_probe.gd

var lock := Mutex.new()
var counts := {}
var failures := 0


func mark(index: int, key: String) -> void:
	# Some work, so that several threads overlap.
	var sum := 0
	for i in 2000:
		sum += i
	lock.lock()
	counts[key][index] += 1
	lock.unlock()


func run_group(key: String, elements: int, tasks: int) -> void:
	lock.lock()
	var slots := []
	slots.resize(elements)
	slots.fill(0)
	counts[key] = slots
	lock.unlock()
	var group := WorkerThreadPool.add_group_task(mark.bind(key), elements, tasks)
	WorkerThreadPool.wait_for_group_task_completion(group)
	lock.lock()
	var done: Array = counts[key]
	lock.unlock()
	for value in done:
		if value != 1:
			lock.lock()
			failures += 1
			lock.unlock()
			break


func nested(round: int) -> void:
	run_group("nested %d" % round, 50, -1)


func _initialize() -> void:
	for round in 200:
		run_group("main %d" % round, [0, 1, 7, 64, 500][round % 5], [-1, 1, 3, 16][round % 4])
	# Groups started and awaited from pool tasks, more of them than there are workers.
	var outer := []
	for round in 40:
		outer.append(WorkerThreadPool.add_task(nested.bind(round)))
	for task in outer:
		WorkerThreadPool.wait_for_task_completion(task)
	# A group whose elements start groups of their own.
	var deep := WorkerThreadPool.add_group_task(func(index: int) -> void: run_group("deep %d" % index, 20, -1), 12)
	WorkerThreadPool.wait_for_group_task_completion(deep)
	print("Group wait probe: %d groups, %d failures" % [counts.size(), failures])
	quit(mini(failures, 1))
