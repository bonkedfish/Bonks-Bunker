# HouseDetails — real 3D detail on generated buildings (D-118), for build_cells: window frames + sills set around
# the shader's windows (same layout maths as shaders/building_wall.gdshader, so they line up), boards nailed over
# some windows, a front door on the wall facing the nearest street (a double glass door on big buildings), steps,
# porches with posts and a roof, garage doors, fascia + gutters along gable eaves, chimneys, parapets on flat roofs.
# Abandonment per building (deterministic from its footprint): boarded-up houses, burned houses (COLOR.b = 1 on
# their walls for the shader's soot, black roofs) and caved-in roofs (decided here, built by build_cells' gable roof).
# Writes into three SurfaceTools per cell: trim (vertex-coloured paint/wood/metal), boards (plank texture, UV in
# metres) and the brick wall look (chimneys, using the wall shader's UV contract). Step / deck / porch tops go into
# the building collision faces so they can be walked on.
# D-148 street life (details.street_life): house numbers beside the front door (7-segment digits in the trim mesh),
# doormats, window AC units, satellite dishes high on the front wall, and over big buildings' doors a storefront sign
# board with a Label3D name missing some letters (added under the cell root, drawn to sign_visible_m).
# D-151 wind: some house doors left ajar (a door_ajar clutter panel on the hinge, the doorway dark behind it) and a
# blade sign (hanging_sign clutter) beside storefront signs - both moved by shaders/wind_motion.gdshader.
# D-154 FxSpots (burn inside some burned houses, drips under eaves / off big buildings' pipes) for FxDirector;
# D-155 "door" spots on intact house front doors for HordeMotion (a horde slams them open).
# D-158: records every wall edge (cell "wall_edges") and AC unit (cell "rust_spots") for WallArtBuilder.
# D-157 damage states (details.damage): wall holes (_wall_holes), burned shells (no roof: build_cells skips the
# slopes, rafters(shell) + debris()), caved porches (_fallen_porch_roof); condition().state names each building's.
# Numbers: data/art/building_looks.json "details". Depends on: BuildingLooks (rand01, data).
# D-218 (one realistic, weathered world): looks per building come from HouseStyle; windows from house_windows.gd, eaves, gables,
# dormers and corners from house_facade.gd, porches from house_porch.gd, shops from shop_fronts.gd; all in the trim mesh, whose
# vertices carry a material kind (trim_mesh.gd, shaders/house_trim.gdshader). Places, doors, damage, steps are as before.
class_name HouseDetails
extends RefCounted

const T := preload("res://tools/map_import/trim_mesh.gd")
const Win := preload("res://tools/map_import/house_windows.gd")
const Facade := preload("res://tools/map_import/house_facade.gd")
const Porch := preload("res://tools/map_import/house_porch.gd")
const Shops := preload("res://tools/map_import/shop_fronts.gd")

var d: Dictionary  # building_looks.json "details"
var w: Dictionary  # building_looks.json "window"
var boarded_doors: Dictionary = {}  # D-138 decay.json "boarded_doors", set by build_cells
var boards_now: SurfaceTool  # D-218 the boards mesh of the building being made
var far_edges := {}  # D-218 edge index -> colour of a shop front, of the building made last (build_cells' far shells)
var near_street: Callable  # D-218 build_cells._nearest_street(point, reach)
var kind_variants: Dictionary = {}  # D-151 clutter kind -> variant count (door_ajar, hanging_sign), set by build_cells
var counts := {"numbers": 0, "doormats": 0, "ac_units": 0, "dishes": 0, "signs": 0, "ajar_doors": 0, "hanging_signs": 0, "boarded_doors": 0, "windows": 0, "boarded": 0, "doors": 0, "porches": 0, "garages": 0, "chimneys": 0, "burned": 0, "caved": 0, "shells": 0, "holes": 0, "porches_caved": 0}
var examples := {}  # kind -> [x, y, z, out x, out z]: the first front wall of each kind, for tests/house_look
var skip_examples := false  # D-157 set by build_cells for context cells (built, not saved)


func _init(looks_data: Dictionary) -> void:
	d = looks_data.details
	w = looks_data.window


# Per-building condition from its footprint centre: {boarded, burned, caved}.
func condition(centre: Vector2, cls: String) -> Dictionary:
	var c := {"boarded": false, "burned": false, "caved": false, "holed": false, "shell": false, "porch_caved": false, "state": "intact"}
	if cls == "shed":
		return c
	var dm: Dictionary = d.damage
	c.burned = BuildingLooks.rand01(centre, 21) < float(d.burned_chance)
	c.boarded = not c.burned and BuildingLooks.rand01(centre, 22) < float(d.boarded_house_chance)
	c.caved = cls == "house" and BuildingLooks.rand01(centre, 23) < float(d.caved_roof_chance)
	c.shell = c.burned and BuildingLooks.rand01(centre, 64) < float(dm.shell_of_burned)  # D-157
	c.holed = not c.burned and BuildingLooks.rand01(centre, 65) < float(dm.wall_hole_chance)
	c.porch_caved = cls == "house" and not c.shell and BuildingLooks.rand01(centre, 66) < float(dm.porch_caved_chance)
	if c.burned:
		counts.burned += 1
	if c.caved:
		counts.caved += 1
	c.state = "shell" if c.shell else ("burned" if c.burned else ("caved" if c.caved else ("holed" if c.holed else ("boarded" if c.boarded else "intact"))))
	return c


# D-157: drops the new damage states (wall holes, shells, caved porches) from a building near a landmark.
func spare(c: Dictionary) -> void:
	c.holed = false
	c.shell = false
	c.porch_caved = false
	c.state = "burned" if c.burned else ("caved" if c.caved else ("boarded" if c.boarded else "intact"))


