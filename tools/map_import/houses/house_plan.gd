# HousePlan - D-224: works out one generated house from its real footprint: how old it is, what kind of house, which parts it is made of
# (main body, garage, wings: rectangles in the house's own frame), its walls with their windows and doors, porch, chimney. Always the
# same for the same footprint. Pure numbers, no meshes: house_build.gd draws it, floor_plan.gd lays out the rooms of open ones.
# The house's own frame: x to the side, z toward the street (the front), y up from the highest ground at the walls.
# Numbers: data/art/house_types.json. Offline only. Depends on: FootprintShape, footprint_parts.gd, wall_layout.gd, HouseStyle, DataLoader.
extends RefCounted

const Parts := preload("res://tools/map_import/houses/footprint_parts.gd")
const Layout := preload("res://tools/map_import/houses/wall_layout.gd")

static var data: Dictionary = {}


static func load_data() -> Dictionary:
	if data.is_empty():
		data = DataLoader.load_json("res://data/art/house_types.json")
		HouseStyle.load_data()
	return data


# street: a point on the nearest street or null. height: measured height (roughly the middle of the roof), storeys: from OSM or 0.
static func make(poly: PackedVector2Array, centre: Vector2, height: float, tag: String, street: Variant, storeys: int) -> Dictionary:
	load_data()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(roundi(centre.x * 10.0), roundi(centre.y * 10.0), 224))
	var rect := FootprintShape.oriented_rect(poly)
	if rect.is_empty():
		return {}
	var u: Vector2 = rect.axis
	var to: Vector2 = ((street as Vector2) - centre) if street != null else Vector2.from_angle(rng.randf() * TAU)
	var o := u
	for c: Vector2 in [u, -u, u.orthogonal(), -u.orthogonal()]:
		if c.dot(to) > o.dot(to):
			o = c
	var r := Vector2(-o.y, o.x)
	var mid: Vector2 = rect.centre
	var local := PackedVector2Array()
	for p in poly:
		local.append(Vector2((p - mid).dot(r), (p - mid).dot(o)))
	var parts := Parts.split(local)
	if parts.is_empty():
		return {}
	var area := FootprintShape.area(poly)
	var year := year_of(centre, area)
	var lo := parts[0].position
	var hi := parts[0].end
	for p in parts:
		lo = lo.min(p.position)
		hi = hi.max(p.end)
	var size := hi - lo
	var type := _pick_type(tag, size, area, height, year, rng)
	var t: Dictionary = data.types[type]
	var plan := {"origin": mid, "right": r, "out": o, "centre": centre, "type": type, "year": year, "area": area, "has_street": street != null,
		"floor": float(t.floor), "storey": float(t.storey), "eave_out": float(t.eave), "rake_out": float(t.rake), "seed": rng.randi()}
	var up := storeys >= 2 if storeys > 0 else rng.randf() < _upper_chance(type, float(t.upper), height)
	plan.storeys = maxi(2 if up else 1, mini(storeys, 4))
	if type == "flats":
		plan.storeys = clampi(storeys if storeys > 0 else roundi(height / 2.9), 2, 3)
	if type in ["cape", "bungalow", "folk"] and up:
		plan.storeys = 1 if type != "folk" else 2
		plan.attic = true  # rooms under the roof: dormers, gable windows
	plan.whole = Rect2(-Vector2(float(rect.length), float(rect.width)) * 0.5, Vector2(float(rect.length), float(rect.width))) if absf(o.dot(u)) < 0.5 \
		else Rect2(-Vector2(float(rect.width), float(rect.length)) * 0.5, Vector2(float(rect.width), float(rect.length)))   # the rectangle round the footprint
	plan.wings = Parts.mass(parts, type, t, plan, rng, data)
	_style(plan, t, rng)
	Layout.lay_out(plan, t, data, rng)
	return plan


static func year_of(centre: Vector2, area: float) -> int:
	load_data()
	var d := centre.distance_to(Vector2(data.downtown[0], data.downtown[1]))
	var list: Array = data.years
	var y := float(list[-1][1])
	for i in list.size() - 1:
		if d < float(list[i + 1][0]):
			y = lerpf(float(list[i][1]), float(list[i + 1][1]), (d - float(list[i][0])) / (float(list[i + 1][0]) - float(list[i][0])))
			break
	var block := (centre / float(data.block_m)).floor()
	y += (BuildingLooks.rand01(block * 7.0, 610) - 0.5) * 2.0 * float(data.block_spread)
	y += (BuildingLooks.rand01(centre, 611) - 0.5) * 2.0 * float(data.own_spread)
	if y > 1935.0:
		y += clampf((area - 135.0) * 0.12, -10.0, 16.0)
	return clampi(roundi(y), 1895, 2010)


