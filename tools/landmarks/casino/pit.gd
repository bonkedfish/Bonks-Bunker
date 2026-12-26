# CasinoPit - D-216 the table pit: a stained-glass light box (the prairie at sunset, lopers running) hung low over the three tables, brass lamps, the
# pit boss's desk, ropes that close the pit, chandeliers made of wagon wheels in the rest of the hall, ceiling fans (own nodes: casino_room turns
# them). Depends on: CasinoRoomMesh, SignMaker.
extends RefCounted

const Shell := preload("res://tools/landmarks/casino/shell.gd")
const Small := preload("res://tools/landmarks/casino/small.gd")


static func build(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary, _props: PropStream) -> void:
	var fy := float(d.floor_y)
	var top := float(d.ceiling)
	var x := 4.9
	var z0 := 3.9
	var z1 := 11.7
	var y0 := 3.02
	var y1 := 3.94
	# The light box: four long glass faces, gold rails, bulbs along the lower edge.
	var c := [Vector2(-x, z0), Vector2(x, z0), Vector2(x, z1), Vector2(-x, z1)]
	for i in 4:
		var a: Vector2 = c[i]
		var b: Vector2 = c[(i + 1) % 4]
		var d3 := Vector3(b.x - a.x, 0, b.y - a.y)
		var L := d3.length()
		var n := d3.normalized().cross(Vector3.UP) * 1.0   # outward
		var keep := r.frame
		r.frame = Transform3D(Basis(-d3.normalized(), Vector3.UP, -n if n.dot(Vector3((a.x + b.x) * 0.5, 0, (a.y + b.y) * 0.5 - 7.8)) < 0.0 else n), Vector3(b.x, 0, b.y))
		var rep := 3 if L > 9.0 else 2
		for j in rep:
			var xa := L * j / rep
			var xb := L * (j + 1) / rep
			r.quad(Vector3(xa + 0.05, y0, 0.0), Vector3(xb - 0.05, y0, 0.0), Vector3(xb - 0.05, y1, 0.0), Vector3(xa + 0.05, y1, 0.0), "stained", Rect2(0.0, 0.02, 1.0, 0.96))
			r.quad(Vector3(xb - 0.05, y0, -0.16), Vector3(xa + 0.05, y0, -0.16), Vector3(xa + 0.05, y1, -0.16), Vector3(xb - 0.05, y1, -0.16), "stained", Rect2(0.0, 0.02, 1.0, 0.96))
			r.box(Vector3(xa - 0.05, y0 - 0.06, -0.2), Vector3(xa + 0.05, y1 + 0.06, 0.04), "gold_leaf")
		r.box(Vector3(-0.04, y0 - 0.12, -0.24), Vector3(L + 0.04, y0, 0.08), "gold_leaf")
		r.box(Vector3(-0.04, y1, -0.24), Vector3(L + 0.04, y1 + 0.10, 0.08), "gold_leaf")
		r.box(Vector3(-0.04, y0 - 0.20, -0.18), Vector3(L + 0.04, y0 - 0.12, 0.02), "walnut")
		r.bulbs(r.line(Vector3(0.1, y0 - 0.06, 0.10), Vector3(L - 0.1, y0 - 0.06, 0.10), 0.16), 0.030, 1.0)
		r.bulbs(r.line(Vector3(0.1, y1 + 0.05, 0.10), Vector3(L - 0.1, y1 + 0.05, 0.10), 0.32), 0.026, 2.0)
		r.frame = keep
	for p: Vector2 in [Vector2(-x, z0), Vector2(x, z0), Vector2(x, z1), Vector2(-x, z1), Vector2(0, z0), Vector2(0, z1)]:
		r.tube(PackedVector3Array([Vector3(p.x, y1, p.y), Vector3(p.x, top, p.y)]), 0.018, "brass", 5)
	# A brass lamp with a green glass shade over each table.
	for t: Vector2 in [Vector2(0.0, 5.0), Vector2(-4.35, 9.4), Vector2(4.35, 9.4), Vector2(11.0, 14.6)]:
		var at := Vector3(t.x, fy + 2.35, t.y)
		var wide := 1.25 if t.x == 0.0 or t.x > 10.0 else 0.9
		var along := Vector3.RIGHT if t.x == 0.0 or t.x > 10.0 else Vector3.BACK
		r.tube(PackedVector3Array([at + along * -wide * 0.5 + Vector3.UP * 0.34, at + along * wide * 0.5 + Vector3.UP * 0.34]), 0.016, "brass", 6)
		r.tube(PackedVector3Array([at + Vector3.UP * 0.34, Vector3(at.x, top, at.z)]), 0.012, "brass", 5)
		for s: float in [-1.0, 0.0, 1.0]:
			var q := at + along * s * wide * 0.5
			r.lathe(q, PackedVector2Array([Vector2(0.21, 0.0), Vector2(0.17, 0.10), Vector2(0.07, 0.17), Vector2(0.03, 0.22), Vector2(0.02, 0.34)]), 14, "shade")
			r.lathe(q, PackedVector2Array([Vector2(0.205, 0.0), Vector2(0.16, 0.10), Vector2(0.001, 0.17)]), 14, "lamp", 0.0, TAU, true)
			r.lathe(q, PackedVector2Array([Vector2(0.215, -0.008), Vector2(0.215, 0.012)]), 14, "brass")
		Shell.cone(r, at + Vector3.UP * 0.05, wide * 0.55, wide * 1.35, 1.5, Color(1.0, 0.66, 0.34, 0.09))
		Shell.pool(r, t.x, fy + 0.014, t.y, 2.7, Color(1.0, 0.55, 0.26, 0.10))
	# Ropes between the tables; the way in is at the back.
	Small.ropes(r, k, [Vector2(-2.2, 5.6), Vector2(-3.3, 7.4)], fy, 0.05)
	Small.ropes(r, k, [Vector2(2.2, 5.6), Vector2(3.3, 7.4)], fy, -0.09)
	Small.ropes(r, k, [Vector2(-3.4, 11.4), Vector2(-1.2, 12.0)], fy, 0.0)
	Small.ropes(r, k, [Vector2(3.4, 11.4), Vector2(1.2, 12.0)], fy, 0.12)
	# The pit boss's desk, with tonight's troubles on it.
	var pb := Vector3(0, fy, 9.35)
	r.box(pb + Vector3(-0.6, 0, -0.28), pb + Vector3(0.6, 0.98, 0.28), "walnut")
	r.box(pb + Vector3(-0.66, 0.98, -0.34), pb + Vector3(0.66, 1.02, 0.34), "walnut")
	r.box(pb + Vector3(-0.67, 0.965, -0.35), pb + Vector3(0.67, 0.98, 0.35), "brass")
	for sx: float in [-1.0, 1.0]:
		r.box(pb + Vector3(sx * 0.3 - 0.24, 0.16, -0.30), pb + Vector3(sx * 0.3 + 0.24, 0.84, -0.28), "tufted")
	r.col = Color(0.88, 0.84, 0.72)
	r.tbox(pb + Vector3(-0.15, 1.035, 0.02), Vector3(0.34, 0.03, 0.24), "paint", 0.12)
	r.col = Color(0.30, 0.05, 0.05)
	r.tbox(pb + Vector3(-0.15, 1.022, 0.02), Vector3(0.38, 0.012, 0.27), "paint", 0.12)
	r.col = Color.WHITE
	r.lathe(pb + Vector3(0.42, 1.02, -0.1), PackedVector2Array([Vector2(0.09, 0), Vector2(0.09, 0.02), Vector2(0.015, 0.04), Vector2(0.015, 0.30)]), 10, "brass")
	r.lathe(pb + Vector3(0.42, 1.30, -0.1), PackedVector2Array([Vector2(0.13, 0), Vector2(0.07, 0.10), Vector2(0.001, 0.12)]), 12, "shade")
	r.lathe(pb + Vector3(0.42, 1.30, -0.1), PackedVector2Array([Vector2(0.12, 0), Vector2(0.001, 0.08)]), 12, "lamp", 0.0, TAU, true)
	Small.glass(r, pb + Vector3(0.25, 1.02, 0.16), 0, 0.3)
	k.block(pb + Vector3(-0.62, 0, -0.3), pb + Vector3(0.62, 1.02, 0.3), "")
	# Wagon wheels with lamps.
	for w: Array in d.get("wagon_wheels", []):
		_wagon_wheel(r, Vector3(w[0], w[1], w[2]), float(w[3]), top)
	for i in d.get("fans", []).size():
		_fan(k, d.fans[i], i, top)


