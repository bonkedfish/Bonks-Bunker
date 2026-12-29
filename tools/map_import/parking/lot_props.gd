# LotProps - D-227 the things on a car park as meshes for the cell build: light masts (standing, leaning, fallen), concrete wheel stops, cart returns, shopping carts, signs. Vertex colours
# under the street furniture's one material (street_furniture.tres), so they cost no new shader. Front of a sign = +z, a pen opens to -z. Registered as kinds of VegetationBuilder ("clutter").
# Offline only. Depends on: data/art/parking.json (sign texts, mast height), assets/fonts.
extends RefCounted

const STEEL := Color(0.34, 0.35, 0.36)
const RUST := Color(0.33, 0.19, 0.10)
const CONCRETE := Color(0.31, 0.295, 0.26)   # (the material takes these as linear light: lighter than they read)
const FONT := "res://assets/fonts/oswald.ttf"

var st := SurfaceTool.new()
var xf := Transform3D.IDENTITY
var rng := RandomNumberGenerator.new()


static func make(clutter: VegetationBuilder, tune: Dictionary) -> void:
	var dir := str(clutter.data.out_dir)
	var mat := load(dir + "/street_furniture.tres") as Material
	var h := float(tune.lamp.height_m)
	_kind(clutter, dir, mat, "lot_lamp", [_new(1)._mast(h, 0.6), _new(2)._mast(h, 1.4)], 420.0, {"collide_radius": 0.17})
	_kind(clutter, dir, mat, "lot_lamp_leaning", [_new(3)._mast(h, 7.0)], 420.0, {"collide_radius": 0.2})
	_kind(clutter, dir, mat, "lot_lamp_down", [_new(4)._mast_down(h)], 200.0, {"collide_box": [0.45, 0.4, h]})
	_kind(clutter, dir, mat, "wheel_stop", [_new(5)._stop(false), _new(6)._stop(true)], 90.0, {})
	_kind(clutter, dir, mat, "lot_corral", [_new(8)._corral()], 170.0, {})
	_kind(clutter, dir, mat, "lot_cart", [_new(9)._cart(false), _new(10)._cart(false)], 75.0, {"collide_box": [0.55, 0.9, 0.9]})
	_kind(clutter, dir, mat, "lot_cart_down", [_new(11)._cart(true)], 75.0, {"collide_box": [0.9, 0.5, 0.9]})
	for id: String in tune.signs:
		_kind(clutter, dir, mat, "lot_sign_" + id, [_new(id.hash())._sign(id, str(tune.signs[id]))], 110.0, {"collide_radius": 0.05})


static func _kind(clutter: VegetationBuilder, dir: String, mat: Material, id: String, meshes: Array, seen: float, solid: Dictionary) -> void:
	for i in meshes.size():
		(meshes[i] as ArrayMesh).surface_set_material(0, mat)
		ResourceSaver.save(meshes[i], "%s/%s_%d.res" % [dir, id, i], ResourceSaver.FLAG_CHANGE_PATH)
	clutter.kinds[id] = {"meshes": meshes, "visible_m": seen, "shadows": id != "wheel_stop", "collide_radius": float(solid.get("collide_radius", 0.0)),
		"collide_box": solid.get("collide_box", []), "collide": ""}


static func _new(seed_: int) -> RefCounted:
	var p: RefCounted = load("res://tools/map_import/parking/lot_props.gd").new()
	p.rng.seed = seed_ + 2270
	p.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return p


func _done() -> ArrayMesh:
	st.index()
	return st.commit()


# --- pen
func _tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, col: Color) -> void:
	var flip := (b - a).cross(c - a).dot(na + nb + nc) > 0.0
	for v: Array in ([[a, na], [c, nc], [b, nb]] if flip else [[a, na], [b, nb], [c, nc]]):
		st.set_color(col)
		st.set_normal((xf.basis * (v[1] as Vector3)).normalized())
		st.add_vertex(xf * (v[0] as Vector3))


