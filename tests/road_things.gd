# RoadThings - D-224: what still stands on a carriageway? Goes through every saved cell and counts the instances (trees, bushes, stumps, rocks, fences, props)
# and the solid shapes whose middle lies on a road, by name. Flat things (litter, decals, cracks, weeds) are listed apart. Args: --margin=<m> (0 = the kerb line, minus = further in).
# Writes tests/_look/road_things.txt. Works with --headless (reads the buffers). Depends on: the map cells, RoadLines.
extends Node

const RoadLines := preload("res://tools/map_import/road_lines.gd")

var _roads: RoadLines
var _count := {}     # name -> [on road, examples]
var _margin := -0.3


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--margin="):
			_margin = float(a.trim_prefix("--margin="))
	ResourceLoader.set_abort_on_missing_resources(false)
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	_roads = RoadLines.new()
	var dir := str(cfg.cells_dir)
	var n := 0
	for f: String in DirAccess.get_files_at(dir):
		if not f.ends_with(".scn"):
			continue
		var ps := ResourceLoader.load(dir + "/" + f, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		if ps == null:
			continue
		var root := ps.instantiate()
		_cell(root)
		root.free()
		n += 1
		if n % 40 == 0:
			_write("working: %d cells" % n)
			await get_tree().process_frame
	_write("DONE: %d cells, margin %.1f m" % [n, _margin])
	get_tree().quit()


func _cell(root: Node) -> void:
	for g in root.get_children():
		if g.name in ["Terrain", "Water", "WaterBed", "Navigation", "Bridges", "Paving"]:
			continue
		for n: Node in [g] + g.find_children("*", "", true, false):
			if n is MultiMeshInstance3D and n.multimesh and not str(n.name).contains("_far") and not str(n.name).contains("_mid"):
				var buf: PackedFloat32Array = n.multimesh.buffer
				var size: int = buf.size() / maxi(n.multimesh.instance_count, 1)
				var xf := _to(n, root)
				for i: int in (n.multimesh.instance_count if size >= 12 else 0):
					var k: int = i * size
					if absf(buf[k]) + absf(buf[k + 1]) + absf(buf[k + 2]) < 0.05:
						continue
					_note(str(g.name) + " / " + _stem(str(n.name)), xf * Vector3(buf[k + 3], buf[k + 7], buf[k + 11]))
			elif n is CollisionShape3D and not n.disabled and not n.shape is ConcavePolygonShape3D:
				_note(str(g.name) + " / SOLID " + _stem(str(n.name)), _to(n, root).origin)


func _to(n: Node, root: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != root:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _stem(s: String) -> String:
	return s.rstrip("0123456789-_@")


func _note(what: String, at: Vector3) -> void:
	var r := _roads.at(Vector2(at.x, at.z), _margin)
	if r.is_empty():
		return
	var c: Array = _count.get_or_add(what, [0, 0, []])
	c[0] += 1
	c[1] += int(r.kind == "service")
	if c[2].size() < 5:
		c[2].append("(%.0f %.0f %s %s)" % [at.x, at.z, r.kind, r.name])


func _write(last: String) -> void:
	var rows := _count.keys()
	rows.sort_custom(func(a: String, b: String) -> bool: return _count[a][0] > _count[b][0])
	var out := PackedStringArray()
	for k: String in rows:
		out.append("%6d (%d on service lanes)  %-40s %s" % [_count[k][0], _count[k][1], k, " ".join(PackedStringArray(_count[k][2]))])
	out.append(last)
	var f := FileAccess.open("res://tests/_look/road_things.txt", FileAccess.WRITE)
	f.store_string("\n".join(out) + "\n")
	f.close()
