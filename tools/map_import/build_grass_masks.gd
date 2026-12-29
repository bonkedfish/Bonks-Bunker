# BuildGrassMasks — map import pipeline step, run after build_cells (run this scene directly; no internet) (D-115).
# For every cell in the index, loads the baked cell and paints a density mask for the 3D grass (GrassField):
# one byte per mask_m square, 255 = open ground; Street_<surface> strips, sidewalks, building roofs, water, and
# the golf course paint layers are rasterized on top with the values in data/tuning/grass.json "mask_values"
# (the lowest value wins), paving and roofs grow by paving_buffer_m (session 12-11), then the road pixels that touch
# open ground become "road_edge" (overgrown edges; 0 since D-134).
# Paving that a cell's meshes spill past its own square is painted into the neighbour's mask too (first pass; session
# 12-12 - sidewalks along a cell edge grew grass in the neighbour cell).
# Saves world/generated/grass/cell_<x>_<z>.res (a compressed Image). Re-running regenerates them all.
# D-197: landmarks.json entries with "grass_clear" (circles [x, z, r] in metres from the landmark, map axes) keep their
# paved plazas bare (Gottschalk Tower plaza, Cope Amphitheater plaza / seat walls / loop path).
# D-219: "grass_clear_file" = {"tris": [[x, z, ...] ...]} triangles in map metres (paths and beds of the Yanney gardens and park).
# Optional user arg "--only=<x>_<z>" builds one cell (for testing).
# Log: tests/_look/grass_masks.txt. Depends on: DataLoader, CellGrid, MapProjection, data/map/landmarks.json, data/map/streaming.json, the cell index.
extends Node

const TUNING := "res://data/tuning/grass.json"
const STREAMING := "res://data/map/streaming.json"

var _v: Dictionary
var _t: Dictionary
var _n := 256
var _m := 1.0
var _log := PackedStringArray()
var _spill := {}  # cell key -> Array of [PackedVector2Array world x/z triangle points, value]
var _clear_tris: Array = []  # D-219: [Rect2, PackedVector2Array map points]
var _clear: Array = []  # D-197: [Vector2 map centre, radius] circles with no grass