# A tube from a to b; r0, r1 its radii; n sides; rusty towards `rust` 0..1.
func _tube(a: Vector3, b: Vector3, r0: float, r1: float, n: int, col: Color, caps := false) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK).normalized()
	var z := x.cross(y)
	for i in n:
		var u := x * cos(TAU * i / n) + z * sin(TAU * i / n)
		var v := x * cos(TAU * (i + 1) / n) + z * sin(TAU * (i + 1) / n)
		_tri(a + u * r0, a + v * r0, b + v * r1, u, v, v, col)
		_tri(a + u * r0, b + v * r1, b + u * r1, u, v, u, col)
		if caps:
			_tri(b, b + u * r1, b + v * r1, y, y, y, col)
			_tri(a, a + u * r0, a + v * r0, -y, -y, -y, col)


func _box(c: Vector3, s: Vector3, col: Color) -> void:
	for ax in 3:
		for sg: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[ax] = sg
			var u := Vector3.ZERO
			u[(ax + 1) % 3] = s[(ax + 1) % 3] * 0.5
			var v := Vector3.ZERO
			v[(ax + 2) % 3] = s[(ax + 2) % 3] * 0.5
			var m := c + n * s[ax] * 0.5
			_tri(m - u - v, m + u - v, m + u + v, n, n, n, col)
			_tri(m - u - v, m + u + v, m - u + v, n, n, n, col)


func _worn(c: Color, w: float) -> Color:
	return c.darkened(rng.randf_range(0.0, 0.22)).lerp(RUST, w * rng.randf_range(0.4, 1.0))


# --- things
func _mast(h: float, lean: float) -> ArrayMesh:
	_tube(Vector3(0, -0.4, 0), Vector3(0, 0.72, 0), 0.29, 0.27, 12, CONCRETE.darkened(0.08), true)   # the footing a bumper cannot knock over
	_tube(Vector3(0, 0.30, 0), Vector3(0, 0.44, 0), 0.292, 0.289, 12, Color(0.50, 0.40, 0.12))       # what is left of the yellow
	for i in 4:
		_tube(Vector3(0.14, 0.7, 0.14).rotated(Vector3.UP, i * PI / 2), Vector3(0.14, 0.82, 0.14).rotated(Vector3.UP, i * PI / 2), 0.016, 0.016, 5, RUST, true)
	xf = Transform3D(Basis(Vector3(1, 0, 0.4).normalized(), deg_to_rad(lean)), Vector3(0, 0.74, 0))
	_top(h - 0.74, lean > 5.0)
	xf = Transform3D.IDENTITY
	return _done()


func _top(h: float, broken: bool) -> void:
	_box(Vector3(0, 0.015, 0), Vector3(0.38, 0.03, 0.38), _worn(STEEL, 0.6))
	var steps := 5
	for i in steps:  # rust climbs up from the foot
		_tube(Vector3(0, h * i / steps, 0), Vector3(0, h * (i + 1) / steps, 0), lerpf(0.085, 0.05, float(i) / steps), lerpf(0.085, 0.05, float(i + 1) / steps), 9,
			Color(0.24, 0.20, 0.16).lerp(RUST, 0.55 if i == 0 else 0.12 * i))
	_box(Vector3(0, 0.55, 0.075), Vector3(0.09, 0.2, 0.02), _worn(STEEL, 0.4))
	for s: float in [-1.0, 1.0]:
		if broken and s > 0.0:
			_tube(Vector3(0, h - 0.1, 0), Vector3(0.45, h - 0.35, 0), 0.03, 0.028, 6, _worn(STEEL, 0.6))
			continue
		_tube(Vector3(0, h - 0.12, 0), Vector3(s * 0.62, h + 0.02, 0), 0.032, 0.028, 6, _worn(STEEL, 0.4))
		_box(Vector3(s * 0.92, h + 0.02, 0), Vector3(0.66, 0.14, 0.36), Color(0.20, 0.17, 0.14).lerp(RUST, 0.2))
		_box(Vector3(s * 0.94, h - 0.055, 0), Vector3(0.52, 0.02, 0.28), Color(0.62, 0.60, 0.50))


