# WallArtBuilder — D-158 graffiti tags, survivor search marks, spray-painted warnings, peeling old ads, faded
# murals and rust streaks as Decals on the generated buildings' walls (offline map import), from
# data/art/wall_art.json by string ID. Walls and AC units come from HouseDetails (cell "wall_edges" / "rust_spots");
# placement is seeded per building so a re-import gives the same walls. One "WallArt" holder per cell, at most
# max_per_cell decals, group "wall_art" (Graphics fades them from the tier's wall_art_m). Hand-built landmarks are
# not generated, so never touched.
# Depends on: DataLoader, BuildingLooks (rand01), build_cells.gd (bc).
class_name WallArtBuilder
extends RefCounted

const DATA_PATH := "res://data/art/wall_art.json"

var data: Dictionary
var error := ""
var counts := {}
var examples := {}  # kind -> [x, y, z, out x, out z]: the first decal of each kind in a saved cell, for tests/wall_art_look
var _tex := {}
var _win: Dictionary  # building_looks.json "window": art stays on the piers between windows
var _sun := Vector3.BACK  # toward the game's sun (BuildingLooks.sun_side)


func _init() -> void:
	data = DataLoader.load_json(DATA_PATH)
	_win = DataLoader.load_json("res://data/art/building_looks.json").get("window", {})
	_sun = BuildingLooks.sun_side()
	for key in ["textures_dir", "depth_m", "fade_m", "max_per_cell", "kinds", "rules"]:
		if not data.has(key):
			error = "%s: missing '%s'" % [DATA_PATH, key]
			return
	for k: String in data.kinds:
		for t: String in data.kinds[k].textures:
			_tex[t] = load("%s/%s.png" % [data.textures_dir, t])
			if _tex[t] == null:
				error = "%s: texture %s missing" % [DATA_PATH, t]


func place(bc: Node) -> int:
	var n := 0
	for key: Vector2i in bc._cells:
		var cell: Dictionary = bc._cells[key]
		var by_building := {}
		for w: Array in cell.get("wall_edges", []):
			(by_building.get_or_add(w[7], []) as Array).append(w)
			_side_example(cell, w)
		for centre: Vector2 in by_building:
			n += _building(cell, centre, by_building[centre])
		var ac: Dictionary = data.rules.get("ac_rust", {})
		for s: Array in cell.get("rust_spots", []):
			var p: Vector3 = s[0]
			if BuildingLooks.rand01(Vector2(p.x, p.z), 90) < float(ac.get("chance", 0.0)):
				n += int(_decal(cell, "rust", Vector2(p.x, p.z), p, s[1], s[2], 0))
	return n


func _building(cell: Dictionary, centre: Vector2, walls: Array) -> int:
	var made := 0
	var salt := 91
	var used := {}  # "wall start + pier" already holding a piece of art on this building
	for id: String in data.rules:
		var r: Dictionary = data.rules[id]
		salt += 3
		if r.has("at"):
			continue
		var cls := str(walls[0][5])
		if r.get("classes", "any") is Array and not cls in r.classes:
			continue
		if cls in r.get("not_classes", []):
			continue
		if BuildingLooks.rand01(centre, salt) >= float(r.chance):
			continue
		var pick: Array = []
		for w: Array in walls:
			var front: bool = w[4]
			var length := (w[0] as Vector2).distance_to(w[1])
			var tall := float(w[3]) - float(w[2])
			if (r.walls == "front" and not front) or (r.walls == "side" and front) or length < float(r.get("min_edge_m", 2.5)) \
					or tall < float(r.get("min_wall_m", 2.4)) or (bool(r.get("no_windows", false)) and bool(w[8])):
				continue
			pick.append(w)
		if pick.is_empty():
			continue
		if r.has("spacing_m"):  # rust down from the roof line, along every fitting wall
			for w: Array in pick:
				made += _along_top(cell, centre, w, r)
			continue
		var w: Array = pick[int(BuildingLooks.rand01(centre, salt + 1) * pick.size()) % pick.size()]
		var k: Dictionary = data.kinds[r.kind]
		var a: Vector2 = w[0]
		var b: Vector2 = w[1]
		var length := a.distance_to(b)
		var size := lerpf(float(k.size_m[0]), float(k.size_m[1]), BuildingLooks.rand01(centre, salt + 2))
		var tall := float(w[3]) - float(w[2])
		size = minf(size, minf(length - 0.6, (tall - 0.4) / float(k.aspect)))
		if size < float(k.size_m[0]) * 0.6:
			continue
		var t := length * 0.5
		if r.has("beside_door_m"):
			var off := float(r.beside_door_m) + size * 0.5
			if off + size * 0.5 > length * 0.5 - 0.2:
				continue
			t += off * (1.0 if BuildingLooks.rand01(centre, salt + 4) < 0.5 else -1.0)
		else:
			t = lerpf(size * 0.5 + 0.3, length - size * 0.5 - 0.3, BuildingLooks.rand01(centre, salt + 5))
		if bool(w[8]) and not r.has("spacing_m"):  # a wall with windows: onto the nearest pier between two of them
			var sp := float(_win.spacing_m)
			var nwin := floori(length / sp)
			if nwin < 2:
				continue
			var margin := (length - nwin * sp) * 0.5
			t = margin + sp * clampi(roundi((t - margin) / sp), 1, nwin - 1)
			size = minf(size, sp - float(_win.width_m) - 0.2)
			if size < float(k.size_m[0]) * 0.5:
				continue
		var spot := "%s:%d" % [str(a), roundi(t)]
		if used.has(spot):
			continue
		used[spot] = true
		var h := tall * 0.5
		if r.height_m is Array:
			h = clampf(lerpf(float(r.height_m[0]), float(r.height_m[1]), BuildingLooks.rand01(centre, salt + 6)), size * float(k.aspect) * 0.5 + 0.1, tall - size * float(k.aspect) * 0.5 - 0.1)
		var e := (b - a) / length
		var p := Vector3(a.x, float(w[2]) + h, a.y) + Vector3(e.x, 0.0, e.y) * t
		made += int(_decal(cell, str(r.kind), centre, p, Vector3(e.x, 0.0, e.y), Vector3(e.y, 0.0, -e.x), salt, size))
	return made