# Frames / boards for every shader window, plus the door (and porch / steps / garage) on the street side.
# outline as passed to build_cells._walls (any winding), y0 = wall base (ground - 0.3), y1 = wall top.
# more (D-218): {style (HouseStyle.of), look (wall look id), parapet} and under a gable roof {rect, rise, overhang, roof (colour)}.
func add(cell: Dictionary, outline: PackedVector2Array, y0: float, y1: float, ground: float, centre: Vector2,
		cls: String, windows: bool, cond: Dictionary, front: Array, more: Dictionary) -> void:
	far_edges.clear()
	if cls == "shed":
		return
	var poly := outline.duplicate()
	if _signed_area(poly) < 0.0:
		poly.reverse()
	var trim: SurfaceTool = cell.trim_st
	var style: Dictionary = more.style
	var trim_col: Color = style.trim
	if cond.burned:
		trim_col = trim_col.darkened(0.75)
	cell.house_ground = ground
	cell.board = _board_up.bind(cell.boards_st)
	boards_now = cell.boards_st
	# the front edge: outward normal pointing most toward the nearest street
	var front_i := -1
	if not front.is_empty():
		var to_street: Vector2 = (front[0] as Vector2) - centre
		var best := 0.2
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			if a.distance_to(b) < 3.0:
				continue
			var e := (b - a).normalized()
			var dot := Vector2(e.y, -e.x).dot(to_street.normalized())
			if dot > best:
				best = dot
				front_i = i
	var wall_h := y1 - y0
	for i in poly.size():  # D-158 every wall edge, for WallArtBuilder (graffiti, ads, murals, rust)
		(cell.get_or_add("wall_edges", []) as Array).append([poly[i], poly[(i + 1) % poly.size()], ground, y1, i == front_i, cls, cond.burned, centre, windows])
	if cls == "house" and str(more.look) == "siding":
		Facade.corners(trim, poly, y0, y1, trim_col)
	if more.has("rect"):
		Facade.roof_edges(cell, more.rect, y1, more.rise, more.overhang, style, trim_col, cond, centre)
	elif cls == "house" and not cond.shell:
		Facade.flat_eaves(trim, poly, y1, more.parapet, trim_col)
	var spacing := float(w.spacing_m)
	var floor_h := float(w.floor_height_m)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var edge_len := a.distance_to(b)
		if edge_len < 0.01:
			continue
		var e := (b - a) / edge_len
		var right := Vector3(e.x, 0.0, e.y)
		var out := Vector3(e.y, 0.0, -e.x)
		var n := floori(edge_len / spacing)
		var margin := (edge_len - n * spacing) * 0.5
		var door_col := -1
		var garage_col := -1
		var bay := Vector3(-1.0, -1.0, 0.0)  # D-218 first and last column of a part standing forward, and how far
		if i == front_i:
			door_col = clampi(n / 2, 0, maxi(n - 1, 0)) if n >= 1 else -1
			if cls == "house" and edge_len >= float(d.garage_min_edge_m) and n >= 3 \
					and BuildingLooks.rand01(centre, 25) < float(d.garage_chance):
				garage_col = 0 if door_col > n / 2 else n - 1
			if cls == "house":
				bay = _front_shape(cell, a, right, out, edge_len, margin, n, door_col, y0, y1, centre, cond, more)
		var shop := cls == "large" and windows and n >= 2 and y1 - ground > 3.0 and (i == front_i or _faces_street((a + b) * 0.5, Vector2(out.x, out.z)))
		var off := 0.0
		if shop:
			off = Shops.add(cell, Vector3(a.x, 0.0, a.y), right, out, edge_len, n, margin, spacing, y0, ground, y1, float(more.get("parapet", 0.0)), door_col, cond.burned, centre, i)
			far_edges[i] = Shops.far_color
		if i == front_i:
			_door(cell, a + Vector2(out.x, out.z) * off, e, right, out, edge_len, margin, door_col, spacing, ground, cls, cond, centre, trim_col, y1, more)
			var fp := Vector3(a.x, ground, a.y) + right * edge_len * 0.5
			for kind: String in [cls, "boarded" if cond.boarded else "", "burned" if cond.burned else "", "caved" if cond.caved else "",
					"shell" if cond.shell else ""]:
				_example(kind, fp, out)
			_front_extras(cell, a + Vector2(out.x, out.z) * off, right, out, edge_len, ground, y1, cls, cond, centre, front)  # D-148
			if garage_col >= 0:
				_garage(trim, a, right, out, margin + garage_col * spacing + spacing * 0.5, bay.z if garage_col >= bay.x and garage_col <= bay.y else 0.0, ground, trim_col, cond, centre)
		if not windows or n < 1:
			continue
		var fl := 0
		while (fl + 1) * floor_h <= wall_h + 0.4:
			for col in n:
				if fl == 0 and (col == door_col or col == garage_col or shop):
					continue
				var key := centre + Vector2(i * 7 + col, fl * 13)
				var boarded := _boarded(cond, centre, i, col, fl)
				var size := Win.size(style, i == front_i or cls == "large", fl == 0 and door_col >= 0 and absi(col - door_col) == 1 and cls == "house", n, key)
				if cls == "large" and not size.is_empty():
					size = HouseStyle.data.shops.upper_window.merged({"bars": style.bars})  # one kind all along a block
				if size.is_empty():
					continue
				var o := bay.z if col >= bay.x and col <= bay.y else off
				var base := Vector3(a.x, 0.0, a.y) + right * (margin + col * spacing + spacing * 0.5) + out * o
				var top := y0 + fl * floor_h + float(HouseStyle.data.window_top_m)
				_window(trim, base + Vector3.UP * (top - float(size.h) * 0.5), right, out, size, style, trim_col, cls, i == front_i, boarded, cond, key)
				if cls == "house" and not boarded and not cond.burned and float(size.w) > 0.8 \
						and BuildingLooks.rand01(centre + Vector2(i * 3.1, col * 1.7 + fl * 5.3), 40) < float(d.street_life.ac_per_window):
					_ac_unit(trim, base, right, out, top - float(size.h), centre + Vector2(i, col))  # D-148
					(cell.get_or_add("rust_spots", []) as Array).append([base + Vector3.UP * (top - float(size.h) - 0.05), right, out])  # D-158
			fl += 1
	if cond.holed:
		_wall_holes(cell, poly, front_i, ground, y1, centre)  # D-157


# D-218: does this side of a big building stand on a street?
func _faces_street(mid: Vector2, out: Vector2) -> bool:
	if not near_street.is_valid():
		return false
	var s: Array = near_street.call(mid + out * 4.0, float(HouseStyle.load_data().shops.street_reach_m))
	return not s.is_empty() and ((s[0] as Vector2) - mid).normalized().dot(out) > 0.6