func _mast_down(h: float) -> ArrayMesh:  # lying along z, its footing torn half out
	xf = Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.05, -h * 0.5 - 0.2))
	_tube(Vector3(0, -0.4, 0), Vector3(0, 0.5, 0), 0.29, 0.27, 12, CONCRETE.darkened(0.12), true)
	xf = Transform3D(Basis(Vector3.RIGHT, PI / 2 - 0.02) * Basis(Vector3.UP, 0.4), Vector3(0, 0.12, -h * 0.5 + 0.35))
	_top(h - 0.74, true)
	xf = Transform3D.IDENTITY
	return _done()


func _stop(broken: bool) -> ArrayMesh:
	var L := 1.75
	var cols := [CONCRETE, CONCRETE.darkened(0.12), CONCRETE.lightened(0.05)]
	var parts := [[-L * 0.5, L * 0.5]] if not broken else [[-L * 0.5, 0.12], [0.2, L * 0.5]]
	for p: Array in parts:
		var c: Color = _worn(cols[rng.randi() % 3], 0.05)
		if broken and p[0] > 0.0:
			xf = Transform3D(Basis(Vector3.UP, 0.13), Vector3(0, -0.01, 0.05))
		var a := float(p[0])
		var b := float(p[1])
		var prof := [Vector2(-0.085, -0.03), Vector2(-0.07, 0.10), Vector2(-0.045, 0.125), Vector2(0.045, 0.125), Vector2(0.07, 0.10), Vector2(0.085, -0.03)]
		for i in 5:
			var u := Vector3(a, prof[i].y, prof[i].x)
			var v := Vector3(a, prof[i + 1].y, prof[i + 1].x)
			var pieces := maxi(1, roundi((b - a) / 0.22))
			var n := Vector3(0, prof[i + 1].x - prof[i].x, -(prof[i + 1].y - prof[i].y)).normalized()
			n = n if n.dot(Vector3(0, 0.03, (prof[i].x + prof[i + 1].x))) > 0.0 else -n
			var cc := c if i != 2 else c.lightened(0.06)
			for j in pieces:   # stained, scraped and chipped along its length
				var x0 := Vector3((b - a) * j / pieces, 0, 0)
				var x1 := Vector3((b - a) * (j + 1) / pieces, 0, 0)
				var stain := cc.darkened(0.42 * absf(sin(j * 2.3 + i * 0.9 + a * 5.0)) * (1.0 if i != 2 else 0.6)).lerp(Color(0.10, 0.09, 0.07), 0.35 if i == 0 or i == 4 else 0.0)
				var chip := Vector3(0, -0.018, 0) if i == 2 and (j * 7 + int(a * 10.0)) % 5 == 0 else Vector3.ZERO
				_tri(u + x0, v + x0, v + x1 + chip, n, n, n, stain)
				_tri(u + x0, v + x1 + chip, u + x1, n, n, n, stain)
		for e: Array in [[a, -1.0], [b, 1.0]]:
			for i in range(1, 5):
				var q := func(k: int) -> Vector3: return Vector3(e[0], prof[k].y, prof[k].x)
				_tri(q.call(0), q.call(i), q.call(i + 1), Vector3(e[1], 0, 0), Vector3(e[1], 0, 0), Vector3(e[1], 0, 0), c.darkened(0.2))
	xf = Transform3D.IDENTITY
	for x: float in [-0.6, 0.6]:
		_tube(Vector3(x, 0.10, 0), Vector3(x, 0.135, 0), 0.014, 0.014, 5, RUST, true)
	return _done()


