# LandmarkFloors - D-214: makes the drawn floors, paths and courts of the hand-built landmarks that nothing holds up solid
# (data/map/landmark_floors.json says which), without touching the landmark scenes: one small scene per landmark in
# world/generated/landmark_floors/ with a body "Paving" in the landmark's own space, ramps at every open edge
# (SolidGround), plus ramps where a slab that is solid already ends in a step of "ledge_m". LandmarkLoader adds it. Run after the landmarks or the map cells were built again; takes a minute or two.
# It also takes drawn earth banks off the floors of the landmarks in "clear_banks" (changes those few map cells' drawn ground).
# Log: tests/_look/landmark_floors_built.txt, last line "DONE ...".
# Depends on: LandmarkPlacer, SolidGround, GroundTris, streets.json "solid".
extends Node3D

const Placer := preload("res://tools/map_import/landmark_placer.gd")
const SolidGround := preload("res://tools/map_import/solid_ground.gd")
const GroundTris := preload("res://tools/map_import/ground_tris.gd")
const SolidifyCells := preload("res://tools/map_import/solidify_cells.gd")


# A height lookup that also sees everything solid that is there already (the landmark's own colliders, the map's ground).
class SolidLook extends "res://tools/map_import/ground_tris.gd":
	var space: PhysicsDirectSpaceState3D
	var from_y := 0.0
	var _q := PhysicsRayQueryParameters3D.new()

	func top(x: float, z: float, below := INF) -> Array:
		var best: Array = super(x, z, below)
		_q.from = Vector3(x, from_y, z)
		_q.to = Vector3(x, from_y - 3.0, z)
		var hit := space.intersect_ray(_q)
		if not hit.is_empty() and hit.position.y > best[0] and hit.position.y <= below:
			return [hit.position.y, 0]  # triangle 0 is a stand-in of kind "solid"
		return best


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	get_window().mode = Window.MODE_MINIMIZED
	var t0 := Time.get_ticks_msec()
	var data: Dictionary = DataLoader.load_json("res://data/map/landmark_floors.json")
	var tuning: Dictionary = DataLoader.load_json("res://data/art/streets.json").solid
	var placer := Placer.new(self)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cells-dir="):  # for a try on copies
			placer.cells_dir = a.trim_prefix("--cells-dir=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Placer.FLOORS_DIR))
	var out := PackedStringArray()
	var failed := 0
	var made := 0
	for key: String in data.landmarks:
		if not placer.all.has(key):
			out.append("FAIL %s: no such landmark" % key)
			failed += 1
	for f in DirAccess.get_files_at(Placer.FLOORS_DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Placer.FLOORS_DIR + "/" + f))
	for key: String in placer.keys():
		if not placer.all.has(key) or not ResourceLoader.exists(str(placer.all[key].scene)):
			out.append("FAIL %s: no such landmark or scene" % key)
			failed += 1
			continue
		var node := placer.place(key, true)
		var r: Array = await _build(node, data.landmarks.get(key, []), data, tuning, placer)
		var body: StaticBody3D = r[0]
		node.free()
		if body.get_child_count() == 0 and not data.landmarks.has(key):
			body.free()
			continue
		var err := _save(body, "%s/%s.scn" % [Placer.FLOORS_DIR, key])
		made += int(err == OK)
		failed += int(err != OK)
		out.append("%s %s: %s" % ["ok  " if err == OK else "FAIL", key, r[1]])
		_log(out, "working")
	for key: String in data.clear_banks:
		if placer.all.has(key) and ResourceLoader.exists(str(placer.all[key].scene)):
			var node := placer.place(key, true)
			out.append(_clear_banks(node, placer))
			node.free()
	out.append("DONE in %.0f s: %d landmarks, %d failed" % [(Time.get_ticks_msec() - t0) / 1000.0, made, failed])
	print("\n".join(out))
	_log(out, "")
	get_tree().quit()