static func _wagon_wheel(r: CasinoRoomMesh, c: Vector3, R: float, top: float) -> void:
	r.ring(c, R, 0.045, "walnut", 32, Basis(), 5)
	r.lathe(c, PackedVector2Array([Vector2(R + 0.05, -0.05), Vector2(R + 0.055, 0.05)]), 32, "brass")
	r.lathe(c - Vector3.UP * 0.10, PackedVector2Array([Vector2(0.10, 0.0), Vector2(0.13, 0.08), Vector2(0.10, 0.22), Vector2(0.03, 0.26)]), 12, "walnut")
	for i in 10:
		var a := TAU * i / 10.0
		var dr := Vector3(sin(a), 0, cos(a))
		r.tube(PackedVector3Array([c + dr * 0.08, c + dr * R]), 0.022, "walnut", 5)
		var q := c + dr * R
		r.lathe(q + Vector3.UP * 0.05, PackedVector2Array([Vector2(0.045, 0), Vector2(0.045, 0.02), Vector2(0.018, 0.03), Vector2(0.018, 0.09)]), 8, "brass")
		r.lathe(q + Vector3.UP * 0.13, PackedVector2Array([Vector2(0.03, 0), Vector2(0.052, 0.05), Vector2(0.046, 0.10), Vector2(0.001, 0.15)]), 8, "lamp")
	for i in 3:
		var a := TAU * i / 3.0
		r.tube(PackedVector3Array([c + Vector3(sin(a), 0, cos(a)) * R, c + Vector3(0, minf(1.0, top - c.y), 0)]), 0.010, "black", 4)
	r.tube(PackedVector3Array([c + Vector3(0, minf(1.0, top - c.y), 0), Vector3(c.x, top, c.z)]), 0.012, "black", 4)
	Shell.pool(r, c.x, 0.134, c.z, R * 2.6, Color(1.0, 0.55, 0.26, 0.07))


static func _fan(k: LandmarkKit, at: Array, i: int, top: float) -> void:
	var n := Node3D.new()
	n.name = "Fan_%d" % i
	n.position = Vector3(at[0], top - 0.75, at[1])
	k.root.add_child(n)
	var f := CasinoRoomMesh.new()
	f.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.75, 0)]), 0.02, "brass", 6)
	f.lathe(Vector3(0, -0.10, 0), PackedVector2Array([Vector2(0.03, 0), Vector2(0.13, 0.05), Vector2(0.14, 0.16), Vector2(0.05, 0.20)]), 12, "brass")
	for b in 5:
		f.tbox(Basis(Vector3.UP, TAU * b / 5.0) * Vector3(0, 0, 0.48), Vector3(0.15, 0.012, 0.62), "walnut", TAU * b / 5.0, 0.0, 0.22)
	f.finish(n, k._mats, {})
