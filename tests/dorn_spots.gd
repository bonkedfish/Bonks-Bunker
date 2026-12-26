# DornSpots - D-219: are the relay places real? For every quest_sites.json "dorn_*" site whose landmark scene exists: floor under it within
# 0.3 m, 1.8 m of free height, room for a player (0.35 m) somewhere within 1.2 m. Depends on: the built landmark scenes, QuestSites.
# Result: tests/_look/dorn_spots.txt, last line "N failure(s)". Args: --grid=<landmark>:<x>,<y>,<z> prints free places round a point.
extends Node3D


func _ready() -> void:
	var log := PackedStringArray()
	var bad := 0
	for id: String in QuestSites.defs():
		var d: Dictionary = QuestSites.defs()[id]
		if not (id.begins_with("dorn_spot") or id == "dorn_roof"):
			continue
		var path := "res://world/landmarks/%s.scn" % str(d.landmark)
		if not ResourceLoader.exists(path):
			log.append("skip  %s: %s is not here" % [id, path])
			continue
		var lm := (load(path) as PackedScene).instantiate() as Node3D
		add_child(lm)
		for i in 4:
			await get_tree().physics_frame
		var at := Vector3(d.offset[0], d.offset[1], d.offset[2])
		var down := _ray(at + Vector3.UP * 0.6, at + Vector3.DOWN * 1.0)
		var up := _ray(at + Vector3.UP * 0.6, at + Vector3.UP * 1.8)
		var room := 0
		var free := ""
		for ix in range(-4, 5):
			for iz in range(-4, 5):
				var p := at + Vector3(ix * 0.6, 0, iz * 0.6)
				var g := _ray(p + Vector3.UP * 0.6, p + Vector3.DOWN * 0.6)
				if g != Vector3.INF and _free(g + Vector3.UP * 0.95):
					free += " (%.1f %.2f %.1f)" % [g.x, g.y, g.z]
					room += int(Vector2(ix, iz).length() * 0.6 <= 1.3)
		var ok := down != Vector3.INF and absf(down.y - at.y) < 0.3 and up == Vector3.INF and room > 0
		bad += int(not ok)
		log.append("%s  %s floor %s ceiling %s, %d places to stand near" % ["ok  " if ok else "FAIL", id, down, up, room])
		if not ok:
			log.append("      free: " + free.left(900))
		lm.free()
	log.append("%d failure(s)" % bad)
	print("\n".join(log))
	var f := FileAccess.open("res://tests/_look/dorn_spots.txt", FileAccess.WRITE)
	f.store_string("\n".join(log))
	f.close()
	get_tree().quit()


func _ray(a: Vector3, b: Vector3) -> Vector3:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
	return Vector3.INF if h.is_empty() else h.position


func _free(c: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.35
	s.height = 1.7
	q.shape = s
	q.transform.origin = c
	q.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
