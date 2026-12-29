# PlaceBuilding - D-224 builds one place of data/landmarks/places/<group>.json into a LandmarkKit: the shell and its rooms (place_shell.gd), the pieces outside ("out") and
# inside ("in") by name ([piece, x, z, yaw, {options}]; front = -z, storey "lv", height "y0"), then loot, lamps, doors that open and spawn markers.
# D-226 also signs, cars, nodes: see _extras().
# loot [id, name, table, x, z, [w, h, d], yaw, {y, lv, kind}]; spawns [id, enemy, x, z, yaw, lv, {up, night}]; lights [x, y, z, [r, g, b], energy, range, {lv, out}];
# doors [id, x, z, yaw, width, {name, key, kind, lv, open}] (scripts/world/place_door.gd). Depends on: PlaceMesh, place_shell.gd and the piece files below.
# D-226 a plan with "levels" has many storeys: tall_shell.gd draws it, every storey's meshes go into a file of their own (floors/<id>_<n>.scn) which PlaceFloors
# (scripts/world/place_floors.gd, node "Floors") shows; lamps, doors, loot and models of storey n stand under "Lv_<n>", so they are drawn with it.
extends RefCounted

const LOOT := preload("res://scenes/loot_container.tscn")
const Shell := preload("res://tools/landmarks/places/place_shell.gd")
const LOOKS := "res://data/landmarks/place_looks.json"
const DIR := "res://tools/landmarks/places/"
const Tall := preload("res://tools/landmarks/places/tall_shell.gd")
const FLOORS := "res://scripts/world/place_floors.gd"
const FLOOR_DIR := "res://world/landmarks/places/floors"
const PIECES := ["street", "roofs", "facade", "ward", "kitchen", "dining", "shop", "motel", "clinic", "police", "cinema", "hotel_front", "hotel_rooms", "hotel_halls", "camp_floor", "water_park", "park", "duster", "club_front", "club_yard", "club_rooms", "club_cellar", "brick_front", "brick_rooms", "brick_street", "brick_extra", "college_front", "college_rooms", "college_life", "college_yard", "college_arena"]
const PARKS := "res://tools/landmarks/parks/"  # D-227 N: what stands in town parks
const PARK_PIECES := ["playground", "splash_pad", "ball_field", "park_things"]
const DOOR := "res://scripts/world/place_door.gd"

static var _mods: Array = []
static var _tall := false


static func _ly(lv: int) -> float:
	return Tall.level_y(lv) if _tall else Shell.level_y(lv)


static func build(k: LandmarkKit, id: String, d: Dictionary) -> String:
	if _mods.is_empty():
		for m: String in PARK_PIECES:
			_mods.append(load(PARKS + m + ".gd"))
		for m: String in PIECES:
			if ResourceLoader.exists(DIR + m + ".gd"):
				var mod: GDScript = load(DIR + m + ".gd")
				if mod.can_instantiate():
					_mods.append(mod)
				else:
					push_error("places: %s.gd does not compile" % m)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var r := PlaceMesh.new()
	r.setup(k, rng)
	r.chunks = d.get("chunks", [])
	r.near_m = float(d.get("near", PlaceMesh.NEAR))
	r.far_mesh = bool(d.get("far_mesh", false))  # D-227 D
	r.lean = bool(d.get("lean", false))  # D-227
	r.out_m = float(d.get("out_m", 0.0))
	var tall := d.has("levels")
	_tall = tall
	if tall:
		var p := Tall.plan(d)
		r.as_zone["out"] = "o%d" % mini(5, d.levels.size())
		Tall.solids(k, d, p)
		Tall.skin(r, d, p)
		Tall.rooms(r, d, p, DataLoader.load_json(LOOKS).looks)
		r.plain()
	elif d.has("d") or d.has("rects"):
		var p := Shell.plan(d)
		Shell.solids(k, d, p)
		Shell.skin(r, d, p)
		if d.has("facade"):
			load(DIR + "facade.gd").dress_plan(r, d, p)
		Shell.rooms(r, d, p, DataLoader.load_json(LOOKS).looks)
		r.plain()
	for t: Array in d.get("out", []):
		r.zone = str((t[4] as Dictionary).get("zone", "out")) if t.size() > 4 else "out"  # D-227 "outn" = an outside part of its own, "d" = small things
		if t.size() > 4 and bool((t[4] as Dictionary).get("on_ground", false)):
			t = _on_ground(d, t)
		_piece(r, id, t, float((t[4] as Dictionary).get("up", 0.0)) if t.size() > 4 else 0.0)
	for t: Array in d.get("in", []):
		var o: Dictionary = t[4] if t.size() > 4 else {}
		var lv := int(o.get("lv", 0))
		r.zone = str(o.get("zone", "f%d" % lv)) if tall else ("out" if lv == 2 else r.zone_at(str(o.get("zone", "s" if lv == 1 else str(d.get("zone", "g")))), float(t[1]), float(t[2])))
		r.fy = _ly(lv)
		_piece(r, id, t, _ly(lv) + float(o.get("up", 0.0)))
	r.plain()
	assert(r._stack.is_empty())
	var n := r.finish_place(k.root)
	_place(k, id, d)
	if tall and not bool(d.get("closed", false)):  # (a house nobody can enter has no storeys to show)
		n = _storeys(k, id, d, r)
	return "%d meshes, %d triangles, %d models, %d loot, %d enemies, %d lamps" % [n, r.tris, r.props.props.size() if is_instance_valid(r.props) else 0, d.get("loot", []).size(), d.get("spawns", []).size(), d.get("lights", []).size()]