# D-218: breaks up a house front under an eave: a cross gable over 2 columns (3 on long houses) at one end, the wall below it standing
# forward in brick or another cladding; long fronts get a second one, the rest a dormer. Returns the first bay (columns, metres).
func _front_shape(cell: Dictionary, a: Vector2, right: Vector3, out: Vector3, edge_len: float, margin: float, n: int, door_col: int, y0: float, y1: float,
		centre: Vector2, cond: Dictionary, more: Dictionary) -> Vector3:
	var none := Vector3(-1.0, -1.0, 0.0)
	if not more.has("rect") or cond.caved or cond.shell or edge_len < float(HouseStyle.data.front_gable_min_edge_m) or n < 3:
		return none
	var axis: Vector2 = more.rect.axis
	if absf(right.x * axis.x + right.z * axis.y) < 0.9:
		return none  # the gable end is the front already
	var hs := HouseStyle.data
	var slope := float(more.rise) / maxf(float(more.rect.width) * 0.5, 0.01)
	var spacing := float(w.spacing_m)
	var style: Dictionary = more.style
	var origin := Vector3(a.x, 0.0, a.y)
	var left := BuildingLooks.rand01(centre, 290) < 0.5
	var bay := none
	if BuildingLooks.rand01(centre, 291) < float(hs.front_gable_chance):
		var many := 3 if n >= 8 else (2 if n >= 5 else 1)
		var c0 := 0 if left else n - many
		if door_col < c0 or door_col >= c0 + many:
			var t0 := (0.0 if c0 == 0 else margin + c0 * spacing + 0.1)
			var t1 := (edge_len if c0 + many >= n else margin + (c0 + many) * spacing - 0.1)
			var brick := str(more.look) == "siding" and BuildingLooks.rand01(centre, 292) < float(hs.bay_brick_share)
			var look := "brick" if brick else str(more.look)
			var number: int = int(BuildingLooks.rand01(centre, 293) * 15.99) if brick else (int(style.number) & ~3) + ((int(style.number) & 3) + 2) % 4
			var gable: int = number if not brick else int(style.number)
			var burn := 1.0 if cond.burned else 0.0
			if Facade.cross_gable(cell, Shops._wall_st(cell, str(more.look)), gable | (8 * 16 if str(more.look) == "siding" else 0), origin + right * (t0 + t1) * 0.5, right, out, (t1 - t0) * 0.5 + 0.1, y1,
					more.rise, slope, more.overhang, style, _trim(style, cond), more.roof, cond.burned, centre):
				var o := float(hs.bay_m)
				var st := Shops._wall_st(cell, look)
				T.wall(st, origin + right * t0 + out * o, right, out, t1 - t0, y0, y1, number, burn)
				T.wall(st, origin + right * t0, out, -right, o, y0, y1, number, burn)
				T.wall(st, origin + right * t1, out, right, o, y0, y1, number, burn)
				bay = Vector3(c0, c0 + many - 1, o)
				counts["bays"] = int(counts.get("bays", 0)) + 1
	for k in 2:  # dormers, away from the gable
		var t := edge_len * (0.3 + 0.4 * k) if edge_len > 12.0 else edge_len * 0.5
		var col := int((t - margin) / spacing)
		if (k == 1 and edge_len <= 12.0) or (bay.x >= 0.0 and col >= bay.x - 1.0 and col <= bay.y + 1.0) or BuildingLooks.rand01(centre, 295 + k) > float(hs.dormer_chance):
			continue
		if Facade.dormer(cell, Shops._wall_st(cell, str(more.look)), style.number, origin + right * t, right, out, y1, more.rise, slope, _trim(style, cond), more.roof, cond.burned, centre + Vector2(k, 0)):
			counts["dormers"] = int(counts.get("dormers", 0)) + 1
	return bay


func _trim(style: Dictionary, cond: Dictionary) -> Color:
	return (style.trim as Color).darkened(0.75) if cond.burned else style.trim


func _garage(trim: SurfaceTool, a: Vector2, right: Vector3, out: Vector3, t: float, off: float, ground: float, trim_col: Color, cond: Dictionary, centre: Vector2) -> void:
	var g: Dictionary = d.garage
	var gw := float(g.w_m)
	var gh := float(g.h_m)
	var gc := Vector3(a.x, 0.0, a.y) + right * t + Vector3.UP * (ground + gh * 0.5) + out * (off + 0.02)
	var gcol := _pick(d.garage_colors, centre, 26) * (0.5 if cond.burned else 1.0)
	T.plate(trim, gc, right, Vector3.UP, out, Vector2(gw, gh) * 0.5, T.paint(gcol, T.GARAGE if BuildingLooks.rand01(centre, 298) < 0.55 else T.GARAGE_LITE), Vector2.ZERO, Vector2(gw, 1.0))
	var wood := T.paint(trim_col, T.WOOD)
	for s: float in [-1.0, 1.0]:
		T.box(trim, gc + right * s * (gw * 0.5 + 0.06) + out * 0.02, right, out, Vector3(0.07, gh * 0.5, 0.05), wood, T.FRONT | T.SIDES)
	T.box(trim, gc + Vector3.UP * (gh * 0.5 + 0.07) + out * 0.03, right, out, Vector3(gw * 0.5 + 0.15, 0.08, 0.06), wood, T.FRONT | T.TOP | T.BOTTOM)
	counts.garages += 1
	_example("garage", gc, out)


# Boards nailed over an opening (half its size hw x hh), some of them gone.
func _board_up(c: Vector3, right: Vector3, out: Vector3, hw: float, hh: float, key: Vector2, boards: SurfaceTool) -> void:
	counts.boarded += 1
	var planks := maxi(3, int(hh * 2.0 / 0.32))
	for k in planks:
		if BuildingLooks.rand01(key + Vector2(k, 0.5), 299) < 0.15:
			continue
		var y := -hh * 0.85 + hh * 1.7 * float(k) / float(maxi(planks - 1, 1))
		var tilt := (BuildingLooks.rand01(key + Vector2(k, 1.5), 300) - 0.5) * 0.16
		_plank(boards, c + Vector3.UP * y + out * (0.105 + 0.012 * (k % 2)), (right + Vector3.UP * tilt).normalized(), out, hw + 0.1, 0.1)