func _build(node: Node3D, names: Array, data: Dictionary, tuning: Dictionary, placer: Placer) -> Array:
	var patches: Array = []
	var box := AABB(node.position, Vector3.ZERO)
	var missing := PackedStringArray()
	for nm: String in names:
		var found := false
		for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			var own := str(mi.name)
			if mi.mesh == null or not (own == "Mesh_" + nm or own == nm or own.trim_prefix(nm + "_").is_valid_int() or (own.begins_with("Mesh_" + nm + "_") and _is_block(own.trim_prefix("Mesh_" + nm + "_")))):
				continue
			found = true
			var faces := {}
			GroundTris._split(faces, mi.global_transform * mi.mesh.get_faces(), "floor")
			for p: PackedVector3Array in _patches(faces.get("floor", PackedVector3Array())):
				patches.append(p)
				for v in p:
					box = box.expand(v)
		if not found:
			missing.append(nm)
	var slabs := _slabs(node)
	for p: PackedVector3Array in slabs:
		for v in p:
			box = box.expand(v)
	placer.add_ground(box.grow(4.0))
	for i in 3:
		await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var keep: Array = []
	var look := SolidLook.new()
	look.space = space
	look.add(PackedVector3Array([Vector3(0, -1e6, 0), Vector3(1, -1e6, 0), Vector3(0, -1e6, 1)]), "solid")
	for p: PackedVector3Array in patches:
		if _min_side(p) >= float(data.min_side_m) and _hollow(p, space, float(data.min_gap_m), float(data.max_gap_m)):
			keep.append(p)
			look.add(p, "floor")
	var solid := SolidGround.new()
	solid.set_up(look, tuning)
	var tris := PackedVector3Array()
	var tops := 0
	for p: PackedVector3Array in keep:
		look.from_y = _top_y(p) + 0.3
		tris.append_array(p)
		tops += p.size() / 3
		var ramps := solid._ramps({"floor": p})
		tris.append_array(ramps.hard)
		tris.append_array(ramps.bank)
	var floor_ramps := tris.size() / 3 - tops
	solid.wanted = _is_way_up.bind(space, Vector2(data.ledge_m[0], data.ledge_m[1]))
	for p: PackedVector3Array in slabs:
		var m := (p[0] + p[1] + p[2]) / 3.0
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(m + Vector3.UP * 0.05, m + Vector3.DOWN * 0.05, 1))
		if hit.is_empty() or absf(hit.position.y - m.y) > 0.01:
			continue  # only drawn: those are listed by name
		look.from_y = _top_y(p) + 0.3
		var ramps := solid._ramps({"floor": p})
		tris.append_array(ramps.hard)
		tris.append_array(ramps.bank)
	var body := StaticBody3D.new()
	body.name = "SolidFloors"
	var inv := node.global_transform.affine_inverse()
	var local := PackedVector3Array()
	for v in tris:
		local.append(((inv * v) * 1024.0).round() / 1024.0)
	if not local.is_empty():
		var c := CollisionShape3D.new()
		c.name = "Shape"
		var s := ConcavePolygonShape3D.new()
		s.backface_collision = true
		s.set_faces(local)
		c.shape = s
		body.add_child(c)
		c.owner = body
	return [body, "%d of %d pieces, %d floor + %d ramp triangles, %d ramp triangles at ledges%s" % [keep.size(), patches.size(), tops,
		floor_ramps, tris.size() / 3 - tops - floor_ramps,
		"" if missing.is_empty() else ", NOT FOUND: " + ", ".join(missing)]]


# Every flat piece of the landmark near its ground level that a body could stand on.
static func _slabs(node: Node3D) -> Array:
	var out: Array = []
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var faces := {}
		GroundTris._split(faces, mi.global_transform * mi.mesh.get_faces(), "floor")
		for p: PackedVector3Array in _patches(faces.get("floor", PackedVector3Array())):
			if absf(p[0].y - node.position.y) < 1.2 and _min_side(p) > 0.9:
				out.append(p)
	return out


# Is this open edge (a, b; the ramp's foot c, d) a step of ledge_m that somebody would walk up: free above the slab and
# in front of it?
static func _is_way_up(a: Vector3, b: Vector3, c: Vector3, d: Vector3, space: PhysicsDirectSpaceState3D, high: Vector2) -> bool:
	var top := (a + b) * 0.5
	var foot := (c + d) * 0.5
	var rise := top.y - foot.y
	if rise < high.x or rise > high.y or maxf(a.y - c.y, b.y - d.y) > high.y * 1.2 or absf(a.y - b.y) > a.distance_to(b) * 0.1:
		return false  # (the flank of a ramp or stair is no way up)
	var inward := Vector3(top.x - foot.x, 0, top.z - foot.z).normalized()
	var on := top + inward * 0.35
	for ray: Array in [[foot + Vector3.UP * (rise + 0.9), on + Vector3.UP * 0.9], [on + Vector3.UP * 0.15, on + Vector3.UP * 1.75]]:
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(ray[0], ray[1], 1)).is_empty():
			return false
	return true


