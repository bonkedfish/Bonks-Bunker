# VendorGroundTest - D-222 does every one of the six stands fit where it is meant to be: loads the real map cell and the landmark,
# drops the stand onto the ground and looks for things in its way (6 x 2.3 x 4.6 m) and how much the ground slopes under it.
# Cells or landmarks that are not on this machine are skipped and counted. No window needed. Prints "N failure(s)".
# Run: Godot --headless --path . res://tests/vendor_ground_test.tscn. Depends on: VendorDirector, map cells, landmarks, data/map/streaming.json.
extends Node3D


func _ready() -> void:
	var fails := 0
	var skipped := 0
	ResourceLoader.set_abort_on_missing_resources(false)  # a copy of the game without every texture
	var index := DataLoader.load_json(str(DataLoader.load_json("res://data/map/streaming.json").index_path))
	var lms := DataLoader.load_json("res://data/map/landmarks.json")
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var d := VendorDirector.new()
	d.name = "Vendors"
	add_child(d)
	for id: String in d.stands:
		var s: VendorStand = d.stands[id]
		var at := s.global_position
		var key := "%d_%d" % [floori((at.x - float(index.origin[0])) / float(index.cell_size)), floori((at.z - float(index.origin[1])) / float(index.cell_size))]
		var path := str(index.cells.get(key, {}).get("near", ""))
		if not ResourceLoader.exists(path):
			print("  %s: cell %s is not here, skipped" % [id, key])
			skipped += 1
			continue
		var cell := (load(path) as PackedScene).instantiate() as Node3D
		add_child(cell)
		var name_ := str(VendorDB.get_vendor(id).landmark)
		var lm: Dictionary = lms[name_]
		var place := (load(str(lm.scene)) as PackedScene).instantiate() as Node3D
		place.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(lm.get("rotation_deg", 0.0)))), proj.to_world(float(lm.lat), float(lm.lon), float(index.landmarks.get(name_, 0.0))))
		place.set_script(null)
		add_child(place)
		for i in 3:
			await get_tree().physics_frame
		var ok := s.settle()
		await get_tree().physics_frame
		var space := get_world_3d().direct_space_state
		var skip: Array[RID] = [s.npc.get_rid(), s.looks.body.get_rid()]
		var lo := INF
		var hi := -INF
		for c: Vector3 in [Vector3(-2, 0, -1.7), Vector3(2, 0, -1.7), Vector3(2, 0, 1.7), Vector3(-2, 0, 1.7), Vector3(0, 0, -3.0)]:
			var p := s.global_transform * c
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p + Vector3.DOWN * 4.0, VendorStand.GROUND_MASK, skip))
			if not hit.is_empty():
				lo = minf(lo, hit.position.y - s.global_position.y)
				hi = maxf(hi, hit.position.y - s.global_position.y)
		var q := PhysicsShapeQueryParameters3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(6.0, 2.3, 4.6)
		q.shape = box
		q.transform = s.global_transform * Transform3D(Basis(), Vector3(0, 1.6, -0.2))
		q.exclude = skip
		var names := []
		for h: Dictionary in space.intersect_shape(q, 12):
			names.append(str((h.collider as Node).get_path()).right(60))
		var good := ok and names.is_empty() and hi - lo < 0.3
		fails += int(not good)
		print("  %s %s: on %.2f, ground %.2f to %.2f m, in the way: %s" % ["ok  " if good else "FAIL", id, s.global_position.y, lo, hi, names])
		cell.free()
		place.free()
		await get_tree().physics_frame
	print("vendor_ground_test: %d failure(s), %d skipped" % [fails, skipped])
	get_tree().quit(1 if fails > 0 else 0)