# D-157: 1-2 jagged holes in side / back walls (never the front edge with the door): a dark irregular patch just
# off the wall, broken bricks round its rim and a little rubble heap on the ground below. Trim mesh only - the
# wall's collision stays (the generated buildings are hollow shells, nothing to walk into).
func _wall_holes(cell: Dictionary, poly: PackedVector2Array, front_i: int, ground: float, y1: float, centre: Vector2) -> void:
	var dm: Dictionary = d.damage
	var trim: SurfaceTool = cell.trim_st
	var want := int(dm.holes[0]) + int(BuildingLooks.rand01(centre, 67) * (int(dm.holes[1]) - int(dm.holes[0]) + 1))
	var made := 0
	for k in poly.size():
		if made >= want:
			break
		var i := (int(BuildingLooks.rand01(centre, 68) * poly.size()) + k) % poly.size()
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		if i == front_i or a.distance_to(b) < 3.0 or y1 - ground < 2.4:
			continue
		var e := (b - a).normalized()
		var right := Vector3(e.x, 0.0, e.y)
		var out := Vector3(e.y, 0.0, -e.x)
		var sd := centre + Vector2(i * 7.3, made * 3.1)
		var r := lerpf(float(dm.hole_radius_m[0]), float(dm.hole_radius_m[1]), BuildingLooks.rand01(sd, 69))
		var h := ground + clampf(lerpf(0.8, 1.8, BuildingLooks.rand01(sd, 70)), r + 0.2, y1 - ground - r - 0.2)
		# on a pier between two windows (windows sit at margin + (k + 0.5) x spacing), never over a window
		var spacing := float(w.spacing_m)
		var n := floori(a.distance_to(b) / spacing)
		if n < 2:
			continue
		var t := (a.distance_to(b) - n * spacing) * 0.5 + spacing * (1 + int(BuildingLooks.rand01(sd, 71) * (n - 1)))
		r = minf(r, (spacing - float(w.width_m)) * 0.5 - 0.08)
		var c := Vector3(a.x, h, a.y) + right * t + out * 0.04
		var dark := T.paint(Color(0.16, 0.15, 0.14), T.DARK)
		var steps := 12
		for j in steps:  # jagged dark fan
			var a0 := TAU * j / steps
			var a1 := TAU * (j + 1) / steps
			var r0 := r * lerpf(0.7, 1.15, BuildingLooks.rand01(sd + Vector2(j, 0), 72))
			var r1 := r * lerpf(0.7, 1.15, BuildingLooks.rand01(sd + Vector2((j + 1) % steps, 0), 72))
			for v: Vector3 in [c, c + (right * cos(a0) + Vector3.UP * sin(a0)) * r0, c + (right * cos(a1) + Vector3.UP * sin(a1)) * r1]:
				trim.set_color(dark)
				trim.set_normal(out)
				trim.add_vertex(v)
		var cols: Array = dm.rubble_colors
		for j in 9:  # broken bricks round the rim
			var ang := TAU * j / 9.0 + BuildingLooks.rand01(sd + Vector2(j, 1), 73)
			var p := c + (right * cos(ang) + Vector3.UP * sin(ang)) * r * 1.05 + out * 0.04
			_box(trim, p, right.rotated(out, ang), out, Vector3(0.11, 0.05, 0.06), T.paint(_pick(cols, sd + Vector2(j, 2), 74), T.STONE))
		for j in 8:  # rubble below, spilling out
			var q := Vector3(a.x, ground, a.y) + right * (t + lerpf(-r, r, BuildingLooks.rand01(sd + Vector2(j, 3), 75))) \
				+ out * lerpf(0.1, 0.9, BuildingLooks.rand01(sd + Vector2(j, 4), 76))
			var sz := lerpf(0.05, 0.14, BuildingLooks.rand01(sd + Vector2(j, 5), 77))
			_box(trim, q + Vector3.UP * sz, right.rotated(Vector3.UP, j * 0.9), out.rotated(Vector3.UP, j * 0.9), Vector3(sz * 1.5, sz, sz), T.paint(_pick(cols, sd + Vector2(j, 6), 78), T.STONE))
		_example("holed", Vector3(a.x, ground, a.y) + right * t, out)
		made += 1
	counts.holes += made


# D-157 burned shell: a charred heap of fallen roof and floor inside the footprint (trim mesh, no collision).
func debris(cell: Dictionary, centre: Vector2, ground: float, size: Vector2) -> void:
	var dm: Dictionary = d.damage
	var ch: Array = dm.char_color
	var char_c := Color(ch[0], ch[1], ch[2])
	for j in 26:
		var sd := centre + Vector2(j * 1.3, 9.0)
		var off := Vector3(lerpf(-0.35, 0.35, BuildingLooks.rand01(sd, 79)) * size.x, 0.0, lerpf(-0.35, 0.35, BuildingLooks.rand01(sd, 80)) * size.y)
		var ang := BuildingLooks.rand01(sd, 81) * TAU
		var r := Vector3(cos(ang), lerpf(-0.4, 0.4, BuildingLooks.rand01(sd, 82)), sin(ang)).normalized()
		var o := r.cross(Vector3.UP).normalized()
		var long := lerpf(0.6, 2.4, BuildingLooks.rand01(sd, 83))
		_box(cell.trim_st, Vector3(centre.x, ground + 0.15 + BuildingLooks.rand01(sd, 84) * 0.5, centre.y) + off, r, o,
			Vector3(long * 0.5, 0.06, 0.08), char_c * lerpf(0.7, 1.4, BuildingLooks.rand01(sd, 85)))
	counts.shells += 1


# Brick chimney through one roof slope, up past the ridge.
func chimney(cell: Dictionary, rect: Dictionary, eave: float, rise: float, centre: Vector2) -> void:
	if BuildingLooks.rand01(centre, 27) >= float(d.chimney_chance):
		return
	if not cell.walls.has("brick"):
		var bst := SurfaceTool.new()
		bst.begin(Mesh.PRIMITIVE_TRIANGLES)
		cell.walls.brick = bst
	var c: Vector2 = rect.centre
	var u: Vector2 = rect.axis
	var v := Vector2(-u.y, u.x)
	var along := float(rect.length) * 0.5 * (0.55 if BuildingLooks.rand01(centre, 28) < 0.5 else -0.55)
	var p := c + u * along + v * float(rect.width) * 0.2
	var s := float(d.chimney_m) * 0.5
	var top := eave + rise + 0.8
	var st: SurfaceTool = cell.walls.brick
	var bottom := eave
	var col := Color((top - bottom) / 64.0, HouseStyle.green(int(BuildingLooks.rand01(centre, 303) * 15.99)), 0.0)
	var corners := [p + (u + v) * s, p + (u - v) * s, p + (-u - v) * s, p + (-u + v) * s]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var n := Vector3(b.y - a.y, 0.0, a.x - b.x).normalized()
		var el := a.distance_to(b)
		for vt: Array in [[a, bottom, 0.0], [b, bottom, el], [b, top, el], [a, bottom, 0.0], [b, top, el], [a, top, 0.0]]:
			var q: Vector2 = vt[0]
			st.set_color(col)
			st.set_normal(n)
			st.set_uv(Vector2(float(vt[2]), float(vt[1]) - bottom))
			st.set_uv2(Vector2.ZERO)
			st.add_vertex(Vector3(q.x, float(vt[1]), q.y))
	for k in [0, 1, 2, 0, 2, 3]:  # cap
		var q: Vector2 = corners[k]
		st.set_color(col)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(q.x, q.y))
		st.set_uv2(Vector2.ZERO)
		st.add_vertex(Vector3(q.x, top, q.y))
	var cap := T.paint(Color(0.55, 0.52, 0.47), T.STONE)  # D-218 a corbelled top and a clay pot
	var cu := Vector3(u.x, 0.0, u.y)
	var cv := Vector3(v.x, 0.0, v.y)
	for side: float in [-1.0, 1.0]:
		T.box(cell.trim_st, Vector3(p.x, top - 0.02, p.y) + cv * side * (s + 0.02), cu, cv * side, Vector3(s + 0.07, 0.07, 0.05), cap)
		T.box(cell.trim_st, Vector3(p.x, top - 0.02, p.y) + cu * side * (s + 0.02), cv, cu * side, Vector3(s, 0.07, 0.05), cap, T.FRONT | T.TOP | T.BOTTOM)
	T.post(cell.trim_st, Vector3(p.x, top, p.y), 0.3, 0.14, 0.11, 6, T.paint(Color(0.50, 0.28, 0.20), T.STONE))
	counts.chimneys += 1


