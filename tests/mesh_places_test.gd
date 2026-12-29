# MeshPlacesTest - D-227: MeshPlaces gives the same places as the MultiMesh itself, without a wait; and what the waiting costs. Needs a rendering device to say
# much (a window with Vulkan / D3D12), passes with --headless too. Args: --cell=<file>. Result: tests/_look/mesh_places_test.txt ("N failure(s)").
# Depends on: MeshPlaces, one map cell.
extends Node3D


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var path := "res://world/generated/cells/cell_15_8.scn"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cell="):
			path = a.get_slice("=", 1)
	var log := PackedStringArray()
	var fails := 0
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(128, 40, -640)
	var slow := []
	for round_ in 2:   # first the old way, then the new one, each on a fresh copy
		var cell := (ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as PackedScene).instantiate()
		add_child(cell)
		for i in 20:
			await get_tree().process_frame
		var all: Array = cell.find_children("*", "MultiMeshInstance3D", true, false).map(func(n: MultiMeshInstance3D) -> MultiMesh: return n.multimesh).filter(func(m: MultiMesh) -> bool: return m != null and m.instance_count > 0)
		var times := []
		if round_ == 0:
			for m: MultiMesh in all.slice(0, 40):
				var t := Time.get_ticks_usec()
				m.get_instance_transform(0)
				times.append((Time.get_ticks_usec() - t) / 1000.0)
				await get_tree().process_frame
		else:
			var left := all.duplicate()
			var frames := 0
			while not left.is_empty() and frames < 2000:
				var t := Time.get_ticks_usec()
				left = left.filter(func(m: MultiMesh) -> bool: return not MeshPlaces.known(m))
				times.append((Time.get_ticks_usec() - t) / 1000.0)
				await get_tree().process_frame
				frames += 1
			log.append("%d groups read in %d frames, %d still missing" % [all.size(), frames, left.size()])
			var off := 0.0
			for m: MultiMesh in all:
				var b: PackedFloat32Array = m.get_meta(MeshPlaces.META)
				var truth := m.buffer
				if b.size() != m.instance_count * MeshPlaces.stride(m) or b.size() > truth.size():
					fails += 1
					log.append("FAIL %d numbers for %d copies, should be %d" % [b.size(), m.instance_count, truth.size()])
					continue
				for i in range(0, b.size(), 7):
					off = maxf(off, absf(b[i] - truth[i]))
				if DisplayServer.get_name() != "headless":
					off = maxf(off, MeshPlaces.at(m, m.instance_count - 1).origin.distance_to(m.get_instance_transform(m.instance_count - 1).origin))
			var m0: MultiMesh = all.filter(func(m: MultiMesh) -> bool: return m.instance_count > 2)[0]
			var to := Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), 0.7).scaled(Vector3(1, 2, 3)), Vector3(5, 6, 7))
			var last := MeshPlaces.at(m0, 2)
			MeshPlaces.move(m0, 1, to)
			var b0 := m0.buffer
			var k0 := MeshPlaces.stride(m0)
			var got := Transform3D(Vector3(b0[k0], b0[k0 + 4], b0[k0 + 8]), Vector3(b0[k0 + 1], b0[k0 + 5], b0[k0 + 9]), Vector3(b0[k0 + 2], b0[k0 + 6], b0[k0 + 10]), Vector3(b0[k0 + 3], b0[k0 + 7], b0[k0 + 11]))
			var fine := got.is_equal_approx(to) and is_equal_approx(b0[2 * k0 + 3], last.origin.x)
			fails += 0 if fine else 1
			log.append("%s one copy moved, its neighbour stays" % ("ok  " if fine else "FAIL"))
			if off > 0.001 or not left.is_empty() or MeshPlaces.waited > 0:
				fails += 1
			log.append("%s the same places as the engine says (at most %.4f off), %d waits" % ["ok  " if off <= 0.001 else "FAIL", off, MeshPlaces.waited])
		times.sort()
		slow.append(times)
		log.append("%s: middle %.2f ms, longest %.2f ms" % [["get_instance_transform, one a frame", "MeshPlaces"][round_], times[times.size() / 2], times[-1]])
		cell.queue_free()
		await get_tree().process_frame
	log.append("%d failure(s)" % fails)
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	FileAccess.open("res://tests/_look/mesh_places_test.txt", FileAccess.WRITE).store_string("\n".join(log))
	print("\n".join(log))
	get_tree().quit()
