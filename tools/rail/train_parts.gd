# TrainParts (D-227) - sets railway cars, wreckage and what lies in them down in a landmark: coupled on a track, or off the rails where the ground holds them. Tool time only.
# A car = up to three mesh nodes (near / mid / far) with its own look (shaders/train.gdshader look_own) and the collision boxes of data/map/rail_stock.json.
# Depends on: rail_line.gd, LandmarkKit, Ladder, data/art/prop_catalog.json, assets/rail.
extends RefCounted

const RailLine := preload("res://tools/map_import/rail_line.gd")
const NEAR_M := 42.0
const MID_M := 150.0
const FAR_M := 1100.0

var cars := 0
var _k: LandmarkKit
var _line: RailLine
var _o: Vector3                  # map place and height of the landmark's origin
var _stock: Dictionary
var _catalog: Dictionary
var _by_id := {}                 # car id -> Transform3D (local to the landmark)


func _init(k: LandmarkKit, line: RailLine, origin: Vector3) -> void:
	_k = k
	_line = line
	_o = origin
	_stock = DataLoader.load_json("res://data/map/rail_stock.json")
	_catalog = DataLoader.load_json("res://data/art/prop_catalog.json").models


# --- cars --------------------------------------------------------------------------------------------------------------------------------------------

func train(d: Dictionary) -> void:
	var t := int(d.track)
	if t > 100:
		for i in _line.tracks.size():
			if int(_line.tracks[i].id) == t:
				t = i
				break
	var dir := float(d.dir)
	var from := Vector2(d.from[0], d.from[1])
	var s: float = _line.on_track(t, _line._index_near(_line.tracks[t], from), from)[1]
	for c: Dictionary in d.cars:
		var half := float(_stock[c.model].coupled)
		s += dir * (half + float(c.get("gap", 0.0)))
		var a: Array = _line.at(t, s - dir * half * 0.72)
		var b: Array = _line.at(t, s + dir * half * 0.72)
		var pa := Vector3(a[0].x, a[2], a[0].y) - _o
		var pb := Vector3(b[0].x, b[2], b[0].y) - _o
		var z := (pa - pb).normalized()  # the front looks to where the train came from: the first car leads
		if bool(c.get("flip", false)):
			z = -z
		var x := Vector3.UP.cross(z).normalized()
		_car(c, Transform3D(Basis(x, z.cross(x), z), (pa + pb) * 0.5))
		s += dir * half


# A car off the rails: yaw / roll as given, its nose up or down as the ground is, let down until it touches and `sink` into the earth.
func stray(c: Dictionary) -> void:
	_car(c, _rest(c, _hull(str(c.model))))


func _hull(model: String) -> PackedVector3Array:
	var e: Dictionary = _stock[model]
	var out := PackedVector3Array()
	var w := 1.45
	var h := float(e.max[1]) - 0.15
	var l := float(e.length_m) * 0.5 - 0.6
	for z: float in [-l, -l * 0.5, 0.0, l * 0.5, l]:
		for p: Array in [[-0.9, 0.0], [0.9, 0.0], [-w, 1.0], [w, 1.0], [-w, h - 0.4], [w, h - 0.4], [-0.6, h], [0.6, h]]:
			if p[1] == 0.0 and absf(z) < l * 0.4:
				continue
			out.append(Vector3(p[0], p[1] if not model.begins_with("container") else maxf(p[1] - 0.9, 0.0), z))
	return out


func _rest(c: Dictionary, hull: PackedVector3Array) -> Transform3D:
	var p := Vector2(c.at[0], c.at[1])
	var turn := Basis(Vector3.UP, deg_to_rad(float(c.get("yaw", 0.0))))
	var f := turn * Vector3.BACK
	var l := 6.0
	var rise := (_top(p + Vector2(f.x, f.z) * l) - _top(p - Vector2(f.x, f.z) * l)) / (2.0 * l) if not hull.is_empty() else 0.0
	var b := turn * Basis(Vector3.RIGHT, -atan(rise) + deg_to_rad(float(c.get("pitch", 0.0)))) * Basis(Vector3.BACK, deg_to_rad(float(c.get("roll", 0.0))))
	var lift := -INF
	for q in hull:
		var v := b * q
		lift = maxf(lift, _top(p + Vector2(v.x, v.z)) - v.y)
	if hull.is_empty():
		lift = _top(p)
	return Transform3D(b, Vector3(p.x, lift - float(c.get("sink", 0.0)), p.y) - _o)


func _car(c: Dictionary, xf: Transform3D) -> void:
	cars += 1
	_by_id[str(c.get("id", "#%d" % cars))] = xf
	_show(str(c.model), xf, Vector4(float(c.get("seed", 0.5)), float(c.get("a", 2)) + 32.0 * float(c.get("b", 2)), float(c.get("wear", 0.6)), float(c.get("flags", 0))), 1.0)