# A cart return: 2.4 x 4.5 m of tube, open to -z, with its board at the head.
func _corral() -> ArrayMesh:
	var c := Color(0.25, 0.25, 0.24)
	for s: float in [-1.0, 1.0]:
		for y: float in [0.42, 0.72, 1.02]:
			_tube(Vector3(s * 1.2, y, -2.25), Vector3(s * (1.2 if y != 0.72 or s < 0 else 1.32), y - (0.1 if y == 0.72 and s > 0 else 0.0), 0.0), 0.024, 0.024, 6, _worn(c, 0.5))
			_tube(Vector3(s * (1.2 if y != 0.72 or s < 0 else 1.32), y - (0.1 if y == 0.72 and s > 0 else 0.0), 0.0), Vector3(s * 1.2, y, 2.25), 0.024, 0.024, 6, _worn(c, 0.4))
		for z: float in [-2.25, -0.75, 0.75, 2.25]:
			_tube(Vector3(s * 1.2, 0, z), Vector3(s * 1.2, 1.05, z), 0.03, 0.03, 6, _worn(c, 0.6), true)
			_box(Vector3(s * 1.2, 0.01, z), Vector3(0.16, 0.02, 0.16), _worn(c, 0.8))
	for y: float in [0.42, 0.72, 1.02]:
		_tube(Vector3(-1.2, y, 2.25), Vector3(1.2, y, 2.25), 0.024, 0.024, 6, _worn(c, 0.4))
	for s: float in [-0.5, 0.5]:
		_tube(Vector3(s, 0, 2.25), Vector3(s, 2.35, 2.25), 0.026, 0.026, 6, _worn(c, 0.4), true)
	_box(Vector3(0, 2.05, 2.25), Vector3(1.3, 0.5, 0.025), Color(0.28, 0.07, 0.05))
	_words("CART RETURN", Vector3(0, 2.05, 2.232), 0.17, Color(0.74, 0.70, 0.60), PI)
	return _done()


func _cart(down: bool) -> ArrayMesh:
	xf = Transform3D(Basis(Vector3.BACK, 1.5) if down else Basis.IDENTITY, Vector3(0.0, 0.28 if down else 0.0, 0))
	var c := Color(0.24, 0.24, 0.235)
	var t := 0.0045
	# basket: narrower and lower in front (+z)
	var top := [Vector3(-0.27, 0.98, -0.42), Vector3(0.27, 0.98, -0.42), Vector3(0.21, 0.88, 0.44), Vector3(-0.21, 0.88, 0.44)]
	var low := [Vector3(-0.23, 0.56, -0.36), Vector3(0.23, 0.56, -0.36), Vector3(0.17, 0.60, 0.38), Vector3(-0.17, 0.60, 0.38)]
	for i in 4:
		var j := (i + 1) % 4
		_tube(top[i], top[j], 0.009, 0.009, 5, _worn(c, 0.3))
		_tube(low[i], low[j], 0.006, 0.006, 4, _worn(c, 0.4))
		var n := 11 if i % 2 == 1 else 7
		for k in n + 1:
			_tube((top[i] as Vector3).lerp(top[j], float(k) / n), (low[i] as Vector3).lerp(low[j], float(k) / n), t, t, 3, _worn(c, 0.35))
		_tube((top[i] as Vector3).lerp(low[i], 0.45), (top[j] as Vector3).lerp(low[j], 0.45), t, t, 3, _worn(c, 0.35))
	for k in 8:
		_tube((low[0] as Vector3).lerp(low[1], k / 7.0), (low[3] as Vector3).lerp(low[2], k / 7.0), t, t, 3, _worn(c, 0.35))
	# handle, frame, wheels
	_tube(Vector3(-0.27, 1.03, -0.52), Vector3(0.27, 1.03, -0.52), 0.016, 0.016, 7, Color(0.26, 0.05, 0.04), true)
	for s: float in [-1.0, 1.0]:
		_tube(Vector3(s * 0.27, 1.03, -0.52), Vector3(s * 0.27, 0.98, -0.42), 0.01, 0.01, 5, _worn(c, 0.3))
		_tube(Vector3(s * 0.25, 0.98, -0.42), Vector3(s * 0.25, 0.18, -0.40), 0.012, 0.012, 5, _worn(c, 0.5))
		_tube(Vector3(s * 0.25, 0.18, -0.40), Vector3(s * 0.19, 0.16, 0.40), 0.012, 0.012, 5, _worn(c, 0.6))
		_tube(Vector3(s * 0.18, 0.56, 0.05), Vector3(s * 0.24, 0.17, -0.25), 0.01, 0.01, 5, _worn(c, 0.5))
		for z: float in [-0.38, 0.36]:
			var x := s * (0.25 if z < 0.0 else 0.19)
			_tube(Vector3(x, 0.17, z), Vector3(x, 0.08, z), 0.012, 0.012, 5, _worn(c, 0.7))
			_tube(Vector3(x - 0.014, 0.062, z), Vector3(x + 0.014, 0.062, z), 0.06, 0.06, 9, Color(0.10, 0.10, 0.10), true)
	for k in 5:
		_tube(Vector3(-0.23 + k * 0.115, 0.18, -0.38), Vector3(-0.18 + k * 0.09, 0.165, 0.38), t, t, 3, _worn(c, 0.6))
	xf = Transform3D.IDENTITY
	return _done()