# Caved-in roof (build_cells leaves the middle third of the +v slope open): broken rafters across the hole,
# one snapped and hanging into the house.
# D-157 shell = true: charred rafters the whole length, both slopes, some snapped, and a charred ridge beam.
func rafters(cell: Dictionary, rect: Dictionary, eave: float, rise: float, overhang: float, shell := false) -> void:
	var c: Vector2 = rect.centre
	var u: Vector2 = rect.axis
	var v := Vector2(-u.y, u.x)
	var hl := float(rect.length) * 0.5 + overhang
	var hw := float(rect.width) * 0.5
	var col := Color(0.2, 0.15, 0.1) if not shell else Color(0.07, 0.06, 0.05)
	var along := Vector3(u.x, 0.0, u.y)
	var n := 4 if not shell else maxi(4, int(float(rect.length) / 1.2))
	for side: float in ([1.0] if not shell else [1.0, -1.0]):
		for i in n:
			var f := lerpf(0.4, 0.64, float(i) / 3.0) if not shell else (float(i) + 0.5) / n
			var r := c - u * hl + u * (hl * 2.0 * f)
			var top := Vector3(r.x, eave + rise, r.y)
			var low := Vector3(r.x + v.x * hw * side, eave, r.y + v.y * hw * side)
			if (not shell and i == 2) or (shell and (i * 7 + int(side)) % 3 == 0):  # snapped: hangs down inside
				low = top.lerp(low, 0.55) + Vector3.DOWN * 1.6
			var mid := (top + low) * 0.5
			var dir := (low - top).normalized()
			_box(cell.trim_st, mid, dir, along, Vector3(top.distance_to(low) * 0.5, 0.07, 0.05), col)
	if shell:
		var rc := Vector3(c.x, eave + rise, c.y)
		_box(cell.trim_st, rc, along, Vector3(v.x, 0.0, v.y), Vector3(hl * 0.9, 0.09, 0.07), col)


# --- pieces ----------------------------------------------------------------------------------

# c = middle of the glass on the wall (D-218: house_windows.gd).
func _window(trim: SurfaceTool, c: Vector3, right: Vector3, out: Vector3, size: Dictionary, style: Dictionary, col: Color, cls: String,
		front: bool, boarded: bool, cond: Dictionary, key: Vector2) -> void:
	var ww := float(size.w)
	var h := float(size.h)
	Win.glass(trim, c, right, out, ww, h, Win.state(key, cond.burned, boarded), size.bars, key)
	if cls == "large":  # a stone head and sill in a brick wall
		var stone := T.paint(HouseStyle.pick(HouseStyle.data.shops.stone, BuildingLooks.rand01(key.floor(), 301)).darkened(0.7 if cond.burned else 0.0), T.STONE)
		T.box(trim, c + Vector3.UP * (h * 0.5 + 0.12) + out * 0.03, right, out, Vector3(ww * 0.5 + 0.14, 0.12, 0.03), stone, T.FRONT | T.BOTTOM | T.SIDES)
		T.box(trim, c - Vector3.UP * (h * 0.5 + 0.05) + out * 0.05, right, out, Vector3(ww * 0.5 + 0.1, 0.05, 0.05), stone, T.FRONT | T.TOP | T.BOTTOM | T.SIDES)
	else:
		Win.casing(trim, c, right, out, ww, h, T.paint(col, T.WOOD), float(d.frame_depth_m), float(d.frame_w_m), front)
		if front and style.shutters != null and ww < 1.7 and not cond.burned:
			Win.shutters(trim, c, right, out, ww, h, float(d.frame_w_m), style.shutters, key)
	counts.windows += 1
	if boarded:
		_board_up(c, right, out, ww * 0.5, h * 0.5, key, boards_now)


