# StoryBuilder — D-150 abandoned-story scenes for the map import (offline only), from data/art/stories.json by string ID:
#   make_assets(clutter)  builds the StoryMesh props as extra clutter kinds (MultiMesh-instanced like every other prop);
#   place(bc)             gives every cell of the batch per_cell [min, max] scenes, picked by weight and seeded by the
#                         cell, each laid out in its own frame at a spot of its 'where' kind (road lane, house front
#                         door, open ground, a non-house building's entrance). Pieces: props, cars, decals, decal
#                         trails, a note on the door (paper + Label3D line), and rarely a loot spot.
# New scenes are data only (stories.json). Hand-built landmarks are untouched (no_plant rects refused).
# Depends on: DataLoader, StoryMesh, VegetationBuilder, DecalBuilder, build_cells.gd (bc).
class_name StoryBuilder
extends RefCounted

const DATA_PATH := "res://data/art/stories.json"
const ROAD_KINDS := ["primary", "secondary", "tertiary", "residential", "unclassified"]

var data: Dictionary
var error := ""
var counts := {}


func _init() -> void:
	data = DataLoader.load_json(DATA_PATH)
	for key in ["per_cell", "props", "scenes", "house_classes", "entrance_not_classes", "open_clear_m", "note_visible_m"]:
		if not data.has(key):
			error = "%s: missing '%s'" % [DATA_PATH, key]
	for id: String in data.get("scenes", {}):
		var sc: Dictionary = data.scenes[id]
		if not str(sc.get("where", "")) in ["road", "door", "open", "entrance"]:
			error = "%s: scene %s has a bad 'where'" % [DATA_PATH, id]


func make_assets(clutter: VegetationBuilder) -> void:
	var dir := str(clutter.data.out_dir)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1150
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ResourceSaver.save(mat, dir + "/story.tres", ResourceSaver.FLAG_CHANGE_PATH)
	for id: String in data.props:
		var p: Dictionary = data.props[id]
		var meshes: Array = []
		for i in int(p.get("variants", 3)):
			var m := StoryMesh.build(str(p.gen), rng, p)
			m.surface_set_material(0, mat)
			ResourceSaver.save(m, "%s/%s_%d.res" % [dir, id, i], ResourceSaver.FLAG_CHANGE_PATH)
			meshes.append(m)
		clutter.kinds[id] = {"meshes": meshes, "visible_m": float(p.visible_m), "shadows": float(p.visible_m) > 50.0,
			"collide_radius": 0.0, "collide_box": [], "collide": ""}


func place(bc: Node) -> int:
	var spots := _candidates(bc)
	var n := 0
	for key: Vector2i in bc._cells:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key) + 1150  # the same scenes every import
		var want := rng.randi_range(int(data.per_cell[0]), int(data.per_cell[1]))
		var tries := 0
		var done := 0
		while done < want and tries < want * 4:
			tries += 1
			var id := _weighted_scene(rng)
			var sc: Dictionary = data.scenes[id]
			var frame := _spot(bc, rng, key, str(sc.where), spots)
			if frame.is_empty():
				continue
			_build(bc, rng, sc, frame)
			counts[id] = int(counts.get(id, 0)) + 1
			done += 1
			n += 1
	return n


# Spot candidates by cell, once per batch: lane points on streets, house fronts, other buildings' fronts.
func _candidates(bc: Node) -> Dictionary:
	var out := {}
	var add := func(where: String, p: Vector2, f: Vector2) -> void:
		var key: Vector2i = bc._grid.cell_of(Vector3(p.x, 0, p.y))
		if bc._cells.has(key):
			var d: Dictionary = out.get_or_add(key, {})
			(d.get_or_add(where, []) as Array).append([p, f])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1151
	var lane := func(p: Vector2, dir: Vector2, _idx: int, w: Dictionary) -> void:
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		add.call("road", p + dir.orthogonal() * float(w.half) * 0.45 * side, dir * side)
	bc._along_ways(ROAD_KINDS, 40.0, rng, lane)
	for h: Array in bc._houses:
		var front: Array = bc._nearest_street(h[1], 40.0)
		if front.is_empty():
			continue
		var e: Vector2 = bc._house_edge(h[0], front[0])
		var f := ((front[0] as Vector2) - e).normalized()
		var cls := str(h[2])
		if cls in data.house_classes:
			add.call("door", e + f * 0.05, f)
		elif not cls in data.entrance_not_classes:
			add.call("entrance", e + f * 0.05, f)
	return out