func _along_top(cell: Dictionary, centre: Vector2, w: Array, r: Dictionary) -> int:
	var a: Vector2 = w[0]
	var b: Vector2 = w[1]
	var length := a.distance_to(b)
	var e := (b - a) / length
	var made := 0
	var t := float(r.spacing_m) * 0.5
	var i := 0
	while t < length - 0.5:
		var key := centre + Vector2(t, i)
		if BuildingLooks.rand01(key, 120) < 0.5:
			var k: Dictionary = data.kinds[r.kind]
			var size := lerpf(float(k.size_m[0]), float(k.size_m[1]), BuildingLooks.rand01(key, 121))
			var top := float(w[3]) - float(r.below_top_m)
			var p := Vector3(a.x, top - size * float(k.aspect) * 0.5, a.y) + Vector3(e.x, 0.0, e.y) * t
			made += int(_decal(cell, str(r.kind), key, p, Vector3(e.x, 0.0, e.y), Vector3(e.y, 0.0, -e.x), 122, size))
		t += float(r.spacing_m)
		i += 1
	return made


# One decal of `kind` centred at p on the wall whose outward normal is `out` (right = along the wall).
func _decal(cell: Dictionary, kind: String, key: Vector2, p: Vector3, right: Vector3, out: Vector3, salt: int, size := -1.0) -> bool:
	var root: Node3D = cell.root
	var holder := root.get_node_or_null("WallArt") as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = "WallArt"
		root.add_child(holder)
	if holder.get_child_count() >= int(data.max_per_cell):
		return false
	var k: Dictionary = data.kinds[kind]
	var texs: Array = k.textures
	if size <= 0.0:
		size = lerpf(float(k.size_m[0]), float(k.size_m[1]), BuildingLooks.rand01(key, salt + 7))
	var d := Decal.new()
	d.name = "%s_%d" % [kind, holder.get_child_count()]
	d.texture_albedo = _tex[str(texs[int(BuildingLooks.rand01(key, salt + 8) * texs.size()) % texs.size()])]
	d.size = Vector3(size, float(data.depth_m), size * float(k.aspect))
	d.modulate = Color(1, 1, 1, float(k.alpha))
	d.upper_fade = 0.2
	d.lower_fade = 0.2
	d.normal_fade = 0.5  # stays off the side walls round a corner
	d.distance_fade_enabled = true
	d.distance_fade_begin = 60.0  # Graphics replaces this with the tier's wall_art_m
	d.distance_fade_length = float(data.fade_m)
	# X = the viewer's right (outside), Y = out of the wall (projects back onto it), Z = down: the image's top is up.
	d.transform = Transform3D(Basis(-right, out, Vector3.DOWN), p)
	d.add_to_group("wall_art", true)
	holder.add_child(d)
	counts[kind] = int(counts.get(kind, 0)) + 1
	if not examples.has(kind) and not cell.get("context", false):
		examples[kind] = [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01), snappedf(out.x, 0.001), snappedf(out.z, 0.001)]
	return true


# The first long sunny and shady house wall (facing toward / away from the game's sun) in a saved cell, for the D-158 bleach / moss shots.
func _side_example(cell: Dictionary, w: Array) -> void:
	if cell.get("context", false) or str(w[5]) != "house" or bool(w[6]):
		return
	var a: Vector2 = w[0]
	var b: Vector2 = w[1]
	if a.distance_to(b) < 7.0:
		return
	var e := (b - a).normalized()
	var out := Vector2(e.y, -e.x)
	var facing := out.dot(Vector2(_sun.x, _sun.z))
	var kind := "wall_sunny" if facing > 0.7 else ("wall_shady" if facing < -0.7 else "")
	if kind != "" and not examples.has(kind):
		var m := (a + b) * 0.5
		examples[kind] = [snappedf(m.x, 0.01), snappedf(float(w[2]) + 1.5, 0.01), snappedf(m.y, 0.01), snappedf(out.x, 0.001), snappedf(out.y, 0.001)]
