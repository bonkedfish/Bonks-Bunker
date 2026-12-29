# HouseMaker - D-224: one call per footprint: decides (house, garage or shed), plans and draws it into a map cell, and notes what the
# cell needs to know about it (open house for the inside, ground its porch takes, effect spots). Used by build_cells.gd for every generated
# building that is not a shop or a big one, and by tests/houses_look.tscn. Offline only.
# Depends on: house_plan.gd, house_build.gd, house_shed.gd, house_pen.gd, BuildingLooks, StreetLooks (roof material).
extends RefCounted

const Plan := preload("res://tools/map_import/houses/house_plan.gd")
const Build := preload("res://tools/map_import/houses/house_build.gd")
const Shed := preload("res://tools/map_import/houses/house_shed.gd")
const Pen := preload("res://tools/map_import/houses/house_pen.gd")
const Rooms := preload("res://tools/map_import/houses/house_rooms.gd")
const ROOMS_DIR := "res://world/generated/house_rooms"

static var rooms_dir := ROOMS_DIR   # tests write somewhere else

var looks: BuildingLooks
var details: HouseDetails   # D-148 house numbers, D-154 effect spots, D-158 walls for graffiti; null = without (tests)
var last := {}
var _mats := {}


func _init(l: BuildingLooks) -> void:
	looks = l
	Plan.load_data()


# The mesh tools of a cell, for users without build_cells.gd.
static func new_cell() -> Dictionary:
	var c := {"walls": {}, "pitched_used": false, "fine_st": [], "b_faces": PackedVector3Array()}
	for k: String in ["trim_st", "boards_st", "pitched_st"]:
		c[k] = SurfaceTool.new()
		c[k].begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		c.fine_st.append(SurfaceTool.new())
		c.fine_st[i].begin(Mesh.PRIMITIVE_TRIANGLES)
		c.fine_st[i].set_uv(Vector2.ZERO)
	c.trim_st.set_uv(Vector2.ZERO)
	return c


# [name, mesh] of everything in a new_cell().
static func meshes(c: Dictionary) -> Array:
	var out: Array = []
	for look: String in c.walls:
		c.walls[look].generate_tangents()
		out.append(["wall_" + look, c.walls[look].commit()])
	c.pitched_st.generate_tangents()
	out.append(["pitched_roof", c.pitched_st.commit()])
	out.append(["trim", c.trim_st.commit()])
	out.append(["boards", c.boards_st.commit()])
	for st: SurfaceTool in c.fine_st:
		out.append(["fine", st.commit()])
	return out.filter(func(p: Array) -> bool: return p[1].get_surface_count() > 0)


func material(id: String) -> Material:
	if not _mats.has(id):
		if id.begins_with("wall_"):
			_mats[id] = looks.make_wall_material(id.trim_prefix("wall_"))
		elif id == "pitched_roof":
			_mats[id] = StreetLooks.new().make_pitched_roof_material()
		elif id == "boards":
			var m := StandardMaterial3D.new()
			var tex := "%s/planks_weathered" % looks.data.textures_dir
			m.albedo_texture = load(tex + "/albedo.jpg")
			m.normal_enabled = true
			m.normal_texture = load(tex + "/normal.jpg")
			m.albedo_color = Color(0.8, 0.75, 0.7)
			m.roughness = 0.95
			m.uv1_scale = Vector3(1.0 / 1.8, 1.0 / 1.8, 1.0)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			_mats[id] = m
		else:
			_mats[id] = looks.make_trim_material()
	return _mats[id]


