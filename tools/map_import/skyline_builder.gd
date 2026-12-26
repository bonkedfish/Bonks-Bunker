# SkylineBuilder (D-159) — landmark silhouettes on real OSM features, for the map import: church steeples, bell
# tower belfries, tall silos, water towers, lattice radio masts. Rules and sizes in data/art/skyline.json by string
# ID. Near detail is the cell's "Skyline" mesh (roof material, vertex colour) with its faces in the building
# collision; a cheap low-sided copy is the far cell's "SkylineFar" mesh, so it stands on the horizon from across
# town. One extra draw call in the few cells that have one (separate meshes so tests can show before / after).
# Landmark footprints (skip_ways, landmark exclusion circles) are left alone.
# Depends on: build_cells.gd (_cells, _grid, _proj, _field, _nearest_street, _excluded), FootprintShape,
# BuildingLooks.rand01, data/art/skyline.json.
class_name SkylineBuilder
extends RefCounted

const DATA_PATH := "res://data/art/skyline.json"

var data: Dictionary
var error := ""
var counts := {}
var examples := {}  # rule id -> [x, ground y, z]: the first piece of each rule, for tests/skyline_look
var _faces := PackedVector3Array()  # collision faces waiting to go into _faces_cell (see begin / flush)
var _faces_cell: Dictionary = {}


func _init() -> void:
	data = DataLoader.load_json(DATA_PATH)
	for key in ["rules", "kinds", "far_sides", "extra_sources"]:
		if not data.has(key):
			error = "%s: missing '%s'" % [DATA_PATH, key]
			return
	for r: Dictionary in data.rules:
		if not data.kinds.has(str(r.kind)):
			error = "%s: rule %s has unknown kind %s" % [DATA_PATH, r.id, r.kind]
			return


# Every OSM element (src + extra_sources) matching a rule whose spot is in a cell of this batch. Returns pieces made.
func place(bc: Node, src: Dictionary, skip_ways: Dictionary, exclusions: Array) -> int:
	var els: Array = src.get("elements", []).duplicate()
	for path: String in data.extra_sources:
		if FileAccess.file_exists(path):
			els.append_array(DataLoader.load_json(path).get("elements", []))
	var done := {}
	var n := 0
	for el: Dictionary in els:
		var tags: Dictionary = el.get("tags", {})
		var rule := _rule(tags)
		if rule.is_empty() or done.has(str(el.get("type", "")) + str(el.get("id", ""))):
			continue
		done[str(el.get("type", "")) + str(el.get("id", ""))] = true
		var poly := PackedVector2Array()
		for g: Dictionary in el.get("geometry", []):
			poly.append(bc._proj.to_local(float(g.lat), float(g.lon)))
		if poly.size() > 3 and poly[0].distance_to(poly[poly.size() - 1]) < 0.01:
			poly.remove_at(poly.size() - 1)
		var centre: Vector2
		if poly.size() >= 3:
			centre = bc._centre(poly)
			if FootprintShape.area(poly) < float(rule.get("min_area_m2", 0.0)):
				continue
		elif str(rule.kind) == "steeple":
			continue  # a church mapped as a point: no outline to stand the tower on
		elif el.has("lat"):
			centre = bc._proj.to_local(float(el.lat), float(el.lon))
		else:
			continue
		var key := Vector2i(bc._grid.cell_of(Vector3(centre.x, 0.0, centre.y)))
		if not bc._cells.has(key) or bc._cells[key].get("context", false):
			continue
		if skip_ways.has(int(el.get("id", -1))) or bc._excluded(centre, exclusions):
			counts["landmark_skipped"] = int(counts.get("landmark_skipped", 0)) + 1
			continue
		var cell: Dictionary = bc._cells[key]
		var k: Dictionary = data.kinds[str(rule.kind)]
		var h := float(k.get("height_m", 0.0))
		if tags.has("height") and str(tags.height).replace("m", "").strip_edges().is_valid_float():
			h = str(tags.height).replace("m", "").strip_edges().to_float()
		var ground := float(bc._field.sample(centre.x, centre.y))
		begin(cell)
		var near := [_st(cell, "skyline_st"), true]
		var far := [_st(cell, "skyline_far_st"), null]
		match str(rule.kind):
			"steeple":
				_steeple(bc, poly, centre, ground, float(bc._building_height(tags)), k, near, far)
			"bell_tower":
				_bell_tower(poly, centre, ground, h, k, near, far)
			"silo":
				_silo(poly, centre, ground, h, k, near, far)
			"water_tower":
				_water_tower(centre, ground, h, k, near, far)
			"radio_tower":
				_radio_tower(centre, ground, h, k, near, far)
		flush()
		counts[str(rule.id)] = int(counts.get(str(rule.id), 0)) + 1
		if not examples.has(str(rule.id)):
			examples[str(rule.id)] = [snappedf(centre.x, 0.01), snappedf(ground, 0.01), snappedf(centre.y, 0.01)]
		n += 1
	return n