func _show(model: String, xf: Transform3D, look: Vector4, scale: float) -> void:
	put(_k, model, xf, look, scale, _stock)


# One railway model in any landmark: drawn at three distances and solid (the two grain elevators use it for their hopper cars). xf: y = 0 is the top of the rail.
static func put(k: LandmarkKit, model: String, xf: Transform3D, look: Vector4, scale := 1.0, stock := {}) -> void:
	if stock.is_empty():
		stock = DataLoader.load_json("res://data/map/rail_stock.json")
	var near := NEAR_M
	var mid := MID_M
	var far := FAR_M
	var e: Dictionary = stock[model]
	var small := float(e.length_m) < 7.0
	var steps := [["near", 0.0, near], ["mid", near, mid], ["far", mid, far]]
	if small:
		steps = [["near", 0.0, near * 0.7], ["mid", near * 0.7, 130.0]]
	for s: Array in steps:
		var mi := MeshInstance3D.new()
		mi.name = "%s_%d_%s" % [model, k.root.get_child_count(), s[0]]
		mi.mesh = load("res://assets/rail/%s_%s.res" % [model, s[0]])
		mi.transform = xf.scaled_local(Vector3.ONE * scale)
		mi.set_instance_shader_parameter("look_own", look)
		mi.visibility_range_begin = s[1]
		mi.visibility_range_end = s[2]
		mi.set_meta("range_m", 0.0)
		if s[0] == "far" or (small and s[0] == "mid"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k.root.add_child(mi)
	_solid(k, e, xf, scale)


static func _solid(k: LandmarkKit, e: Dictionary, xf: Transform3D, scale: float) -> void:
	for b: Array in e.get("boxes", []):
		k._add_box(xf * Transform3D(Basis(), Vector3(b[0], b[1], b[2]) * scale), Vector3(b[3], b[4], b[5]) * scale)
	if e.has("cyl"):
		var c := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = float(e.cyl[3])
		cyl.height = float(e.cyl[4])
		c.shape = cyl
		c.transform = xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(e.cyl[0], e.cyl[1], e.cyl[2]))
		k.body.add_child(c)
	if e.has("heap"):  # a cone of 12 sides, as steep as it looks
		var pts := PackedVector3Array([xf * Vector3(0, float(e.heap[1]) * 0.93, 0) * 1.0])
		var r := float(e.heap[0]) * scale
		for i in 12:
			var a := TAU * i / 12.0
			pts.append(xf * (Vector3(cos(a) * r * float(e.heap[2]), -0.12, sin(a) * r)))
			pts.append(xf * (Vector3(cos(a) * r * 0.5 * float(e.heap[2]), float(e.heap[1]) * 0.42 * scale, sin(a) * r * 0.5)))
		pts[0] = xf * Vector3(0, float(e.heap[1]) * 0.95 * scale, 0)
		var c := CollisionShape3D.new()
		var hull := ConvexPolygonShape3D.new()
		hull.points = pts
		c.shape = hull
		k.body.add_child(c)


# --- the rest ----------------------------------------------------------------------------------------------------------------------------------------

# Where something is: {"car": id, "at": [x, y, z] in the car} or {"at": [x, z] | [x, y over the ground, z]} on the map; yaw in degrees more.
func place(d: Dictionary, yaw: float) -> Transform3D:
	var a: Array = d.at
	var turn := Basis(Vector3.UP, deg_to_rad(yaw + (float(d.get("yaw_deg", 0.0)) if d.has("car") else 0.0)))
	if d.has("car"):
		return (_by_id[d.car] as Transform3D) * Transform3D(turn, Vector3(a[0], a[1], a[2]))
	var p := Vector2(a[0], a[2] if a.size() > 2 else a[1])
	return Transform3D(turn, on_ground(p) + Vector3(0, float(a[1]) if a.size() > 2 else 0.0, 0))


func on_ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _top(p), p.y) - _o


func thing(d: Dictionary) -> void:
	var look := Vector4(float(d.get("seed", fposmod(float(d.at[0]) * 0.173 + float(d.at[-1]) * 0.31, 1.0))), 0.0, float(d.get("wear", 0.7)), float(d.get("flags", 0)))
	var xf: Transform3D
	if d.has("car"):
		xf = place(d, float(d.get("yaw", 0.0)))
	else:
		var hull := PackedVector3Array()
		if d.model in ["truck", "wheelset"]:
			for x: float in [-1.0, 1.0]:
				for z: float in ([-1.1, 1.1] if d.model == "truck" else [-0.05, 0.05]):
					for y: float in [0.02, 0.85]:
						hull.append(Vector3(x, y, z))
		xf = _rest(d, hull)
	if d.model == "ramp":
		_show("ramp", xf, look, 1.0)
		var a := xf * Vector3(1.38, 1.12, 0)
		var b := xf * Vector3(5.45, -0.80, 0)
		var z := xf.basis.z.normalized()
		var x := (b - a).normalized()
		_k._add_box(Transform3D(Basis(x, z.cross(x), z), (a + b) * 0.5 - z.cross(x) * 0.06), Vector3(a.distance_to(b), 0.12, 2.0))
		return
	_show(str(d.model), xf, look, float(d.get("scale", 1.0)))


