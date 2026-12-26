# PlantMesh — builds small ground plants for the map importer (D-098): tall prairie grass tufts, wildflower clumps
# and cattail reeds for pond edges; "leaves" (D-129) = a little drift of fallen leaves lying flat on the ground. Vertex coloured, double-sided (the shared tree material), origin at the base,
# height 1 (scaled per instance). Blades are thin bent triangles; flower heads and cattail heads are tiny octahedra.
# D-160: "twigs" (a few thin sticks lying on the ground), "rocks" (lumpy stones half sunk), "branch" (a fallen limb with
# side twigs, ~1 m long, scaled up per instance), "corn" / "soy" (one row_m length of a crop row along +Z, built in
# metres: corn stalks with arching leaves and a tassel, soybean bushes), "crop_far" (the same row as two crossed
# strips - the cheap far version).
# Deterministic from the RandomNumberGenerator passed in. Depends on: nothing.
class_name PlantMesh
extends RefCounted


# kind: "grass" | "flowers" | "reeds" | "leaves" | "twigs" | "rocks" | "branch" | "corn" | "soy" | "crop_far". p: the plant's vegetation.json entry (colors, head_colors, blades).
# D-219: every kind PlantCards knows is built from the plant atlas there (variant); the drawn shapes below are the old look.
static func build(rng: RandomNumberGenerator, kind: String, p: Dictionary, variant := 0) -> ArrayMesh:
	if kind in PlantCards.KINDS and not bool(p.get("old_look", false)):
		return PlantCards.build(rng, kind, p, variant)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: Array = p.colors
	var col := _c(cols[rng.randi_range(0, cols.size() - 1)])
	var blades: Array = p.get("blades", [10, 16])
	var n := rng.randi_range(int(blades[0]), int(blades[1]))
	match kind:
		"grass":
			for i in n:
				_blade(st, rng, rng.randf_range(0.6, 1.0), 0.035, rng.randf_range(0.15, 0.35), col * rng.randf_range(0.85, 1.15))
		"reeds":
			var head := _c(p.head_color)
			for i in n:
				var h := rng.randf_range(0.6, 1.0)
				var tip := _blade(st, rng, h, 0.025, rng.randf_range(0.03, 0.12), col * rng.randf_range(0.85, 1.1))
				if i % 3 == 0:  # a cattail on every third stalk
					_head(st, tip + Vector3(0, -0.08, 0), Vector3(0.025, 0.08, 0.025), head)
		"flowers":
			var heads: Array = p.head_colors
			var hc := _c(heads[rng.randi_range(0, heads.size() - 1)])
			for i in n:
				var tip := _blade(st, rng, rng.randf_range(0.55, 1.0), 0.02, rng.randf_range(0.05, 0.15), col)
				var s := rng.randf_range(0.05, 0.08)
				_head(st, tip, Vector3(s, s * 0.6, s), hc * rng.randf_range(0.9, 1.1))
		"leaves":
			for i in n:
				_leaf(st, rng, _c(cols[rng.randi_range(0, cols.size() - 1)]) * rng.randf_range(0.8, 1.15), i)
			return st.commit()  # normals set per leaf (straight up): generated ones came out facing down = lit grey
		"twigs":
			for i in n:
				var a := rng.randf() * TAU
				var at := Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * 0.4
				var d := Vector3(cos(a + rng.randf_range(1.0, 2.2)), rng.randf_range(0.0, 0.08), sin(a + rng.randf_range(1.0, 2.2)))
				_stick(st, at + Vector3.UP * 0.015, at + d.normalized() * rng.randf_range(0.15, 0.45) + Vector3.UP * 0.015,
					rng.randf_range(0.006, 0.014), col * rng.randf_range(0.8, 1.15))
		"branch":
			var tip := Vector3(0, 0.06, 1.0)
			_stick(st, Vector3(0, 0.05, 0), tip, 0.045, col)
			for i in n:
				var t := rng.randf_range(0.15, 0.9)
				var from := Vector3(0, 0.05, 0).lerp(tip, t)
				var side := 1.0 if i % 2 == 0 else -1.0
				var to := from + Vector3(side * rng.randf_range(0.12, 0.35), rng.randf_range(0.0, 0.25), rng.randf_range(0.05, 0.3))
				_stick(st, from, to, 0.016, col * rng.randf_range(0.85, 1.1))
		"rocks":
			for i in n:
				var a := rng.randf() * TAU
				var c := Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * 0.5 if i > 0 else Vector3.ZERO
				var s := rng.randf_range(0.05, 0.16) * (1.8 if i == 0 else 1.0)
				_head(st, c, Vector3(s * rng.randf_range(0.9, 1.4), s * rng.randf_range(0.4, 0.7), s * rng.randf_range(0.8, 1.2)),
					col * rng.randf_range(0.8, 1.15))
		"corn", "soy":
			var row := float(p.row_m)
			var z := rng.randf_range(0.0, 0.3)
			while z < row:
				var c := col * rng.randf_range(0.8, 1.12)
				var at := Vector3(rng.randf_range(-0.06, 0.06), 0, z)
				if kind == "corn":
					var h := rng.randf_range(float(p.plant_h_m[0]), float(p.plant_h_m[1]))
					var top := at + Vector3(rng.randf_range(-0.1, 0.1), h, rng.randf_range(-0.1, 0.1))
					_stick(st, at, top, 0.022, c * 0.9)
					for k in 4:  # leaves arching out and down, alternate sides
						var from := at.lerp(top, 0.3 + k * 0.14)
						var dir := Vector3(1.0 if k % 2 == 0 else -1.0, 0, rng.randf_range(-0.6, 0.6)).normalized()
						var leaf_c := c * rng.randf_range(0.85, 1.1)
						var mid := from + dir * 0.35 + Vector3.UP * 0.15
						var end := from + dir * 0.7 - Vector3.UP * 0.12
						var w := dir.cross(Vector3.UP).normalized() * 0.045
						for v: Vector3 in [from - w, from + w, mid + w, from - w, mid + w, mid - w, mid - w, mid + w, end]:
							st.set_color(leaf_c)
							st.add_vertex(v)
					_head(st, top + Vector3.UP * 0.08, Vector3(0.03, 0.12, 0.03), _c(p.head_color))  # tassel
					z += rng.randf_range(float(p.spacing_m[0]), float(p.spacing_m[1]))
				else:
					var h := rng.randf_range(float(p.plant_h_m[0]), float(p.plant_h_m[1]))
					for k in 7:  # a bushy clump of leaves on short stems
						var dir := Vector3(cos(k * 0.9 + z), 0, sin(k * 0.9 + z))
						var leaf := at + dir * rng.randf_range(0.05, 0.22) + Vector3.UP * h * rng.randf_range(0.45, 1.0)
						_stick(st, at, leaf, 0.008, c * 0.8)
						_head(st, leaf, Vector3(0.07, 0.02, 0.07), c * rng.randf_range(0.9, 1.1))
					z += rng.randf_range(float(p.spacing_m[0]), float(p.spacing_m[1]))
		"crop_far":  # two crossed strips along the row, darker at the foot
			var row := float(p.row_m)
			var h := float(p.plant_h_m[1])
			for sgn: float in [1.0, -1.0]:
				var pts := [Vector3(-0.3 * sgn, 0, 0), Vector3(-0.3 * sgn, 0, row), Vector3(0.3 * sgn, h, row),
					Vector3(-0.3 * sgn, 0, 0), Vector3(0.3 * sgn, h, row), Vector3(0.3 * sgn, h, 0)]
				for v: Vector3 in pts:
					st.set_color(col * (0.7 if v.y < 0.01 else 1.0))
					st.add_vertex(v)
	st.generate_normals()
	return st.commit()


