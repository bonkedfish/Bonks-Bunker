# BikePaint - D-223: what makes each motorcycle its own: its colours and how faded, chipped, rusty, dusty and oily it is, worked out from a text that is the same on
# every PC (the bike's id), so everybody sees the same scratches. A material pair per bike: {solid, glass}. Presentation only.
# Depends on: BikeRules (schemes, shape), shaders/bike.gdshader, shaders/bike_glass.gdshader, assets/bikes, assets/textures/w_mask, w_leather.
class_name BikePaint
extends RefCounted

const ROWS := ["dirt_250", "moto_450", "cafe_500", "sport_600", "cruiser_1200", "bagger_1700", "patrol_900"]  # rows of decals.png


# How worn the bike `key` is: {wear 0..1 (0 = looked after), fade, chips, rust, dust, oil, seed}. Pure numbers.
static func condition(key: String) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash("bike " + key)
	var w := r.randf()
	var some := func(lo: float, hi: float) -> float: return clampf(lerpf(lo, hi, w) + r.randf_range(-0.14, 0.14), 0.02, 1.0)
	return {"wear": w, "fade": some.call(0.12, 0.85), "chips": some.call(0.12, 1.0), "rust": some.call(0.06, 0.92), "dust": some.call(0.30, 0.95),
		"oil": some.call(0.25, 0.80), "seed": r.randf()}


static func make(id: String, scheme: int, key: String) -> Dictionary:
	var b := BikeRules.bike(id)
	var sc: Array = b.schemes[clampi(scheme, 0, (b.schemes as Array).size() - 1)]
	var c := condition(key)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/bike.gdshader")
	m.set_shader_parameter("mask", load("res://assets/textures/w_mask/mask.png"))
	m.set_shader_parameter("leather", load("res://assets/textures/w_leather/arm.jpg"))
	m.set_shader_parameter("tread", load("res://assets/bikes/tread.png"))
	m.set_shader_parameter("decals", load("res://assets/bikes/decals.png"))
	m.set_shader_parameter("paint", _col(sc[0]))
	m.set_shader_parameter("trim", _col(sc[1]))
	m.set_shader_parameter("frame_paint", _col(sc[2]))
	if sc.size() > 3:
		m.set_shader_parameter("seat_paint", _col(sc[3]))
	m.set_shader_parameter("pleat", float(b.shape.get("pleat", 0.0)))
	m.set_shader_parameter("decal_row", float(maxi(ROWS.find(id), 0)))
	var g := ShaderMaterial.new()
	g.shader = load("res://shaders/bike_glass.gdshader")
	g.set_shader_parameter("mask", load("res://assets/textures/w_mask/mask.png"))
	for k: String in ["seed", "fade", "dust"]:
		m.set_shader_parameter(k, c[k])
		g.set_shader_parameter(k, c[k])
	for k: String in ["chips", "rust", "oil"]:
		m.set_shader_parameter(k, c[k])
	g.set_shader_parameter("dark", float(b.shape.get("screen_dark", 0.10)))
	return {"solid": m, "glass": g}


static func _col(a: Array) -> Color:
	return Color(a[0], a[1], a[2])