# D-226 one file per storey; the scene keeps a PlaceFloors that knows them, and the lamps, doors and boxes of a storey under one node.
static func _storeys(k: LandmarkKit, id: String, d: Dictionary, r: PlaceMesh) -> int:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FLOOR_DIR))
	var files := PackedStringArray()
	for lv in d.levels.size():
		var own := Node3D.new()
		own.name = "Storey"
		var path := "%s/%s_%d.scn" % [FLOOR_DIR, id, lv]
		for mi: MeshInstance3D in r.storeys.get(lv, []):
			own.add_child(mi)
			mi.owner = own
		var ps := PackedScene.new()
		ps.pack(own)
		ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
		files.append(path)
		own.free()
	var f := Node3D.new()
	f.name = "Floors"
	f.set_script(load(FLOORS))
	f.set("files", files)
	f.set("levels", PackedFloat32Array(d.levels))
	f.set("top", float(d.roof_y))
	var b: Array = d.box
	f.set("box", AABB(Vector3(b[0], -1.0, b[1]), Vector3(float(b[2]) - float(b[0]), float(d.roof_y) + 4.0, float(b[3]) - float(b[1]))))
	f.set("both", d.get("both", []))
	k.root.add_child(f)
	return k.root.get_child_count()


# D-227 a piece far from the house stands on the map's own ground ("on_ground"); "follow": it lies along the slope, w long.
static func _on_ground(d: Dictionary, t: Array) -> Array:
	var Site: GDScript = load(DIR + "site_ground.gd")
	var at := Vector2(d.at[0], d.at[1])
	var rot := deg_to_rad(float(d.get("rot", 0.0)))
	var y := func(x: float, z: float) -> float:
		var p := at + Vector2(x, z).rotated(-rot)
		return Site.height(at, p.x, p.y) - float(d.terrain_y)
	var o: Dictionary = (t[4] as Dictionary).duplicate()
	o["up"] = float(o.get("up", 0.0)) + y.call(float(t[1]), float(t[2]))
	if bool(o.get("follow", false)):
		var a := deg_to_rad(float(t[3]))
		var e := Vector2(cos(a), -sin(a)) * float(o.w) * 0.5
		var y0: float = y.call(float(t[1]) - e.x, float(t[2]) - e.y)
		var y1: float = y.call(float(t[1]) + e.x, float(t[2]) + e.y)
		o["up"] = (y0 + y1) * 0.5
		o["roll"] = rad_to_deg(atan2(y1 - y0, float(o.w)))
	return [t[0], t[1], t[2], t[3], o]


static func _under(k: LandmarkKit, n: Node, lv: int, tall: bool) -> void:
	if not tall:
		k.root.add_child(n)
		return
	var g := k.root.get_node_or_null("Lv_%d" % lv)
	if g == null:
		g = Node3D.new()
		g.name = "Lv_%d" % lv
		k.root.add_child(g)
	if n.get_parent():
		n.get_parent().remove_child(n)
	g.add_child(n)