func _door(cell: Dictionary, a: Vector2, e: Vector2, right: Vector3, out: Vector3, edge_len: float, margin: float,
		door_col: int, spacing: float, ground: float, cls: String, cond: Dictionary, centre: Vector2, trim_col: Color, wall_top: float, more: Dictionary) -> void:
	var dd: Dictionary = d.door
	var t := margin + door_col * spacing + spacing * 0.5 if door_col >= 0 else edge_len * 0.5
	var big := cls != "house"
	var dw := float(dd.w_m) * (1.9 if big else 1.0)
	var dh := float(dd.h_m)
	var base := Vector3(a.x, 0.0, a.y) + right * t
	var trim: SurfaceTool = cell.trim_st
	var door_c := _pick(dd.colors, centre, 29) if not big else Color(0.03, 0.035, 0.04)
	if cond.burned:
		door_c = door_c.darkened(0.8)
	var step_n := int(dd.steps)
	var step_h := float(dd.step_h_m)
	var floor_y := ground + (step_n * step_h if not big else 0.0)
	var sl: Dictionary = d.street_life
	if not big and not cond.boarded and not cond.burned and kind_variants.has("door_ajar") \
			and BuildingLooks.rand01(centre, 56) < float(sl.door_ajar_chance):  # D-151 left open, creaking in the wind
		var open := deg_to_rad(lerpf(float(sl.door_ajar_deg[0]), float(sl.door_ajar_deg[1]), BuildingLooks.rand01(centre, 57)))
		var pd := right * cos(open) + out * sin(open)
		var hinge := base - right * (dw * 0.5) + Vector3.UP * floor_y + out * 0.03
		var v := int(BuildingLooks.rand01(centre, 58) * int(kind_variants.door_ajar)) % int(kind_variants.door_ajar)
		cell.clutter.append(["door_ajar", v, hinge, atan2(-pd.z, pd.x), 1.0])
		door_c = Color(0.02, 0.02, 0.022)  # the dark doorway behind it
		counts.ajar_doors += 1
	var leaf: int = T.DARK if door_c.v < 0.05 and not big else (T.DOOR_SHOP if big else int(more.style.door))
	T.plate(trim, base + Vector3.UP * (floor_y + dh * 0.5) + out * 0.05, right, Vector3.UP, out, Vector2(dw, dh) * 0.5,
		T.paint(door_c if not big else HouseStyle.pick(HouseStyle.data.shops.fronts, BuildingLooks.rand01(centre, 302)), leaf), Vector2.ZERO, Vector2.ONE)
	if not big and not cond.boarded and not cond.burned and door_c.v > 0.05:  # D-155 a door a horde can slam open
		_fx(cell, "door", base - right * (dw * 0.5) + Vector3.UP * floor_y + out * 0.05, [atan2(-right.z, right.x), dw, dh, door_c, out])
	var fw := float(d.frame_w_m)
	var wood := T.paint(trim_col, T.WOOD)
	for sx: float in [-1.0, 1.0]:
		T.box(trim, base + right * sx * (dw * 0.5 + fw * 0.5) + Vector3.UP * (floor_y + dh * 0.5) + out * 0.05, right, out, Vector3(fw * 0.5, dh * 0.5, 0.05), wood, T.FRONT | T.SIDES)
	T.box(trim, base + Vector3.UP * (floor_y + dh + fw * 0.6) + out * 0.06, right, out, Vector3(dw * 0.5 + fw + 0.03, fw * 0.6, 0.06), wood, T.FRONT | T.TOP | T.BOTTOM | T.SIDES)
	counts.doors += 1
	_door_boards(cell, base, right, out, floor_y, dw, dh, big, cond, centre)
	_number_and_mat(trim, base, right, out, floor_y, dw, dh, big, cond, centre)  # D-148
	if big:
		return
	var faces: PackedVector3Array = cell.b_faces
	var step_col := T.paint(Color(0.62, 0.60, 0.55), T.STONE)
	var p: Dictionary = d.porch
	var porch := BuildingLooks.rand01(centre, 30) < float(d.porch_chance)
	var depth := 0.0
	if porch:
		var pw := float(p.w_m) * 0.5
		var pd := float(p.d_m)
		var deck_c := base + out * (pd * 0.5) + Vector3.UP * (ground + floor_y) * 0.5
		var deck_h := (floor_y - ground) * 0.5
		_box(trim, deck_c - Vector3.UP * 0.15, right, out, Vector3(pw, deck_h + 0.15, pd * 0.5), T.paint(Color(0.50, 0.44, 0.36).darkened(0.6 if cond.burned else 0.0), T.WOOD), faces, true)
		var roof_c := Color(0.24, 0.22, 0.2).darkened(0.6 if cond.burned else 0.0)
		if cond.porch_caved:
			var fall := 1.0 if BuildingLooks.rand01(centre, 86) < 0.5 else -1.0  # D-157 caved porch: this side's post gone
			for sx: float in [-1.0, 1.0]:
				var tall := float(p.roof_h_m) * (0.5 if sx != fall else 0.15)
				T.box(trim, base + right * (pw - 0.08) * sx + out * (pd - 0.08) + Vector3.UP * (floor_y + tall), right, out, Vector3(0.06, tall, 0.06), wood, T.FRONT | T.SIDES)
			_fallen_porch_roof(trim, base, right, out, pw, pd, floor_y, ground, float(p.roof_h_m), fall, T.paint(roof_c, T.WOOD), wood)
			counts.porches_caved += 1
			_example("porch_caved", base + Vector3.UP * ground, out)
		else:
			Porch.add(cell, base, right, out, floor_y, ground, wall_top, dh, p, more.style, trim_col, more.get("roof", roof_c), cond.burned, [t, edge_len - t], centre)
		depth = pd
		counts.porches += 1
		_example("porch", base + Vector3.UP * ground, out)
	for s in step_n:
		var sy := ground + (step_n - s - 1) * step_h
		var sc := base + out * (depth + float(dd.step_d_m) * (s + 0.5)) + Vector3.UP * (sy + step_h * 0.5 - 0.15)
		_box(trim, sc, right, out, Vector3(0.75, step_h * 0.5 + 0.15, float(dd.step_d_m) * 0.5), step_col, faces, true)


# D-157 caved porch: the porch roof still hangs off the wall at the far side and has dropped to the ground at the
# fallen post's corner (a sloped slab, no collision), clear of the door in the middle.
func _fallen_porch_roof(st: SurfaceTool, base: Vector3, right: Vector3, out: Vector3, pw: float, pd: float, floor_y: float,
		ground: float, roof_h: float, fall: float, col: Color, post_col: Color) -> void:
	var top := floor_y + roof_h
	var wall_in := base + right * (pw + 0.15) * -fall * 0.2 + Vector3.UP * top
	var wall_out := base + right * (pw + 0.15) * fall + Vector3.UP * (top - 0.4)
	var front_in := wall_in + out * (pd + 0.2) + Vector3.DOWN * 0.6
	var front_out := base + right * (pw + 0.3) * fall + out * (pd + 0.35) + Vector3.UP * (ground + 0.1)
	var quad := [wall_in, wall_out, front_out, wall_in, front_out, front_in]
	var n := ((wall_out - wall_in).cross(front_in - wall_in)).normalized()
	for side: float in [1.0, -1.0]:  # both faces
		for k in 6:
			st.set_color(col)
			st.set_normal(n * side)
			st.add_vertex((quad[k if side > 0.0 else 5 - k] as Vector3) + n * side * 0.03)
	_box(st, (wall_out + front_out) * 0.5, (front_out - wall_out).normalized(), right, Vector3(wall_out.distance_to(front_out) * 0.5, 0.05, 0.05), post_col)


# D-148: the house number on a small plate beside the door, and a doormat in front of it.
func _number_and_mat(trim: SurfaceTool, base: Vector3, right: Vector3, out: Vector3, floor_y: float, dw: float, dh: float,
		big: bool, cond: Dictionary, centre: Vector2) -> void:
	var sl: Dictionary = d.street_life
	if not cond.burned and BuildingLooks.rand01(centre, 41) < float(sl.number_chance):
		var num := str(100 + int(BuildingLooks.rand01(centre, 42) * 28.0) * 100 + int(BuildingLooks.rand01(centre, 43) * 49.0))
		var h := float(sl.digit_h_m)
		var pc := base + right * (dw * 0.5 + 0.45) + Vector3.UP * (floor_y + dh * 0.72) + out * 0.03
		_box(trim, pc, right, out, Vector3(h * 0.4 * num.length() + 0.05, h * 0.5 + 0.04, 0.012), T.paint(_c(sl.plate_color), T.PRINT))
		_digits(trim, pc + out * 0.014, right, out, num, h, _c(sl.digit_color))
		counts.numbers += 1
	if not big and BuildingLooks.rand01(centre, 44) < float(sl.doormat_chance):
		var mc := _pick(sl.doormat_colors, centre, 45).darkened(0.3 if cond.burned else 0.0)
		_box(trim, base + out * 0.38 + Vector3.UP * (floor_y + 0.012), right, out, Vector3(0.42, 0.012, 0.26), mc)
		counts.doormats += 1