# Collision faces made after begin(cell) go to that cell's building collision at flush() (assigned back, so they
# land whatever GDScript does with packed arrays held in containers). GroundNature uses these too.
func begin(cell: Dictionary) -> void:
	if not _faces_cell.is_empty() and not is_same(_faces_cell, cell):
		flush()
	_faces_cell = cell


func flush() -> void:
	if not _faces_cell.is_empty() and not _faces.is_empty():
		var f: PackedVector3Array = _faces_cell.b_faces
		f.append_array(_faces)
		_faces_cell.b_faces = f
	_faces.clear()


func _st(cell: Dictionary, key: String) -> SurfaceTool:
	if not cell.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		cell[key] = st
	return cell[key]


func _rule(tags: Dictionary) -> Dictionary:
	for r: Dictionary in data.rules:
		var ok := true
		for t: String in r.match:
			if not tags.has(t) or (str(r.match[t]) != "*" and str(tags[t]) != str(r.match[t])):
				ok = false
				break
		if ok:
			return r
	return {}


# Square tower at the street end of the church's long axis, a dark belfry band, a pyramid spire.
func _steeple(bc: Node, poly: PackedVector2Array, centre: Vector2, ground: float, roof: float, k: Dictionary, near: Array,
		far: Array) -> void:
	var rect := FootprintShape.oriented_rect(poly)
	var axis: Vector2 = rect.axis
	var w := _lerp(k.tower_w_m, centre, 1)
	var p: Vector2 = rect.centre + axis * (float(rect.length) * 0.5 - w * 0.5)
	var q: Vector2 = rect.centre - axis * (float(rect.length) * 0.5 - w * 0.5)
	var street: Array = bc._nearest_street(centre, 120.0)
	if not street.is_empty() and (street[0] as Vector2).distance_to(q) < (street[0] as Vector2).distance_to(p):
		p = q
	var rot := axis.angle() + PI * 0.25  # a 4-sided prism's corners sit on the diagonals: turned square to the church
	var r := w * 0.7071
	var top := ground + maxf(roof, float(k.roof_m)) + _lerp(k.above_roof_m, centre, 2)
	var bel := top - float(k.belfry_m)
	var spire := _lerp(k.spire_m, centre, 3)
	for t: Array in [near, far]:
		_prism(t, p, ground - 0.3, bel, r, r, 4, rot, _col(k.color))
		_prism(t, p, bel, top, r, r, 4, rot, _col(k.belfry_color))
		_prism(t, p, top, top + spire, r * 1.05, 0.0, 4, rot, _col(k.spire_color))