# A frame [origin, right, forward] for a scene of kind `where` in cell `key`, or [] when there is no free spot.
func _spot(bc: Node, rng: RandomNumberGenerator, key: Vector2i, where: String, spots: Dictionary) -> Array:
	if where == "open":
		var size: float = bc._grid.cell_size
		var o: Vector2 = bc._grid.origin
		for i in 12:
			var p := o + Vector2((key.x + rng.randf()) * size, (key.y + rng.randf()) * size)
			var r := float(data.open_clear_m)
			if bc._on_map_clear(p, r) and bc._clear_of_roads(p, r) and not bc._water.is_water(p) and _free(bc, p):
				var f := Vector2.from_angle(rng.randf() * TAU)
				return [p, f.orthogonal(), f]
		return []
	var list: Array = spots.get(key, {}).get(where, [])
	for i in 6:
		if list.is_empty():
			return []
		var c: Array = list[rng.randi_range(0, list.size() - 1)]
		var p: Vector2 = c[0]
		if not _free(bc, p) or (where == "road" and not bc._on_map_clear(p, 1.5)):
			continue
		var f: Vector2 = c[1]
		return [p, f.orthogonal(), f]
	return []


func _free(bc: Node, p: Vector2) -> bool:
	for rect: Rect2 in bc._no_plant:
		if rect.grow(4.0).has_point(p):
			return false
	return bc._in_map(p)


func _build(bc: Node, rng: RandomNumberGenerator, sc: Dictionary, frame: Array) -> void:
	var base_yaw: float = bc._yaw_z(frame[2])
	for pc: Dictionary in sc.pieces:
		var at := _at(frame, pc.get("at", [0.0, 0.0]))
		var j := float(pc.get("jitter", 0.0))
		at += Vector2(rng.randf_range(-j, j), rng.randf_range(-j, j))
		var yaw := base_yaw + deg_to_rad(float(pc.get("yaw", 0.0))) + rng.randf_range(-0.15, 0.15)
		if pc.has("prop"):
			bc._plant(str(pc.prop), rng, at, yaw, true, 0.0)
		elif pc.has("car"):
			bc._car(rng, at, yaw, bc._car_kind(rng, str(pc.car)))
		elif pc.has("decal"):
			bc._decals._add(bc, rng, str(pc.decal), at, yaw)
		elif pc.has("trail"):
			var a := _at(frame, pc.from)
			var b := _at(frame, pc.to)
			var k := rng.randi_range(int(pc.n[0]), int(pc.n[1]))
			var d := (b - a).normalized()
			for i in k:
				var t := (i + rng.randf_range(0.0, 0.5)) / float(k)
				var q := a.lerp(b, t) + d.orthogonal() * rng.randf_range(-0.25, 0.25)
				bc._decals._add(bc, rng, str(pc.trail), q, bc._yaw_x(d) + rng.randf_range(-0.25, 0.25))
		elif pc.has("note"):
			_note(bc, rng, sc, at, base_yaw, float(pc.get("h", 1.4)))
	var loot: Dictionary = sc.get("loot", {})
	if not loot.is_empty() and rng.randf() < float(loot.chance):
		var sz: Array = loot.size
		bc._loot_spot(_at(frame, loot.at), base_yaw, str(loot.table), str(loot.label), Vector3(sz[0], sz[1], sz[2]))
		counts["loot"] = int(counts.get("loot", 0)) + 1


# A paper on the door at height h, and one line of the scene's notes written on it as a small Label3D.
func _note(bc: Node, rng: RandomNumberGenerator, sc: Dictionary, p: Vector2, yaw: float, h: float) -> void:
	if not bc._plant("story_note", rng, p, yaw, true, h):
		return
	var lines: Array = sc.get("notes", [])
	if lines.is_empty():
		return
	var cell: Dictionary = bc._cells[bc._grid.cell_of(Vector3(p.x, 0, p.y))]
	var lab := Label3D.new()
	lab.text = _wrap(str(lines[rng.randi_range(0, lines.size() - 1)]), 14)
	lab.font = SignMaker.font("marker")  # D-197 handwritten
	lab.font_size = 32
	lab.pixel_size = 0.0018
	lab.outline_size = 0
	lab.modulate = Color(0.12, 0.1, 0.1)
	lab.shaded = true
	lab.double_sided = false
	lab.autowrap_mode = TextServer.AUTOWRAP_OFF
	lab.visibility_range_end = float(data.note_visible_m)
	(cell.root as Node3D).add_child(lab)
	lab.transform = Transform3D(Basis(Vector3.UP, yaw), bc._on_ground(p, h) + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.007))
	lab.name = "StoryNote_%d" % int(counts.get("notes", 0))
	counts["notes"] = int(counts.get("notes", 0)) + 1


func _wrap(text: String, width: int) -> String:
	var out := ""
	var line := ""
	for word in text.split(" "):
		if line.length() + word.length() + 1 > width and line != "":
			out += line + "\n"
			line = word
		else:
			line = word if line == "" else line + " " + word
	return out + line


func _at(frame: Array, xz: Array) -> Vector2:
	return (frame[0] as Vector2) + (frame[1] as Vector2) * float(xz[0]) + (frame[2] as Vector2) * float(xz[1])


func _weighted_scene(rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k: String in data.scenes:
		total += float(data.scenes[k].get("weight", 1.0))
	var r := rng.randf() * total
	for k: String in data.scenes:
		r -= float(data.scenes[k].get("weight", 1.0))
		if r <= 0.0:
			return k
	return str(data.scenes.keys()[0])