static func _piece(r: PlaceMesh, id: String, t: Array, y: float) -> void:
	var o: Dictionary = t[4] if t.size() > 4 else {}
	r.push(Vector3(t[1], y, t[2]), float(t[3]) if t.size() > 3 else 0.0, 0.0, float(o.roll) if bool(o.get("follow", false)) else 0.0)
	var before := r.tris
	r.ghost = bool(o.get("ghost", false))
	var known := false
	for m: GDScript in _mods:
		if m.add(r, str(t[0]), o):
			known = true
			break
	if r.tris - before > 9000:
		print("    %d triangles: %s %s" % [r.tris - before, t[0], o])
	if not known:
		push_error("places: %s: no piece '%s'" % [id, t[0]])
	r.ghost = false
	r.plain()
	r.pop()


static func _place(k: LandmarkKit, id: String, d: Dictionary) -> void:
	var i := 0
	var tall := d.has("levels")
	for l: Array in d.get("lights", []):
		var o: Dictionary = l[6] if l.size() > 6 else {}
		var lamp := OmniLight3D.new()
		lamp.name = "Light_%d" % i
		var lv := int(o.get("lv", 0))
		var outside := bool(o.get("out", false))
		lamp.position = Vector3(l[0], float(l[1]) + (0.0 if outside else _ly(lv)), l[2])
		lamp.light_color = Color(l[3][0], l[3][1], l[3][2])
		lamp.light_energy = float(l[4])
		lamp.omni_range = float(l[5])
		lamp.shadow_enabled = false
		if outside:  # sign lamps do not shine through the wall into the rooms
			lamp.light_cull_mask = 0xFFFFF & ~((1 << 13) | (1 << 14))
		elif tall:
			lamp.light_cull_mask = 0xFFFFF & ~(1 << (14 if lv % 2 == 0 else 13))
		elif int(d.get("storeys", 1)) == 2:
			lamp.light_cull_mask = 0xFFFFF & ~(1 << (13 if lv == 1 else 14))
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 120.0 if outside else (26.0 if d.has("rects") else 45.0)
		lamp.distance_fade_length = 20.0
		_under(k, lamp, lv, tall and not outside)
		i += 1
	for l: Array in d.get("loot", []):
		var o: Dictionary = l[7] if l.size() > 7 else {}
		var y: float = _ly(int(o.get("lv", 0))) + float(o.get("y", 0.0))
		if bool(o.get("out", false)):
			y = float(o.get("y", 0.0))
		var box := k.place(LOOT, Transform3D(Basis(Vector3.UP, deg_to_rad(float(l[6]) if l.size() > 6 else 0.0)), Vector3(l[3], y, l[4])), {"container_id": "%s_%s" % [id, l[0]],
			"display_name": str(l[1]), "loot_table": str(l[2]), "size": Vector3(l[5][0], l[5][1], l[5][2]), "color": Color(0.36, 0.33, 0.30), "kind": str(o.get("kind", ""))}, "Loot_" + str(l[0]))
		if tall and not bool(o.get("out", false)):
			_under(k, box, int(o.get("lv", 0)), true)
	for s: Array in d.get("spawns", []):
		var mk := Marker3D.new()
		mk.name = "%s_%s" % [id, s[0]]
		mk.position = Vector3(s[2], (_ly(int(s[5]) if s.size() > 5 else 0) if d.has("d") or d.has("rects") else 0.0) + 0.05, s[3])
		mk.rotation.y = deg_to_rad(float(s[4]) if s.size() > 4 else 0.0)
		if s.size() > 6 and s[6] is Dictionary:  # D-227 {y: own height (a cellar), up: height of the ground there, night: true = only after dark (LairDirector)}
			var so: Dictionary = s[6]
			mk.position.y = float(so.y) + 0.05 if so.has("y") else mk.position.y + float(so.get("up", 0.0))
			if bool(so.get("night", false)):
				mk.set_meta("when", "night")
			for q: Array in [["when", "when"], ["wake", "wake_m"]]:  # "day" | "night": only then; wakes from that far
				if so.has(q[0]):
					mk.set_meta(q[1], so[q[0]])
		elif s.size() > 6:  # D-227 [.., level, height, "day" | "night"]
			mk.position.y = float(s[6]) + 0.05
			if s.size() > 7:
				mk.set_meta("when", str(s[7]))
		mk.set_meta("enemy", str(s[1]))
		mk.add_to_group("lair_spawns", true)
		if tall and absf(float(s[2])) < float(d.w) * 0.5 + 1.0 and absf(float(s[3])) < float(d.d) * 0.5 + 1.0:
			mk.set_meta("storey_m", 2.4)  # wakes when somebody is on its own storey (LairDirector)
		k.root.add_child(mk)
		if d.has("rects") and s.size() > 5:  # D-226 a big house wakes one storey at a time
			mk.set_meta("storey_m", 2.4)
	_extras(k, id, d)
	for q: Array in d.get("doors", []):
		var o: Dictionary = q[5] if q.size() > 5 else {}
		var n := StaticBody3D.new()
		n.name = "Door_" + str(q[0])
		n.set_script(load(DOOR))
		n.set("door_id", "%s_%s" % [id, q[0]])
		n.set("display_name", str(o.get("name", "Door")))
		n.set("key_item", str(o.get("key", "")))
		n.set("width", float(q[4]))
		n.set("height", float(o.get("h", 2.15)))
		n.set("look", str(o.get("kind", "motel")))
		var c: Array = o.get("color", [0.4, 0.3, 0.22])
		n.set("color", Color(c[0], c[1], c[2]))
		n.set("number", str(o.get("number", "")))
		n.position = Vector3(q[1], _ly(int(o.get("lv", 0))) + float(o.get("y", 0.0)), q[2])
		n.rotation.y = deg_to_rad(float(q[3]))
		n.set("swing_deg", float(o.get("swing", -96.0)))
		_under(k, n, int(o.get("lv", 0)), tall)