func _ready() -> void:
	var t := DataLoader.load_json(TUNING)
	_t = t
	_v = t.mask_values
	_m = float(t.mask_m)
	var idx := DataLoader.load_json(str(DataLoader.load_json(STREAMING).index_path))
	var org: Array = idx.origin
	var grid := CellGrid.new(float(idx.cell_size), int(idx.cells_x), int(idx.cells_z), Vector2(org[0], org[1]))
	_n = int(round(grid.cell_size / _m))
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var lms := DataLoader.load_json("res://data/map/landmarks.json")
	for id: String in lms:
		var lm = lms[id]
		if lm is Dictionary and lm.has("grass_clear"):
			var o := proj.to_local(float(lm.lat), float(lm.lon))
			for c: Array in lm.grass_clear:
				_clear.append([o + Vector2(c[0], c[1]), float(c[2])])
		if lm is Dictionary and lm.has("grass_clear_file"):  # D-219 Y
			for q: Array in DataLoader.load_json(str(lm.grass_clear_file)).get("tris", []):
				var pts := PackedVector2Array()
				var box := Rect2(q[0], q[1], 0, 0)
				for i in range(0, q.size(), 2):
					pts.append(Vector2(q[i], q[i + 1]))
					box = box.expand(pts[-1])
				_clear_tris.append([box.grow(1.0), pts])
	var out_dir := str(t.mask_dir)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	var t0 := Time.get_ticks_msec()
	var done := 0
	var keys: Array = idx.cells.keys()
	keys.sort()
	for key: String in keys:  # pass 1: paving that spills into a neighbour cell
		var p1 := key.split("_")
		var c1 := Vector2i(int(p1[0]), int(p1[1]))
		if only != "" and absi(c1.x - int(only.split("_")[0])) > 1:
			continue
		var sc1 := load(str(idx.cells[key].near)) as PackedScene
		if sc1 == null:
			continue
		var r1 := sc1.instantiate() as Node3D
		_collect_spill(r1, c1, grid)
		r1.free()
	print("GRASS: spill pass %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	for key: String in keys:
		if only != "" and key != only:
			continue
		var parts := key.split("_")
		var c := Vector2i(int(parts[0]), int(parts[1]))
		var scene := load(str(idx.cells[key].near)) as PackedScene
		if scene == null:
			_log.append("%s: cannot load" % key)
			continue
		var root := scene.instantiate() as Node3D
		var img := Image.create_from_data(_n, _n, false, Image.FORMAT_L8, _mask(root, grid.rect_of(c)))
		ResourceSaver.save(img, "%s/cell_%s.res" % [out_dir, key], ResourceSaver.FLAG_COMPRESS)
		root.free()
		done += 1
		if done % 50 == 0:
			print("GRASS: %d cells, %.0f s" % [done, (Time.get_ticks_msec() - t0) / 1000.0])
	_log.append("%d masks in %.0f s -> %s" % [done, (Time.get_ticks_msec() - t0) / 1000.0, out_dir])
	print("GRASS: " + _log[-1])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/grass_masks.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


func _mask(root: Node3D, rect: Rect2) -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(_n * _n)
	data.fill(int(_v.open))
	var road := int(_v.road)
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var value := _value_for(str(mi.name))
		if value < 0 or mi.mesh == null:
			continue
		var xf := _xform(mi, root)
		for s in mi.mesh.get_surface_count():
			_raster(data, mi.mesh.surface_get_arrays(s), xf, rect, value)
			if str(mi.name).ends_with("line_mown"):  # D-227 thinner than a pixel: every pixel it runs through
				_trace(data, mi.mesh.surface_get_arrays(s), xf, rect, value)
	for sp: Array in _spill.get(_key_of(rect), []):
		var pts: PackedVector2Array = sp[0]
		var p := PackedVector2Array()
		p.resize(pts.size())
		for i in pts.size():
			p[i] = (pts[i] - rect.position) / _m
		_raster_pts(data, p, PackedInt32Array(), pts.size(), int(sp[1]))
	for q: Array in _clear_tris:  # D-219 Y
		if (q[0] as Rect2).intersects(rect):
			var src_pts: PackedVector2Array = q[1]
			var p := PackedVector2Array()
			for v in src_pts:
				p.append((v - rect.position) / _m)
			_raster_pts(data, p, PackedInt32Array(), p.size(), int(_v.none))
	for c: Array in _clear:  # D-197 bare plazas
		var cc: Vector2 = c[0]
		var r: float = c[1]
		if not rect.grow(r).has_point(cc):
			continue
		for y in _n:
			for x in _n:
				if (rect.position + Vector2(x + 0.5, y + 0.5) * _m).distance_to(cc) <= r:
					data[y * _n + x] = int(_v.none)
	# Session 12-11: paving and roofs grow out by paving_buffer_m (whole pixels, at least one) - a pixel only counted
	# as paving when its centre was inside, so up to half a pixel of every sidewalk edge used to stay open ground and
	# grew grass (tests/sidewalk_grass).
	var grow := maxi(1, ceili(float(_t.get("paving_buffer_m", 0.3)) / _m))
	var src := data.duplicate()
	var none := int(_v.none)
	for y in _n:
		for x in _n:
			if src[y * _n + x] != none and src[y * _n + x] != road and src[y * _n + x] != int(_v.sidewalk):
				continue
			var val := src[y * _n + x]
			for dy in range(-grow, grow + 1):
				var yy := y + dy
				if yy < 0 or yy >= _n:
					continue
				for dx in range(-grow, grow + 1):
					var xx := x + dx
					if xx >= 0 and xx < _n and dx * dx + dy * dy <= (grow + 0.5) * (grow + 0.5) and data[yy * _n + xx] > val:
						data[yy * _n + xx] = val
	# road pixels touching open ground: overgrown edges
	var open := int(_v.open)
	var edge := int(_v.road_edge)
	var edges := PackedInt32Array()
	for y in range(1, _n - 1):
		for x in range(1, _n - 1):
			var i := y * _n + x
			if data[i] == road and (data[i - 1] == open or data[i + 1] == open or data[i - _n] == open or data[i + _n] == open):
				edges.append(i)
	for i in edges:
		data[i] = edge
	return data


# Every paving triangle of cell c whose x/z box reaches past the cell's square goes on each neighbour's spill list.
func _collect_spill(root: Node3D, c: Vector2i, grid: CellGrid) -> void:
	var rect := grid.rect_of(c)
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var value := _value_for(str(mi.name))
		if value < 0 or mi.mesh == null:
			continue
		var xf := _xform(mi, root)
		var box := xf * mi.mesh.get_aabb()
		if rect.encloses(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)):
			continue
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var index: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var count := index.size() if not index.is_empty() else v.size()
			for t in range(0, count - 2, 3):
				var tri := PackedVector2Array()
				for j in 3:
					var w := xf * v[index[t + j] if not index.is_empty() else t + j]
					tri.append(Vector2(w.x, w.z))
				var tb := Rect2(tri[0], Vector2.ZERO).expand(tri[1]).expand(tri[2]).grow(float(_t.get("paving_buffer_m", 0.3)))
				if rect.encloses(tb):
					continue
				for dz in range(-1, 2):
					for dx in range(-1, 2):
						if dx == 0 and dz == 0:
							continue
						var nr := grid.rect_of(c + Vector2i(dx, dz))
						if nr.intersects(tb):
							var k := _key_of(nr)
							if not _spill.has(k):
								_spill[k] = []
							(_spill[k] as Array).append([tri, value])