# base, top = lowest and highest ground under the footprint; cond = HouseDetails.condition(); quarter = which of the cell's fine meshes.
# ground: height of the ground at a map point (none = flat); may_open = it may become a house you can walk into.
# Returns the kind of house built ("" = nothing). The plan of the last one is in last.
func place(cell: Dictionary, poly: PackedVector2Array, centre: Vector2, height: float, tag: String, storeys: int, street: Variant,
		base: float, top: float, cond: Dictionary, quarter: int, ground := Callable(), may_open := true) -> String:
	last = {}
	var c := {"boarded": false, "burned": false, "caved": false, "holed": false, "porch_caved": false}
	c.merge(cond, true)
	var area := FootprintShape.area(poly)
	if area < 46.0 or tag in ["garage", "garages", "shed", "carport", "hut", "roof"]:
		last = Shed.add(cell, poly, centre, height, street, base, top, c, quarter)
		return "" if last.is_empty() else "shed"
	var plan := Plan.make(poly, centre, height, tag, street, storeys)
	if plan.is_empty():
		return ""
	last = plan
	plan.sink = top - base + 0.6   # how deep walls and decks reach below the highest ground
	plan.burned = c.burned
	if ground.is_valid():
		plan.ground_at = func(p: Vector2) -> float: return float(ground.call(plan.origin + plan.right * p.x + plan.out * p.y)) - top
	plan.top = top
	var inside: Rooms = _open(plan, c) if may_open and cell.has("open_houses") else null
	var pen := Pen.new(cell, plan, top, quarter)
	var b := Build.new(pen, plan, c, Plan.data)
	b.build()
	(cell.b_faces as PackedVector3Array).append_array(pen.faces)
	if inside:
		var id := "%d_%d" % [roundi(centre.x), roundi(centre.y)]
		var to := Transform3D(Basis(-pen.r, Vector3.UP, pen.o), pen.origin)
		for v in inside.faces:
			(cell.b_faces as PackedVector3Array).append(to * v)
		plan.ways = b.ways
		(cell.open_houses as Array).append({"id": id, "plan": plan, "rooms": inside, "file": "%s/h_%s.scn" % [rooms_dir, id], "cover": pen.cover.commit()})
	if details:
		_street_life(cell, plan, pen, c, centre)
	plan.solids = b.solids
	if cell.has("solids"):
		(cell.solids as Array).append(plan)
	return plan.type


# What build_cells' own detail tools add to a house: its number over the door, a doormat, smoke or a dripping gutter, blank walls for wall_art.gd.
func _street_life(cell: Dictionary, plan: Dictionary, pen: Pen, cond: Dictionary, centre: Vector2) -> void:
	var sl: Dictionary = details.d.street_life
	for i in plan.walls.size():
		var w: Dictionary = plan.walls[i]
		var a := pen.at2(w.a, 0.0)
		var right := pen.dir(w.right)
		var out := pen.dir(w.out)
		if w.low and float(w.len) > 2.4 and (w.holes as Array).is_empty() and not w.has("blocked"):
			var b := a + right * float(w.len)
			(cell.get_or_add("wall_edges", []) as Array).append([Vector2(a.x, a.z), Vector2(b.x, b.z), pen.origin.y, pen.origin.y + float(w.y1), w.side == "f", "house", cond.burned, centre, false])
		if i != int(plan.door.wall):
			continue
		if cond.burned and BuildingLooks.rand01(centre, 61) < float(sl.fx_burn_chance):
			details._fx(cell, "burn", pen.at(0.0, 0.3, 0.0))
		elif BuildingLooks.rand01(centre, 62) < float(sl.fx_drip_chance):
			details._fx(cell, "drip", a + right * 0.25 + out * float(plan.eave_out) + Vector3.UP * (float(w.y1) - 0.2))
		var door := a + right * float(plan.door.t) + Vector3.UP * float(plan.floor)
		if not cond.burned and BuildingLooks.rand01(centre, 41) < float(sl.number_chance):
			var num := str(100 + int(BuildingLooks.rand01(centre, 42) * 28.0) * 100 + int(BuildingLooks.rand01(centre, 43) * 49.0))
			var h := float(sl.digit_h_m)
			var p := door + Vector3.UP * 2.31 + out * 0.03
			Pen.T.box(pen.fine, p, right, out, Vector3(h * 0.4 * num.length() + 0.05, h * 0.5 + 0.03, 0.012), Pen.T.paint(details._c(sl.plate_color), Pen.T.PRINT))
			details._digits(pen.fine, p + out * 0.014, right, out, num, h, details._c(sl.digit_color))
			details.counts.numbers += 1
		if BuildingLooks.rand01(centre, 44) < float(sl.doormat_chance):
			Pen.T.box(pen.fine, door + out * 0.42 + Vector3.UP * -0.008, right, out, Vector3(0.42, 0.012, 0.26), details._pick(sl.doormat_colors, centre, 45))