static func _pick_type(tag: String, size: Vector2, area: float, height: float, year: int, rng: RandomNumberGenerator) -> String:
	var short := minf(size.x, size.y)
	var long := maxf(size.x, size.y)
	if tag == "static_caravan" or (short < 5.6 and long > 11.0 and long < 27.0):
		return "trailer"
	if tag in ["apartments", "dormitory", "terrace"] or area > 470.0 or (long > 27.0 and area > 260.0):
		return "flats" if height > 4.6 or area > 420.0 else "duplex"
	if area > 300.0 and size.x > 19.0:
		return "duplex"
	var all := 0.0
	var w := {}
	for id: String in data.types:
		var t: Dictionary = data.types[id]
		var inside := minf(year - float(t.from), float(t.to) - year)
		var x := float(t.weight) * clampf((inside + 3.0) / 8.0, 0.0, 1.0)
		if id == "foursquare" and (height > 0.0 and height < 4.3 or area > 170.0):
			x = 0.0
		if id == "split" and height > 0.0 and height < 3.6:
			x *= 0.2
		if id in ["folk", "foursquare", "cape"] and short > 11.5:
			x *= 0.15
		if x > 0.0:
			w[id] = x
			all += x
	var pick := rng.randf() * all
	for id: String in w:
		pick -= float(w[id])
		if pick <= 0.0:
			return id
	return "ranch"


# The measured height is about the middle of the roof: 3-4 m a single storey, 5 m and more two.
static func _upper_chance(type: String, base: float, height: float) -> float:
	if type in ["foursquare", "flats", "split"]:
		return 1.0
	if height <= 0.0 or base <= 0.0:
		return base
	return clampf(base * 0.35 + smoothstep(3.9, 5.2, height) * 0.75, 0.0, 1.0)


# Paint, cladding, trim, roof: what goes together. number = the wall shader's paint and cladding number (HouseStyle).
static func _style(plan: Dictionary, t: Dictionary, rng: RandomNumberGenerator) -> void:
	var hs := HouseStyle.data
	var clad := int((t.clads as Array)[rng.randi() % (t.clads as Array).size()])
	var skirt := 1 if plan.type in ["ranch", "split", "minimal"] and rng.randf() < 0.3 and clad != 2 else 0
	var number := rng.randi() % 16 + 16 * (clad + 4 * (skirt + (2 if rng.randf() < 0.4 else 0)))
	var brick := rng.randi() % 16
	plan.siding = number
	plan.brick = brick + 16 * (rng.randi() % 4) if rng.randf() < 0.9 else brick + 16 * 4
	var look := "brick" if rng.randf() < float(t.brick) else ("concrete" if rng.randf() < 0.05 and plan.type != "trailer" else "siding")
	plan.walls_look = look
	plan.front_look = "brick" if look == "siding" and rng.randf() < float(t.front_brick) else look
	var numbers := {"siding": plan.siding, "brick": plan.brick, "concrete": rng.randi() % 16}  # painted stucco
	plan.wall_number = numbers[look]
	plan.front_number = numbers[plan.front_look]
	plan.trim = HouseStyle.pick(hs.trims, rng.randf())
	plan.shutters = HouseStyle.pick(hs.shutters, rng.randf()) if t.windows != "slider" and rng.randf() < (0.55 if plan.type in ["cape", "minimal", "modern"] else 0.2) else null
	plan.roof = HouseStyle.pick(hs.roofs, rng.randf())
	var kinds := [0.45, 0.43, 0.08, 0.04] if plan.type != "trailer" else [0.1, 0.0, 0.0, 0.9]
	var x := rng.randf()
	plan.roof_kind = 0
	for i in 4:
		x -= float(kinds[i])
		if x <= 0.0:
			plan.roof_kind = i
			break
	plan.door = 4 + rng.randi() % 3
	var win: Dictionary = data.window_sizes[t.windows]
	plan.bars = int((win.bars as Array)[rng.randi() % (win.bars as Array).size()])
	plan.post = {"bungalow": 1, "folk": 2, "foursquare": 1 if rng.randf() < 0.5 else 2}.get(plan.type, 0 if rng.randf() < 0.7 else 2)
	var doors: Array = [[0.34, 0.12, 0.1], [0.18, 0.22, 0.28], [0.5, 0.46, 0.38], [0.15, 0.15, 0.14], [0.28, 0.32, 0.25], [0.42, 0.27, 0.16], [0.62, 0.6, 0.55]]
	plan.door_color = HouseStyle.pick(doors, rng.randf())
	plan.garage_color = HouseStyle.pick([[0.72, 0.71, 0.66], [0.6, 0.58, 0.52], [0.45, 0.42, 0.36], [0.66, 0.62, 0.52]], rng.randf())