func _key_of(rect: Rect2) -> String:
	return "%d_%d" % [roundi(rect.position.x), roundi(rect.position.y)]


func _value_for(node_name: String) -> int:
	if node_name == "Street_sidewalk":
		return int(_v.sidewalk)
	if node_name.begins_with("Street_"):
		return int(_v.road)
	if node_name.begins_with("Bridge_"):  # D-227 bare earth under a bridge
		return int(_v.none)
	if node_name == "RailBed" or node_name == "Roofs" or node_name == "PitchedRoofs" or node_name == "FlatRoofs" or node_name == "Water":
		return int(_v.none)
	if node_name.begins_with("Paint_"):
		for k: String in _v:  # D-227 "Paint_..._pitch_mown": its own value (GrassField grows short grass there)
			if k.ends_with("_mown") and node_name.ends_with(k):
				return int(_v[k])
		return int(_v.fairway) if node_name.ends_with("fairway") else int(_v.none)
	return -1


# Every pixel the triangles' edges run through gets min(current, value).
func _trace(data: PackedByteArray, arrays: Array, xf: Transform3D, rect: Rect2, value: int) -> void:
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	for t in range(0, index.size() - 2, 3):
		for k in 3:
			var a := xf * v[index[t + k]]
			var b := xf * v[index[t + (k + 1) % 3]]
			var n := maxi(1, ceili(a.distance_to(b) / (_m * 0.5)))
			for i in n + 1:
				var p := a.lerp(b, float(i) / n)
				var x := int((p.x - rect.position.x) / _m)
				var y := int((p.z - rect.position.y) / _m)
				if x >= 0 and y >= 0 and x < _n and y < _n and data[y * _n + x] > value:
					data[y * _n + x] = value


# Every triangle's pixels (centre inside the triangle, x/z) get min(current, value).
func _raster(data: PackedByteArray, arrays: Array, xf: Transform3D, rect: Rect2, value: int) -> void:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var count := index.size() if not index.is_empty() else verts.size()
	var p := PackedVector2Array()
	p.resize(verts.size())
	for i in verts.size():
		var w := xf * verts[i]
		p[i] = Vector2((w.x - rect.position.x) / _m, (w.z - rect.position.y) / _m)
	_raster_pts(data, p, index, count, value)


func _raster_pts(data: PackedByteArray, p: PackedVector2Array, index: PackedInt32Array, count: int, value: int) -> void:
	for t in range(0, count - 2, 3):
		var a := p[index[t] if not index.is_empty() else t]
		var b := p[index[t + 1] if not index.is_empty() else t + 1]
		var c := p[index[t + 2] if not index.is_empty() else t + 2]
		var x0 := maxi(floori(minf(a.x, minf(b.x, c.x))), 0)
		var x1 := mini(ceili(maxf(a.x, maxf(b.x, c.x))), _n - 1)
		var y0 := maxi(floori(minf(a.y, minf(b.y, c.y))), 0)
		var y1 := mini(ceili(maxf(a.y, maxf(b.y, c.y))), _n - 1)
		if x0 > x1 or y0 > y1:
			continue
		var area := (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
		if absf(area) < 0.000001:
			continue
		for y in range(y0, y1 + 1):
			var py := y + 0.5
			for x in range(x0, x1 + 1):
				var px := x + 0.5
				var w0 := (b.x - a.x) * (py - a.y) - (b.y - a.y) * (px - a.x)
				var w1 := (c.x - b.x) * (py - b.y) - (c.y - b.y) * (px - b.x)
				var w2 := (a.x - c.x) * (py - c.y) - (a.y - c.y) * (px - c.x)
				if (w0 >= 0.0 and w1 >= 0.0 and w2 >= 0.0) or (w0 <= 0.0 and w1 <= 0.0 and w2 <= 0.0):
					var i := y * _n + x
					if data[i] > value:
						data[i] = value


func _xform(n: Node, root: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	while n != root and n is Node3D:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return root.transform * xf