# Decides whether this one can be entered, and lays out its rooms (which may take a window out of its walls). null = it stays shut.
func _open(plan: Dictionary, cond: Dictionary) -> Rooms:
	var d: Dictionary = Plan.data
	if not plan.has_street or cond.burned or cond.caved or plan.type in ["split", "flats", "duplex"] or float(plan.area) < float(d.open_min_area_m2) \
			or BuildingLooks.rand01(plan.centre, 640) >= float(d.open_share):
		return null
	var fp := Rooms.FloorPlan.new(plan)
	if not fp.ok:
		return null
	plan.open = true
	cond.boarded = false
	cond.porch_caved = false
	if int(plan.back.wall) >= 0 and BuildingLooks.rand01(plan.centre, 641) < float(Rooms.load_data().back_way_share):
		for g: Dictionary in fp.gaps:   # the front is nailed shut, the back door stands open
			if g.kind == "door":
				g.shut = true
				g.hole.shut = true
	var rooms := Rooms.new(plan, fp)
	if not rooms.left_out.is_empty():   # a room nobody could walk to: rather a closed house
		plan.erase("open")
		for w: Dictionary in plan.walls:
			for h: Dictionary in w.holes:
				h.erase("shut")
		return null
	return rooms


# The last building as a few plain blocks for the cell's far shell: walls and roof of every wing in the colours of the near one.
func far(st: SurfaceTool) -> void:
	var col := Color(0.02, 0.018, 0.016)
	var kinds := {"siding": 1, "brick": 2, "concrete": 3}
	var shade: Dictionary = HouseStyle.data.far_shade
	var roof := col
	if not last.burned:
		col = HouseStyle.far_wall(kinds[last.walls_look], int(last.wall_number)) if kinds.has(last.walls_look) else Color(0.09, 0.075, 0.06)
		roof = (last.roof as Color).srgb_to_linear() * float(shade.metal_roof if int(last.roof_kind) == 3 else shade.roof)
	col.a = 0.0
	roof.a = 0.0
	var origin := Vector3(last.origin.x, last.top, last.origin.y)
	var r := Vector3(last.right.x, 0.0, last.right.y)
	var o := Vector3(last.out.x, 0.0, last.out.y)
	for w: Dictionary in last.wings:
		var q: Rect2 = w.rect
		if w.role == "porch" or q.get_area() < 7.0:
			continue
		var c := origin + r * q.get_center().x + o * q.get_center().y
		var x := r * q.size.x * 0.5
		var z := o * q.size.y * 0.5
		var lo := Vector3.UP * -0.4
		var hi := Vector3.UP * float(w.eave)
		var up := hi + Vector3.UP * float(w.rise)
		for s: float in [-1.0, 1.0]:
			Pen.T.quad(st, c - x + z * s + lo, c + x + z * s + lo, c + x + z * s + hi, c - x + z * s + hi, o * s, col)
			Pen.T.quad(st, c - z + x * s + lo, c + z + x * s + lo, c + z + x * s + hi, c - z + x * s + hi, r * s, col)
		var along_x: bool = w.ridge == "x" if w.roof != "hip" else q.size.x >= q.size.y
		var a := x if along_x else z
		var b := z if along_x else x
		var ra := a if w.roof != "hip" else a * maxf(1.0 - b.length() / maxf(a.length(), 0.1), 0.0)
		if w.roof == "lean":
			Pen.T.quad(st, c - x - z + hi, c + x - z + hi, c + x + z + hi, c - x + z + hi, Vector3.UP, roof)
			continue
		for s: float in [-1.0, 1.0]:
			Pen.T.quad(st, c - a + b * s + hi, c + a + b * s + hi, c + ra + up, c - ra + up, (b * s * float(w.rise) / maxf(b.length_squared(), 0.01) + Vector3.UP).normalized(), roof)
			Pen.T.tri(st, c + a * s - b + hi, c + a * s + b + hi, c + ra * s + up, (a * s).normalized() if w.roof != "hip" else (a.normalized() * s + Vector3.UP * 1.5).normalized(), col if w.roof != "hip" else roof)