# Seven-segment digits, centred on c, each h tall.
func _digits(st: SurfaceTool, c: Vector3, right: Vector3, out: Vector3, num: String, h: float, col: Color) -> void:
	right = -right  # D-218: right points to the reader's left on these walls; the numbers were mirrored
	const SEG := {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc",
		"7": "abc", "8": "abcdefg", "9": "abcdfg"}
	var w := h * 0.5
	var t := h * 0.12
	for i in num.length():
		var dc := c + right * ((i - (num.length() - 1) * 0.5) * w * 1.6)
		for sgm: String in SEG.get(num[i], ""):
			var horiz := sgm in ["a", "g", "d"]
			var at := Vector3.ZERO
			if sgm == "a":
				at = Vector3.UP * h * 0.5
			elif sgm == "d":
				at = -Vector3.UP * h * 0.5
			elif not horiz:
				at = right * w * 0.5 * (1.0 if sgm in ["b", "c"] else -1.0) + Vector3.UP * h * 0.25 * (1.0 if sgm in ["b", "f"] else -1.0)
			var half := Vector3(w * 0.5, t * 0.5, 0.004) if horiz else Vector3(t * 0.5, h * 0.25, 0.004)
			T.plate(st, dc + at, right, Vector3.UP, out, Vector2(half.x, half.y), T.paint(col, T.PRINT))


# D-148: a window AC unit hanging out of the lower half of a window.
func _ac_unit(trim: SurfaceTool, base: Vector3, right: Vector3, out: Vector3, sill_y: float, key: Vector2) -> void:
	var sl: Dictionary = d.street_life
	var col := T.paint(_pick(sl.ac_colors, key, 46).darkened(BuildingLooks.rand01(key, 47) * 0.35), T.METAL)
	var c := base + Vector3.UP * (sill_y + 0.2) + out * 0.22
	_box(trim, c, right, out, Vector3(0.32, 0.2, 0.28), col)
	for k in 4:  # grille slats
		_box(trim, c + out * 0.282 + Vector3.UP * (-0.12 + k * 0.08), right, out, Vector3(0.26, 0.012, 0.004), col.darkened(0.45))
	_box(trim, c - Vector3.UP * 0.21 + out * 0.05, right, out, Vector3(0.3, 0.012, 0.25), col.darkened(0.2))  # bracket
	counts.ac_units += 1


# D-148: a satellite dish high on the front wall, and on big buildings a storefront sign with letters missing.
func _front_extras(cell: Dictionary, a: Vector2, right: Vector3, out: Vector3, edge_len: float, ground: float, y1: float,
		cls: String, cond: Dictionary, centre: Vector2, front: Array) -> void:
	var sl: Dictionary = d.street_life
	var trim: SurfaceTool = cell.trim_st
	if cls == "house" and not cond.burned and BuildingLooks.rand01(centre, 48) < float(sl.dish_chance):
		var corner := 0.7 if BuildingLooks.rand01(centre, 49) < 0.5 else edge_len - 0.7
		var c := Vector3(a.x, 0.0, a.y) + right * corner + Vector3.UP * (y1 - 0.55) + out * 0.35
		_box(trim, c - out * 0.18, right, out, Vector3(0.025, 0.025, 0.18), Color(0.4, 0.4, 0.4))  # arm
		_dish(trim, c, right, out, 0.32, T.paint(_c(sl.dish_color).darkened(BuildingLooks.rand01(centre, 50) * 0.4), T.METAL))
		counts.dishes += 1
	var front_mid := Vector3(a.x, 0.0, a.y) + right * edge_len * 0.5
	if cond.burned and BuildingLooks.rand01(centre, 61) < float(sl.fx_burn_chance):  # D-154 still smouldering inside
		_fx(cell, "burn", front_mid - out * 2.5 + Vector3.UP * (ground + 0.3))
	elif cls == "house" and BuildingLooks.rand01(centre, 62) < float(sl.fx_drip_chance):  # D-154 a gutter dripping
		_fx(cell, "drip", Vector3(a.x, 0.0, a.y) + right * 0.25 + out * 0.3 + Vector3.UP * (y1 - 0.05))
	elif cls != "house" and cls != "shed" and BuildingLooks.rand01(centre, 63) < float(sl.fx_pipe_chance):  # D-154 a leaking pipe
		_fx(cell, "drip", front_mid + right * edge_len * 0.3 + out * 0.2 + Vector3.UP * (ground + 3.2))
	if cls == "house" or cls == "shed" or cond.burned or edge_len < 6.0:
		return
	var names: Array = sl.sign_names
	var word := str(names[int(BuildingLooks.rand01(centre, 51) * names.size()) % names.size()])
	var shown := word
	# D-197: at most one fallen letter, never the first or last, so the name still reads (LAUNDR MAT, not LAUND OM T).
	if word.length() >= 6 and BuildingLooks.rand01(centre, 52) < float(sl.sign_missing) * 3.0:
		var k := 1 + int(BuildingLooks.rand01(centre, 56) * (word.length() - 2))
		if word[k] != " ":
			shown = word.substr(0, k) + " " + word.substr(k + 1)
	var bw := minf(edge_len * 0.6, 1.0 + word.length() * 0.42)
	var door_top := ground + float(d.door.h_m)
	var sc := Vector3(a.x, 0.0, a.y) + right * edge_len * 0.5 + Vector3.UP * minf(door_top + 0.75, y1 - 0.45) + out * 0.06
	var board := _pick(sl.sign_board_colors, centre, 53).darkened(0.25 + BuildingLooks.rand01(centre, 54) * 0.3)
	_box(trim, sc, right, out, Vector3(bw * 0.5, 0.36, 0.05), board)
	var lab := Label3D.new()
	lab.text = shown
	lab.font = SignMaker.font("bebas")  # D-197 sign-painter caps, not the default UI font
	lab.font_size = 96
	lab.pixel_size = 0.006
	lab.outline_size = 0
	lab.modulate = _pick(sl.sign_text_colors, centre, 55).darkened(0.15)
	lab.shaded = true
	lab.double_sided = false
	lab.visibility_range_end = float(sl.sign_visible_m)
	var root: Node3D = cell.root
	root.add_child(lab)
	lab.transform = Transform3D(Basis(-right, Vector3.UP, out), sc + out * 0.056)  # right-handed, reads left to right from the street
	lab.name = "StoreSign_%d" % counts.signs
	counts.signs += 1
	var hx := edge_len * 0.5 + bw * 0.5 + 0.8  # D-151 a blade sign beside it, swinging in the wind
	if kind_variants.has("hanging_sign") and hx < edge_len - 0.5 and BuildingLooks.rand01(centre, 59) < float(sl.hanging_sign_chance):
		var hp := Vector3(a.x, 0.0, a.y) + right * hx + Vector3.UP * minf(door_top + 0.95, y1 - 0.2)
		var v := int(BuildingLooks.rand01(centre, 60) * int(kind_variants.hanging_sign)) % int(kind_variants.hanging_sign)
		cell.clutter.append(["hanging_sign", v, hp, atan2(out.x, out.z), 1.0])
		counts.hanging_signs += 1


