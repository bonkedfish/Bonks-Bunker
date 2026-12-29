# GhostFloorProbe - D-221: sheets you walk through. On every landmark it stands a 1.8 m body on each solid spot (0.5 m
# grid, every storey, stairs too) and looks for drawn flat faces at least MIN_SIDE wide between its shins and its head
# that have no body: a floor hanging over a stair (the Archway), a ceiling at chest height, a deck without a collider.
# Writes tests/_look/ghost_floors.txt: per landmark the sheets (mesh, height, spots under it, of these on stairs or
# ramps), "N failure(s)" = sheets over stairs, not in landmark_floors.json
# "not_floor"; "look" = over more than 12 flat spots (attics and shelves nobody gets to are in here too).
# Args: --only=<key prefix>. Depends on: LandmarkPlacer, LandmarkFloors (pieces), GroundTris.
extends Node3D

const Placer := preload("res://tools/map_import/landmark_placer.gd")
const Floors := preload("res://tools/map_import/landmark_floors.gd")
const GroundTris := preload("res://tools/map_import/ground_tris.gd")
const STEP := 0.5
const MOST := 160.0      # m, bigger places round their middle only
const MIN_SIDE := 1.2
const SHIN := 0.25
const HEAD := 1.75


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	var placer := Placer.new(self)
	var skip: Dictionary = DataLoader.load_json("res://data/map/landmark_floors.json").get("not_floor", {})
	var out := PackedStringArray()
	var fails := 0
	for key: String in placer.keys(only):
		var node := placer.place(key, true)
		placer.add_floors(node, key)
		var found := await _check(node, skip.get(key, []))
		node.free()
		for f: Array in found:
			var bad: bool = f[3] > 0
			fails += int(bad)
			out.append("%s %-20s %-28s %.2f m over the floor at local %s: %d spots, %d on stairs" % ["FAIL" if bad else ("look" if f[2] > 12 else "note"), key, f[0], f[1], f[4], f[2], f[3]])
		if found.is_empty():
			out.append("ok   " + key)
		_save(out, "working")
	_save(out, "%d failure(s)\nDONE" % fails)
	print("\n".join(out), "\n%d failure(s)" % fails)
	get_tree().quit()


func _check(lm: Node3D, not_floor: Array) -> Array:
	var look := GroundTris.new()
	var names := PackedStringArray()
	var lo := Vector2(INF, INF)
	var hi := -lo
	var top := -INF
	for mi: MeshInstance3D in lm.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var faces := {}
		GroundTris._split(faces, mi.global_transform * mi.mesh.get_faces(), "x")
		for p: PackedVector3Array in Floors._patches(faces.get("x", PackedVector3Array())):
			if Floors._min_side(p) < MIN_SIDE or not_floor.any(func(n: String) -> bool: return str(mi.name).contains(n)):
				continue
			var n := (p[1] - p[0]).cross(p[2] - p[0]).normalized()
			if absf(n.y) < 0.98:
				continue  # a sloped sheet is a roof, not a floor
			look.add(p, str(names.size()))
			names.append(str(mi.name))
			for v in p:
				lo = lo.min(Vector2(v.x, v.z))
				hi = hi.max(Vector2(v.x, v.z))
				top = maxf(top, v.y)
	if names.is_empty():
		return []
	var mid := (lo + hi) * 0.5
	lo = lo.max(mid - Vector2.ONE * MOST * 0.5)
	hi = hi.min(mid + Vector2.ONE * MOST * 0.5)
	for i in 3:
		await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.hit_back_faces = false
	var sheets := {}   # [name, height over local 0 in dm] -> [name, over the floor, spots, on stairs, where]
	var x := lo.x + 0.13
	while x < hi.x:
		var z := lo.y + 0.17
		while z < hi.y:
			var y := top + 3.0
			for storey in 14:
				q.from = Vector3(x, y, z)
				q.to = Vector3(x, lm.global_position.y - 12.0, z)
				var hit := space.intersect_ray(q)
				if hit.is_empty():
					break
				var at: Vector3 = hit.position
				if hit.normal.y > 0.6 and y - at.y > 1.8 or (storey == 0 and hit.normal.y > 0.6):
					for t in look.near(x, z):
						var h := look.height_in(t, x, z)
						if h > at.y + SHIN and h < at.y + HEAD:
							var nm := names[int(look.kinds[t])]
							var local := lm.to_local(Vector3(x, h, z))
							var k := [nm, roundi(local.y * 10.0)]
							if not sheets.has(k):
								sheets[k] = [nm, h - at.y, 0, 0, local.snapped(Vector3.ONE * 0.1)]
							sheets[k][2] += 1
							sheets[k][3] += int(hit.normal.y < 0.985)
							break
				y = at.y - 0.05
			z += STEP
		x += STEP
	return sheets.values()


func _save(out: PackedStringArray, last: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/ghost_floors.txt", FileAccess.WRITE)
	f.store_string("\n".join(out) + "\n" + last)
	f.close()