# The bell tower's own footprint carried up to its real height, a dark open belfry, a pyramid cap.
func _bell_tower(poly: PackedVector2Array, centre: Vector2, ground: float, h: float, k: Dictionary, near: Array, far: Array) -> void:
	var rot := PI * 0.25
	var r := float(k.w_m) * 0.7071
	if poly.size() >= 3:
		var rect := FootprintShape.oriented_rect(poly)
		rot = (rect.axis as Vector2).angle() + PI * 0.25
		r = sqrt(float(rect.length) * float(rect.width)) * 0.7071
		centre = rect.centre
	var bel := ground + h - float(k.belfry_m)
	for t: Array in [near, far]:
		_prism(t, centre, ground - 0.3, bel, r, r, 4, rot, _col(k.color))
		_prism(t, centre, bel, ground + h, r * 0.96, r * 0.96, 4, rot, _col(k.belfry_color))
		_prism(t, centre, ground + h, ground + h + float(k.cap_m), r * 1.08, 0.0, 4, rot, _col(k.spire_color))


# A round silo as wide as its footprint, rust in a band near the top, a shallow cone roof.
func _silo(poly: PackedVector2Array, centre: Vector2, ground: float, h: float, k: Dictionary, near: Array, far: Array) -> void:
	var r := 3.0
	if poly.size() >= 3:
		r = sqrt(FootprintShape.area(poly) / PI)
	for t: Array in [near, far]:
		var sides := int(k.sides) if t == near else int(data.far_sides) + 2
		_prism(t, centre, ground - 0.3, ground + h * 0.8, r, r, sides, 0.0, _col(k.color))
		_prism(t, centre, ground + h * 0.8, ground + h, r, r, sides, 0.0, _col(k.rust_color))
		_prism(t, centre, ground + h, ground + h + float(k.cap_m), r * 1.04, 0.3, sides, 0.0, _col(k.color))


# Legs splayed out from under the tank, a riser pipe up the middle, a round tank with a bowl under and a cone over.
func _water_tower(centre: Vector2, ground: float, h: float, k: Dictionary, near: Array, far: Array) -> void:
	var tank_r := float(k.tank_r_m)
	var th := float(k.tank_h_m)
	var y_tank := ground + h - th - float(k.tank_r_m) * 0.6
	var legs := int(k.legs)
	for t: Array in [near, far]:
		var far_pass := t == far
		var sides := int(k.sides) if not far_pass else int(data.far_sides) + 3
		for i in legs:
			var a := TAU * float(i) / float(legs)
			var dir := Vector2(cos(a), sin(a))
			_beam(t, centre + dir * tank_r * 1.15, ground - 0.3, centre + dir * tank_r * 0.85, y_tank + tank_r * 0.3,
				float(k.leg_w_m) * (2.0 if far_pass else 1.0), _col(k.leg_color))
		if not far_pass:
			_prism(t, centre, ground - 0.3, y_tank, float(k.riser_r_m), float(k.riser_r_m), 8, 0.0, _col(k.leg_color))
		_prism(t, centre, y_tank, y_tank + tank_r * 0.6, 0.0, tank_r, sides, 0.0, _col(k.rust_color))
		_prism(t, centre, y_tank + tank_r * 0.6, y_tank + tank_r * 0.6 + th, tank_r, tank_r, sides, 0.0, _col(k.color))
		_prism(t, centre, y_tank + tank_r * 0.6 + th, ground + h + 2.0, tank_r * 1.02, 0.2, sides, 0.0, _col(k.color))