func _sign(id: String, words: String) -> ArrayMesh:
	var lean := rng.randf_range(1.0, 5.0)
	xf = Transform3D(Basis(Vector3(1, 0, rng.randf_range(-1, 1)).normalized(), deg_to_rad(lean)), Vector3.ZERO)
	_box(Vector3(0, 1.0, -0.012), Vector3(0.045, 2.5, 0.024), _worn(Color(0.36, 0.38, 0.36), 0.35))
	var blue := id == "blue"
	var face := Color(0.10, 0.20, 0.40) if blue else Color(0.50, 0.48, 0.42)
	var ink := Color(0.72, 0.72, 0.68) if blue else (Color(0.46, 0.10, 0.08) if id != "customers" and id != "hour" else Color(0.10, 0.24, 0.14))
	var h := 0.58
	_box(Vector3(0, 1.92, 0.006), Vector3(0.44, h, 0.008), face.darkened(0.12))
	_box(Vector3(0, 1.92, 0.011), Vector3(0.41, h - 0.03, 0.002), ink)
	_box(Vector3(0, 1.92, 0.0125), Vector3(0.39, h - 0.05, 0.002), face)
	for y: float in [1.70, 2.14]:
		_tube(Vector3(0, y, 0.012), Vector3(0, y, 0.022), 0.012, 0.012, 6, RUST, true)
	var rows := words.split("\n")
	for i in rows.size():
		_words(rows[i], Vector3(0, 1.92 + (0.5 * (rows.size() - 1) - i) * 0.145, 0.0145), 0.105, ink, 0.0, 0.34)
	for i in 5:  # rust runs from the bolts and edges
		var x := rng.randf_range(-0.19, 0.19)
		var y := rng.randf_range(1.68, 2.18)
		_box(Vector3(x, y, 0.0138), Vector3(rng.randf_range(0.008, 0.05), rng.randf_range(0.03, 0.12), 0.001), RUST.lerp(face, 0.35))
	xf = Transform3D.IDENTITY
	return _done()


# Flat letters, h high, their middle at `at`, turned round the vertical by yaw; at most `most` wide.
func _words(text: String, at: Vector3, h: float, col: Color, yaw := 0.0, most := 9.0) -> void:
	var tm := TextMesh.new()
	tm.font = load(FONT)
	tm.font_size = 48
	tm.pixel_size = h / 48.0 * 1.2
	tm.depth = 0.0
	tm.text = text
	var arr := tm.get_mesh_arrays()
	if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null:
		return
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var w := tm.get_aabb().size.x
	var s := minf(1.0, most / maxf(w, 0.01))
	var t := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(s, s, s)), at)
	var n := Basis(Vector3.UP, yaw) * Vector3.BACK
	for i in range(0, ix.size() - 2, 3):
		_tri(t * v[ix[i]], t * v[ix[i + 1]], t * v[ix[i + 2]], n, n, n, col)