# The black ground round a fire.
func scorch(s: Array) -> void:
	var g := Decal.new()
	g.name = "Scorch_%d" % _k.root.get_child_count()
	g.texture_albedo = load("res://assets/textures/decals/scorch.png")
	g.size = Vector3(s[2], 5.0, s[2])
	g.position = on_ground(Vector2(s[0], s[1]))
	g.rotation.y = float(s[0])
	g.modulate = Color(0.55, 0.52, 0.5)
	g.albedo_mix = 0.92
	g.upper_fade = 0.2
	g.lower_fade = 0.2
	g.distance_fade_enabled = true
	g.distance_fade_begin = 110.0
	g.distance_fade_length = 30.0
	_k.root.add_child(g)


# {"car", "at": [x, z] of the rungs, "out": [x, z] the climber's side, "top": height of the roof, "in": metres in from the rungs where he stands then, "slide": metres to the rungs' right}
func ladder(d: Dictionary) -> void:
	var car: Transform3D = _by_id[d.car]
	var out := Vector3(d.out[0], 0, d.out[1])
	var foot := car * Vector3(d.at[0], 0, d.at[1])
	var g := on_ground(Vector2(foot.x + _o.x + (car.basis * out).x * 0.5, foot.z + _o.z + (car.basis * out).z * 0.5))
	var l := Ladder.new()
	l.name = "Ladder_%s_%d" % [d.car, _k.root.get_child_count()]
	var z := (car.basis * out).normalized()
	z = Vector3(z.x, 0, z.z).normalized()
	l.transform = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(foot.x, g.y, foot.z))
	l.height = (car * Vector3(d.at[0], float(d.top), d.at[1])).y - g.y
	l.top_exit = Vector3(float(d.get("slide", 0.0)), 0, -float(d["in"]))
	l.bottom_exit = Vector3(0, 0, 0.9)
	_k.root.add_child(l)


# The four corner steps of an engine, up to its walkways.
func engine_steps(id: String) -> void:
	for s: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			ladder({"car": id, "at": [s * 1.52, e * 10.38], "out": [s, 0], "top": 1.62, "in": 0.42})


# [catalog id, car id or "", [x, y, z] in the car | [x, z] on the map, yaw degrees]
func prop(ps: PropStream, p: Array) -> void:
	var m: Dictionary = _catalog.get(p[0], {})
	if m.is_empty():
		push_warning("trains: no prop '%s'" % p[0])
		return
	var xf := place({"car": p[1], "at": p[2]} if p[1] != "" else {"at": p[2]}, float(p[3]))
	var c: Array = m.centre
	ps.add(str(m.path), xf * Transform3D(Basis().scaled(Vector3.ONE * float(m.get("base", 1.0))), -Vector3(c[0], c[1], c[2])), true, 45.0)
	var s := Vector3(m.size[0], m.size[1], m.size[2]) * float(m.get("base", 1.0))
	if minf(s.x, s.z) > 0.25 and s.y > 0.3:
		_k._add_box(xf * Transform3D(Basis(), Vector3(0, s.y * 0.5, 0)), s * 0.92)


# Height of what lies at p on the map: the ground as the cells draw it (4 m squares), or the ballast.
func _top(p: Vector2) -> float:
	var g := Vector2(floorf(p.x / 4.0), floorf(p.y / 4.0)) * 4.0
	var u := (p - g) / 4.0
	var h := []
	for o: Vector2 in [Vector2.ZERO, Vector2(4, 0), Vector2(4, 4), Vector2(0, 4)]:
		h.append(_line.ground(g.x + o.x, g.y + o.y, _line.raw.call(g.x + o.x, g.y + o.y)))
	var y: float = h[0] + (h[1] - h[0]) * u.x + (h[2] - h[1]) * u.y if u.x > u.y else h[0] + (h[3] - h[0]) * u.y + (h[2] - h[3]) * u.x
	var n: Array = _line.nearest(p.x, p.y, 3.4, false)
	if not n.is_empty() and _line.bridge_at(p.x, p.y).is_empty():
		y = maxf(y, float(n[4]) - 0.18 - maxf(float(n[3]) - 1.85, 0.0) * 0.49)
	return y