# Takes the drawn earth banks (solid_ground.gd) that lie on this landmark's drawn floors out of the map cells; their
# colliders stay, as the invisible ramp between the floor and the sidewalk. A cell without any is left alone.
func _clear_banks(node: Node3D, placer: Placer) -> String:
	var look := GroundTris.new()
	var box := AABB(node.position, Vector3.ZERO)
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var faces := {}
		GroundTris._split(faces, mi.global_transform * mi.mesh.get_faces(), "floor")
		for p: PackedVector3Array in _patches(faces.get("floor", PackedVector3Array())):
			if absf(p[0].y - node.position.y) < 0.6 and _min_side(p) > 0.9:
				look.add(p, "floor")
				for v in p:
					box = box.expand(v)
	var gone := 0
	var saver := SolidifyCells.new()
	saver._dir = placer.cells_dir
	saver._keep = placer.cells_dir + "_before_solid"
	for c: Vector2i in placer.cells_under(box):
		var ps := ResourceLoader.load(placer.cell_path(c), "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		if ps == null:
			continue
		var cell := ps.instantiate() as Node3D
		var mi := cell.get_node_or_null("Terrain/Mesh") as MeshInstance3D
		var n := 0
		if mi and cell.has_meta(SolidGround.META):
			var arr := mi.mesh.surface_get_arrays(0)
			var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var left := PackedInt32Array()
			for i in range(0, idx.size(), 3):
				var a := pos[idx[i]]
				var b := pos[idx[i + 1]]
				var d := pos[idx[i + 2]]
				var drop := absf(col[idx[i]].r - 0.5) < 0.004 and absf(col[idx[i + 1]].r - 0.5) < 0.004 and absf(col[idx[i + 2]].r - 0.5) < 0.004 \
					and absf((b - a).cross(d - a).normalized().y) < 0.995
				if drop:
					var m := (a + b + d) / 3.0
					var under := look.top(m.x, m.z, m.y + 0.02)
					drop = under[1] >= 0 and m.y - under[0] < 0.3
				if drop:
					n += 1
				else:
					left.append_array([idx[i], idx[i + 1], idx[i + 2]])
			if n > 0:
				arr[Mesh.ARRAY_INDEX] = left
				var mesh := ArrayMesh.new()
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
				mi.mesh = mesh
				var err := saver._replace(cell, c, false)
				if err != "":
					cell.free()
					saver.free()
					return "FAIL %s: cell %s: %s" % [node.name, c, err]
		gone += n
		cell.free()
	saver.free()
	return "ok   %s: %d pieces of earth bank taken off its floors" % [node.name, gone]


# The triangles in pieces that hang together.
static func _patches(v: PackedVector3Array) -> Array:
	var parent := PackedInt32Array(range(v.size() / 3))
	var at := {}
	for t in v.size() / 3:
		for k in 3:
			var key := Vector3i((v[t * 3 + k] * 100.0).round())
			if not at.has(key):
				at[key] = t
				continue
			var a := t
			var b: int = at[key]
			while parent[a] != a:
				a = parent[a]
			while parent[b] != b:
				b = parent[b]
			parent[a] = b
	var out := {}
	for t in v.size() / 3:
		var r := t
		while parent[r] != r:
			r = parent[r]
		if not out.has(r):
			out[r] = PackedVector3Array()
		out[r].append_array([v[t * 3], v[t * 3 + 1], v[t * 3 + 2]])
	return out.values()


# Roughly the narrower side: of the box round it, turned to its longest edge, and never more than area allows.
static func _min_side(v: PackedVector3Array) -> float:
	var area := 0.0
	var axis := Vector2.RIGHT
	var longest := 0.0
	for i in range(0, v.size(), 3):
		area += (v[i + 1] - v[i]).cross(v[i + 2] - v[i]).length() * 0.5
		for k in 3:
			var e := v[i + (k + 1) % 3] - v[i + k]
			if absf(e.y) < 0.01 and e.length() > longest:
				longest = e.length()
				axis = Vector2(e.x, e.z).normalized()
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in v:
		var q := Vector2(Vector2(p.x, p.z).dot(axis), Vector2(p.x, p.z).cross(axis))
		lo = lo.min(q)
		hi = hi.max(q)
	return minf(minf(hi.x - lo.x, hi.y - lo.y), area / maxf(maxf(hi.x - lo.x, hi.y - lo.y), 0.01))


static func _top_y(v: PackedVector3Array) -> float:
	var y := -INF
	for p in v:
		y = maxf(y, p.y)
	return y


# Is the solid ground between `from` and `to` metres under some of its spots, and further down under few? (Seats and beds
# hang higher: those are no floors.)
static func _hollow(v: PackedVector3Array, space: PhysicsDirectSpaceState3D, from: float, to: float) -> bool:
	var sunk := 0
	var high := 0
	for i in range(0, v.size(), 3):
		for w: Vector3 in [Vector3(0.34, 0.33, 0.33), Vector3(0.8, 0.1, 0.1), Vector3(0.1, 0.8, 0.1), Vector3(0.1, 0.1, 0.8)]:
			var p := v[i] * w.x + v[i + 1] * w.y + v[i + 2] * w.z
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.1, p + Vector3.DOWN * 0.9, 1))
			if hit.is_empty() or hit.position.y < p.y - to:
				high += 1
			elif hit.position.y < p.y - from:
				sunk += 1
	return sunk > 0 and high <= sunk * 2


func _save(body: StaticBody3D, path: String) -> int:
	if body.get_child_count() == 0:
		return ERR_DOES_NOT_EXIST  # listed, but nothing to do: the list is wrong
	var packed := PackedScene.new()
	var err := packed.pack(body)
	body.free()
	return err if err != OK else ResourceSaver.save(packed, path, ResourceSaver.FLAG_COMPRESS)


func _log(out: PackedStringArray, last: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/landmark_floors_built.txt", FileAccess.WRITE)
	f.store_string("\n".join(out) + "\n" + last)
	f.close()


# D-218: LandmarkKit cuts a material's mesh into blocks: Mesh_tile_0_0_n1.
func _is_block(tail: String) -> bool:
	for part in tail.split("_"):
		if not part.trim_prefix("n").is_valid_int():
			return false
	return true