# A thin square stick from a to b, radius r (twigs, branches, corn stalks).
static func _stick(st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized() * r
	var up := side.cross(along).normalized() * r
	var cs := [side + up, -side + up, -side - up, side - up]
	for i in 4:
		var c0: Vector3 = cs[i]
		var c1: Vector3 = cs[(i + 1) % 4]
		for v: Vector3 in [a + c0, a + c1, b + c1, a + c0, b + c1, b + c0]:
			st.set_color(col)
			st.add_vertex(v)


# One fallen leaf: a pointed oval of 6 triangles, length 4-9 cm, lying within 0.45 m of the origin, slightly curled,
# each one a hair higher than the last so a drift never z-fights.
static func _leaf(st: SurfaceTool, rng: RandomNumberGenerator, col: Color, i: int) -> void:
	var r := sqrt(rng.randf()) * 0.45
	var a := rng.randf() * TAU
	var c := Vector3(cos(a) * r, 0.004 + i * 0.0015, sin(a) * r)
	var yaw := rng.randf() * TAU
	var fwd := Vector3(cos(yaw), 0, sin(yaw))
	var side := Vector3(-fwd.z, 0, fwd.x)
	var ln := rng.randf_range(0.04, 0.09) * 0.5
	var w := ln * rng.randf_range(0.45, 0.7)
	var curl := Vector3(0, rng.randf_range(0.0, 0.012), 0)
	var pts := [c + fwd * ln + curl, c + fwd * ln * 0.3 + side * w, c - fwd * ln * 0.4 + side * w * 0.8,
		c - fwd * ln + curl * 0.5, c - fwd * ln * 0.4 - side * w * 0.8, c + fwd * ln * 0.3 - side * w]
	for k in 6:
		for v: Vector3 in [c, pts[(k + 1) % 6], pts[k]]:
			st.set_color(col)
			st.set_normal(Vector3.UP)
			st.add_vertex(v)


# One blade / stalk from a random spot near the base, leaning out by `bend` at the tip. Returns the tip.
static func _blade(st: SurfaceTool, rng: RandomNumberGenerator, h: float, w: float, bend: float, col: Color) -> Vector3:
	var a := rng.randf() * TAU
	var base := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.0, 0.18)
	var out := Vector3(cos(a + rng.randf_range(-0.5, 0.5)), 0, sin(a + rng.randf_range(-0.5, 0.5)))
	var mid := base + Vector3(0, h * 0.55, 0) + out * bend * 0.35
	var tip := base + Vector3(0, h, 0) + out * bend
	var side := out.cross(Vector3.UP).normalized() * w
	var dark := col * 0.75
	for q: Array in [[base - side, dark], [base + side, dark], [mid + side * 0.6, col], [base - side, dark], [mid + side * 0.6, col],
			[mid - side * 0.6, col], [mid - side * 0.6, col], [mid + side * 0.6, col], [tip, col * 1.1]]:
		st.set_color(q[1])
		st.add_vertex(q[0])
	return tip


# Small octahedron (flower head / cattail), half-sizes s.
static func _head(st: SurfaceTool, c: Vector3, s: Vector3, col: Color) -> void:
	var p := [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]
	for f: Array in [[0, 4, 3], [0, 3, 5], [0, 5, 2], [0, 2, 4], [1, 3, 4], [1, 5, 3], [1, 2, 5], [1, 4, 2]]:
		for k: int in f:
			st.set_color(col)
			st.add_vertex(c + (p[k] as Vector3) * s)


static func _c(a: Array) -> Color:
	return Color(float(a[0]), float(a[1]), float(a[2]))