# D-154 an effect spot (burn / drip) in the cell's FxSpots node (meta "spots" = [[kind, position, extra...], ...]) for
# FxDirector; D-155 "door" spots (hinge, then yaw, width, height, colour, out) for HordeMotion.
func _fx(cell: Dictionary, kind: String, p: Vector3, extra: Array = []) -> void:
	var root: Node3D = cell.root
	var holder := root.get_node_or_null("FxSpots")
	if holder == null:
		holder = Node3D.new()
		holder.name = "FxSpots"
		holder.set_meta("spots", [])
		root.add_child(holder)
	(holder.get_meta("spots") as Array).append([kind, p] + extra)
	counts["fx_" + kind] = int(counts.get("fx_" + kind, 0)) + 1


# A shallow dish facing out (and a little up), as a fan of triangles in the trim mesh.
func _dish(st: SurfaceTool, c: Vector3, right: Vector3, out: Vector3, r: float, col: Color) -> void:
	var face := (out + Vector3.UP * 0.35).normalized()
	var u := right
	var v := face.cross(u).normalized()
	var tip := c - face * r * 0.25
	for i in 10:
		var a0 := TAU * i / 10.0
		var a1 := TAU * (i + 1) / 10.0
		var p0 := c + (u * cos(a0) + v * sin(a0)) * r
		var p1 := c + (u * cos(a1) + v * sin(a1)) * r
		for q: Vector3 in [tip, p0, p1, tip, p1, p0]:
			st.set_color(col)
			st.set_normal(face)
			st.add_vertex(q)


func _c(a: Array) -> Color:
	return Color(float(a[0]), float(a[1]), float(a[2]))


# D-138: planks nailed across the front door (horizontal + an X), from decay.json "boarded_doors".
func _door_boards(cell: Dictionary, base: Vector3, right: Vector3, out: Vector3, floor_y: float, dw: float, dh: float,
		big: bool, cond: Dictionary, centre: Vector2) -> void:
	var bd := boarded_doors
	if bd.is_empty() or cond.burned:
		return
	var chance := float(bd.other_house_chance)
	if cond.boarded:
		chance = float(bd.large_boarded_chance) if big else float(bd.boarded_house_chance)
	if BuildingLooks.rand01(centre, 41) >= chance:
		return
	var st: SurfaceTool = cell.boards_st
	var c := base + Vector3.UP * (floor_y + dh * 0.5) + out * 0.08
	var n := int(bd.planks[0]) + int(BuildingLooks.rand01(centre, 42) * (int(bd.planks[1]) - int(bd.planks[0]) + 1))
	for k in n:
		var y := -dh * 0.38 + dh * 0.76 * float(k) / float(maxi(n - 1, 1))
		var r := (right + Vector3.UP * sin(c.x * 5.0 + float(k) * 1.9) * 0.08).normalized()
		_plank(st, c + Vector3.UP * y, r, out, dw * 0.5 + 0.14, 0.09)
	if bool(bd.cross):
		for sx: float in [-1.0, 1.0]:
			var diag := right * dw * sx + Vector3.UP * dh * 0.8
			_plank(st, c + out * 0.025, diag.normalized(), out, diag.length() * 0.5, 0.08)
	counts.boarded_doors += 1


# D-218: boarded-up houses have boards on a third of their windows, others on very few (house_styles.json).
func _boarded(cond: Dictionary, centre: Vector2, edge: int, col: int, fl: int) -> bool:
	var share := float(HouseStyle.data.boarded_of_boarded_house if cond.boarded else HouseStyle.data.boarded_other)
	return BuildingLooks.rand01(centre + Vector2(edge * 7 + col, fl * 13), 32) < share


# An axis box (5 sides, the back against the wall left out). half = (along right, up, along out).
# collide = also append its triangles to faces (the building's collision).
func _box(st: SurfaceTool, c: Vector3, right: Vector3, out: Vector3, half: Vector3, col: Color,
		faces := PackedVector3Array(), collide := false) -> void:
	var r := right * half.x
	var u := Vector3.UP * half.y
	var o := out * half.z
	var quads := [
		[c + o - r - u, c + o + r - u, c + o + r + u, c + o - r + u, out],  # front
		[c - o - r + u, c - o + r + u, c + o + r + u, c + o - r + u, Vector3.UP],  # top
		[c - o - r - u, c + o - r - u, c + o + r - u, c - o + r - u, Vector3.DOWN],  # bottom
		[c - o + r - u, c - o + r + u, c + o + r + u, c + o + r - u, right],  # right side
		[c - o - r - u, c + o - r - u, c + o - r + u, c - o - r + u, -right],  # left side
	]
	for q: Array in quads:
		var nrm: Vector3 = q[4]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_color(col)
			st.set_normal(nrm)
			st.set_uv(Vector2.ZERO)
			st.add_vertex(q[k])
			if collide:
				faces.append(q[k])


func _plank(st: SurfaceTool, c: Vector3, right: Vector3, out: Vector3, half_len: float, half_h: float) -> void:
	var up := out.cross(right).normalized() * -1.0
	if up.y < 0.0:
		up = -up
	var r := right * half_len
	var u := up * half_h
	var pts := [c - r - u, c + r - u, c + r + u, c - r + u]
	var uvs := [Vector2(0, 0), Vector2(half_len * 2.0, 0), Vector2(half_len * 2.0, half_h * 2.0), Vector2(0, half_h * 2.0)]
	var shift := Vector2(fmod(absf(c.x * 1.7 + c.z), 3.0), fmod(absf(c.y * 2.3), 2.0))
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_normal(out)
		st.set_uv((uvs[k] as Vector2) + shift)
		st.add_vertex(pts[k])


func _example(kind: String, p: Vector3, out: Vector3) -> void:
	if kind != "" and not examples.has(kind) and not skip_examples:
		examples[kind] = [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01), snappedf(out.x, 0.001), snappedf(out.z, 0.001)]


func _pick(list: Array, centre: Vector2, salt: int) -> Color:
	var c: Array = list[mini(int(BuildingLooks.rand01(centre, salt) * list.size()), list.size() - 1)]
	return Color(c[0], c[1], c[2])


func _signed_area(poly: PackedVector2Array) -> float:
	var s := 0.0
	for i in poly.size():
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		s += p.x * q.y - q.x * p.y
	return s