# D-226 signs [style, text, x, y, z, yaw, size, {lv}] (SignMaker; yaw 0 = read from +z), cars [body.state, x, z, yaw, paint, second, mode, wear, seed, {up}]
# (the fleet of D-225, with its boxes), nodes [script, name, {properties}, [x, y, z, yaw]?], and what shows one storey at a time (scripts/world/place_storeys.gd).
static func _extras(k: LandmarkKit, id: String, d: Dictionary) -> void:
	var i := 0
	for s: Array in d.get("signs", []):
		var o: Dictionary = s[7] if s.size() > 7 else {}
		var data := {"text": str(s[1]), "pos": [s[2], float(s[3]) + (_ly(int(o.lv)) if o.has("lv") else 0.0), s[4]], "yaw_deg": float(s[5]), "size": int(s[6]), "mount": str(o.get("mount", "painted")), "visible_m": float(o.get("vis", 24.0))}
		if o.has("color"):
			data["color"] = o.color
		if o.has("px"):
			data["px"] = o.px
		SignMaker.make(k.root, data, "Sign_%d" % i, str(s[0]))
		i += 1
	i = 0
	for c: Array in d.get("cars", []):
		var up := 0.035  # c[9] (D-227): {up: over the floor} or the height itself, on a street
		if c.size() > 9:
			up = 0.035 + float(c[9].up) if c[9] is Dictionary else float(c[9])
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(c[3]))), Vector3(c[1], up, c[2]))
		for m in CarFleet.nodes(CarFleet.fixed(c.slice(4, 9), str(c[0])), xf, "p%d" % i):
			k.root.add_child(m)
		for b: CollisionShape3D in CarFleet.colliders(str(c[0]), xf, "p%d" % i):
			k.body.add_child(b)
		i += 1
	for q: Array in d.get("npcs", []):  # D-227 [name, npc id, x, y, z, yaw]: somebody to talk to (data/npcs)
		k.place(preload("res://scenes/resident_npc.tscn"), Transform3D(Basis(Vector3.UP, deg_to_rad(float(q[5]))), Vector3(q[2], q[3], q[4])), {"npc_id": str(q[1])}, str(q[0]))
	for q: Array in d.get("nodes", []):
		var n: Node = load(str(q[0])).new()
		n.name = str(q[1])
		for key: String in q[2]:
			var v: Variant = q[2][key]
			n.set(key, Vector3(v[0], v[1], v[2]) if v is Array and n.get(key) is Vector3 else v)  # D-227 places and turns
		if q.size() > 3:  # D-227 [x, y, z, yaw]
			(n as Node3D).position = Vector3(q[3][0], q[3][1], q[3][2])
			(n as Node3D).rotation.y = deg_to_rad(float(q[3][3]))
		k.root.add_child(n)
	if d.has("rects"):
		var n := Node3D.new()
		n.name = "Storeys"
		n.set_script(load("res://scripts/world/place_storeys.gd"))
		n.set("rects", d.rects)
		n.set("open_to_both", d.get("tall", []))
		k.root.add_child(n)