# A three-legged lattice mast: corner legs, a rung triangle every section, bands of red and white.
func _radio_tower(centre: Vector2, ground: float, h: float, k: Dictionary, near: Array, far: Array) -> void:
	var b0 := float(k.base_w_m) * 0.577
	var b1 := float(k.top_w_m) * 0.577
	var sec := float(k.section_m)
	var count := maxi(1, int(h / sec))
	for i in count:  # near: legs and rungs section by section, bands alternating colour
		var y0 := ground - 0.3 + float(i) * sec
		var y1 := y0 + sec
		var r0 := lerpf(b0, b1, float(i) / count)
		var r1 := lerpf(b0, b1, float(i + 1) / count)
		var c := _col(k.color) if (i / 2) % 2 == 0 else _col(k.alt_color)
		for j in 3:
			var a := TAU * float(j) / 3.0
			var a2 := TAU * float(j + 1) / 3.0
			var d := Vector2(cos(a), sin(a))
			var d2 := Vector2(cos(a2), sin(a2))
			_beam(near, centre + d * r0, y0, centre + d * r1, y1, float(k.leg_w_m), c)
			_beam(near, centre + d * r1, y1, centre + d2 * r1, y1, float(k.leg_w_m) * 0.6, c)
			_beam(near, centre + d * r0, y0, centre + d2 * r1, y1, float(k.leg_w_m) * 0.5, c)
	# far: one slim tapered prism, red
	_prism(far, centre, ground - 0.3, ground + h, b0, b1 * 0.5, 3, 0.0, _col(k.color))


func _lerp(range_v: Array, centre: Vector2, salt: int) -> float:
	return lerpf(float(range_v[0]), float(range_v[1]), BuildingLooks.rand01(centre, 300 + salt))


func _col(c: Array) -> Color:
	return Color(float(c[0]), float(c[1]), float(c[2]))


# A prism (or frustum / cone when r1 = 0) of `sides` around c from y0 to y1; flat-shaded sides and caps.
# target = [SurfaceTool, true = also collision (into the begin() cell) or null].
func _prism(target: Array, c: Vector2, y0: float, y1: float, r0: float, r1: float, sides: int, rot: float, col: Color) -> void:
	for i in sides:
		var a0 := rot + TAU * float(i) / sides
		var a1 := rot + TAU * float(i + 1) / sides
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		var p00 := Vector3(c.x + d0.x * r0, y0, c.y + d0.y * r0)
		var p10 := Vector3(c.x + d1.x * r0, y0, c.y + d1.y * r0)
		var p01 := Vector3(c.x + d0.x * r1, y1, c.y + d0.y * r1)
		var p11 := Vector3(c.x + d1.x * r1, y1, c.y + d1.y * r1)
		var mid := (d0 + d1).normalized()
		var n := Vector3(mid.x, (r0 - r1) / maxf(y1 - y0, 0.01), mid.y).normalized()
		_tri(target, [p00, p10, p11], n, col)
		if r1 > 0.0:
			_tri(target, [p00, p11, p01], n, col)
		if r0 <= 0.0:
			continue
		_tri(target, [Vector3(c.x, y0, c.y), p10, p00], Vector3.DOWN, col)
	if r1 > 0.0:
		for i in sides:
			var a0 := rot + TAU * float(i) / sides
			var a1 := rot + TAU * float(i + 1) / sides
			_tri(target, [Vector3(c.x, y1, c.y), Vector3(c.x + cos(a0) * r1, y1, c.y + sin(a0) * r1),
				Vector3(c.x + cos(a1) * r1, y1, c.y + sin(a1) * r1)], Vector3.UP, col)


# A square beam of width w from (a, ya) to (b, yb).
func _beam(target: Array, a: Vector2, ya: float, b: Vector2, yb: float, w: float, col: Color) -> void:
	var pa := Vector3(a.x, ya, a.y)
	var pb := Vector3(b.x, yb, b.y)
	var along := (pb - pa).normalized()
	var side := along.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized() * (w * 0.5)
	var up := side.cross(along).normalized() * (w * 0.5)
	var corners := [side + up, -side + up, -side - up, side - up]
	for i in 4:
		var c0: Vector3 = corners[i]
		var c1: Vector3 = corners[(i + 1) % 4]
		var n := (c0 + c1).normalized()
		_tri(target, [pa + c0, pa + c1, pb + c1], n, col)
		_tri(target, [pa + c0, pb + c1, pb + c0], n, col)


func _tri(target: Array, pts: Array, n: Vector3, col: Color) -> void:
	var st: SurfaceTool = target[0]
	for p: Vector3 in pts:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(p)
		if target[1] != null:
			_faces.append(p)
