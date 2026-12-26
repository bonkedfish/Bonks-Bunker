# CasinoLounge - D-216 the little stage where a piano plays by itself (the sound comes from here; casino_room moves its keys and stage light in time): curtain,
# footlights, microphone nobody uses, tip glass, the board; and the decor slot machine that is out of order. Depends on: CasinoRoomMesh.
extends RefCounted

const Shell := preload("res://tools/landmarks/casino/shell.gd")
const Small := preload("res://tools/landmarks/casino/small.gd")
const Casino := preload("res://tools/landmarks/casino.gd")


static func build(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary, props: PropStream) -> void:
	var fy := float(d.floor_y)
	var c := Vector3(-14.75, fy, d.stage.at[1])
	var R := 3.6
	var h := float(d.stage.h)
	r.lathe(c, PackedVector2Array([Vector2(R, 0), Vector2(R, h - 0.05)]), 32, "tufted", 0.0, PI)
	r.lathe(c, PackedVector2Array([Vector2(R + 0.05, h - 0.05), Vector2(R + 0.05, h), Vector2(0.001, h)]), 32, "stage_wood", 0.0, PI)
	r.lathe(c, PackedVector2Array([Vector2(R + 0.055, h - 0.06), Vector2(R + 0.055, h - 0.02)]), 32, "brass", 0.0, PI)
	var foot := PackedVector3Array()
	for i in 17:
		var a := PI * (i + 0.5) / 17.0
		foot.append(c + Vector3(sin(a) * (R - 0.12), h + 0.03, cos(a) * (R - 0.12)))
	r.bulbs(foot, 0.045, 2.0)
	k.cylinder(c, R, h, "", 20, true)
	# Curtain on the wall behind
	var n := 60
	for i in n:
		var z0 := c.z - 3.4 + 6.8 * i / n
		var z1 := c.z - 3.4 + 6.8 * (i + 1) / n
		var x0 := -14.62 + sin(i * 1.05) * 0.07
		var x1 := -14.62 + sin((i + 1) * 1.05) * 0.07
		r.quad(Vector3(x1, fy + h, z1), Vector3(x0, fy + h, z0), Vector3(x0, fy + 3.55, z0), Vector3(x1, fy + 3.55, z1), "velvet")
	for i in 5:   # swagged pelmet
		var z0 := c.z - 3.4 + 1.36 * i
		var pts := r.swag(Vector3(-14.5, fy + 3.55, z0), Vector3(-14.5, fy + 3.55, z0 + 1.36), 0.34, 10)
		for j in 10:
			r.quad(pts[j + 1], pts[j], Vector3(-14.52, fy + 3.58, pts[j].z), Vector3(-14.52, fy + 3.58, pts[j + 1].z), "velvet")
		r.tube(pts, 0.022, "gold_leaf", 6)
	Shell.halo(r, Vector3(-14.43, fy + 2.95, c.z), Vector3(0, 0, -1), 5.6, 2.0, Color(1.0, 0.06, 0.25, 0.26))
	r.col = Color(1.0, 0.30, 0.62)
	r.letters("Tonight: The Piano", "pacifico", 0.42, 0.04, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-14.40, fy + 2.95, c.z)), "neon", "black")
	r.col = Color.WHITE
	_piano(k, Vector3(-12.9, fy + h, c.z), 0.98)
	k.box(Vector3(-12.9, fy + h + 0.6, c.z), Vector3(1.5, 1.2, 1.3), "", 0.98)
	var m := Vector3(-11.55, fy + h, c.z - 1.6)
	r.lathe(m, PackedVector2Array([Vector2(0.15, 0), Vector2(0.15, 0.02), Vector2(0.012, 0.03), Vector2(0.012, 1.45)]), 10, "brass")
	r.lathe(m + Vector3.UP * 1.45, PackedVector2Array([Vector2(0.02, 0), Vector2(0.045, 0.05), Vector2(0.05, 0.12), Vector2(0.03, 0.17), Vector2(0.001, 0.18)]), 10, "steel")
	var t := Vector3(-11.75, fy + h, c.z + 1.35)
	r.lathe(t, PackedVector2Array([Vector2(0.16, 0), Vector2(0.16, 0.02), Vector2(0.02, 0.04), Vector2(0.02, 0.62), Vector2(0.17, 0.64), Vector2(0.17, 0.66), Vector2(0.001, 0.66)]), 12, "brass")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	Small.glass(r, t + Vector3(0.05, 0.66, 0), 0, 0.5)
	Small.ashtray(r, t + Vector3(-0.07, 0.66, 0.04), rng)
	for z: float in [c.z - 2.9, c.z + 2.9]:   # old speakers
		r.tbox(Vector3(-14.15, fy + h + 0.62, z), Vector3(0.48, 1.24, 0.55), "black", -0.0)
		for y: float in [0.38, 0.88]:
			var keep := r.frame
			r.frame = Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-13.905, fy + h + y, z))
			r.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.20, 0.0), Vector2(0.20, 0.012), Vector2(0.16, 0.012), Vector2(0.05, -0.05), Vector2(0.001, -0.04)]), 16, "dark")
			r.ring(Vector3(0, 0.012, 0), 0.19, 0.012, "steel", 16)
			r.frame = keep
	_hospital(r, k, d, fy, rng)


# The piano as its own node, black lacquer; its keyboard end is local +x, where casino_room.gd puts keys that move.
static func _piano(k: LandmarkKit, at: Vector3, yaw: float) -> void:
	var m: Dictionary = DataLoader.load_json("res://data/art/prop_catalog.json").models["pp_piano"]
	var n := Node3D.new()
	n.name = "Piano"
	n.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	k.root.add_child(n)
	var src := (load(str(m.path)) as PackedScene).instantiate()
	var b := Basis().scaled(Vector3.ONE * float(m.base))
	for s: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		var mi := MeshInstance3D.new()
		mi.name = "Body"
		mi.mesh = s.mesh
		var t := s.transform
		var u := s.get_parent()
		while u is Node3D:
			t = (u as Node3D).transform * t
			u = u.get_parent()
		mi.transform = Transform3D(b, -Vector3(m.centre[0], m.centre[1], m.centre[2])) * t
		for i in s.mesh.get_surface_count():
			var col := (s.mesh.surface_get_material(i) as BaseMaterial3D).albedo_color
			var id := "lacquer"
			if col.r > 0.95 and col.b > 0.9:
				id = "salt_white"
			elif col.r > 0.9:
				id = "brass"
			elif col.r > 0.5:
				id = "bar_top"
			mi.set_surface_override_material(i, k._mats[id])
		mi.visibility_range_end = 45.0
		n.add_child(mi)
	src.free()


# "Slot hospital": three machines that have seen better days against the west wall - one with a note, one with its belly open and its springs out,
# one asleep under a sheet - with a toolbox, a work lamp and a rope round it. casino_room.gd puts the dark cabinets on the OutOfOrder nodes.
static func _hospital(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary, fy: float, _rng: RandomNumberGenerator) -> void:
	var o: Array = d.out_of_order
	var x := float(o[0])
	var zc := float(o[1])
	var f := Basis(Vector3.UP, deg_to_rad(float(o[2])))
	for i in 3:
		var at := Vector3(x, fy, zc + (i - 1) * 0.86)
		k.box(at + Vector3.UP, Vector3(0.7, 2.0, 0.6), "", deg_to_rad(float(o[2])))
		if i < 2:
			var mk := Node3D.new()
			mk.name = "OutOfOrder_%d" % i
			mk.transform = Transform3D(f, at)
			k.root.add_child(mk)
	var note := Vector3(x, fy + 1.30, zc) + f * Vector3(0.02, 0, 0.185)
	SignMaker.make(k.root, {"text": "OUT OF ORDER\nit knows\nwhat it did", "pos": [note.x, note.y, note.z], "yaw_deg": float(o[2]), "size": 9, "style": "paper", "mount": "free", "visible_m": 16.0}, "Sign_OutOfOrder")
	SignMaker.make(k.root, {"text": "SLOT HOSPITAL\nno visitors, no kicking", "pos": [-14.74, fy + 2.72, zc], "yaw_deg": 90.0, "size": 15, "style": "scrawl_plank", "mount": "free", "visible_m": 24.0}, "Sign_Hospital")
	# the patient under the sheet
	var keep := r.frame
	r.frame = Transform3D(f, Vector3(x, fy, zc + 0.86))
	r.col = Color(0.62, 0.56, 0.45)
	var ring := [Vector2(-0.39, -0.30), Vector2(0.39, -0.30), Vector2(0.41, 0.05), Vector2(0.40, 0.36), Vector2(0.0, 0.40), Vector2(-0.40, 0.36), Vector2(-0.41, 0.05)]
	var n := 42
	var rows := [[0.06, 1.13], [0.5, 1.06], [1.0, 1.02], [1.6, 0.98], [1.96, 0.93], [2.08, 0.62], [2.12, 0.0]]
	var pt := func(j: int, i: int) -> Vector3:
		var u := float(i % n) / n * ring.size()
		var a: Vector2 = ring[int(u) % ring.size()]
		var b: Vector2 = ring[(int(u) + 1) % ring.size()]
		var p := a.lerp(b, fmod(u, 1.0)) * float(rows[j][1])
		var fold := sin(i * 1.9) * 0.022 * (1.0 - float(j) / rows.size())
		return Vector3(p.x * (1.0 + fold * 2.0), rows[j][0], p.y * (1.0 + fold * 2.0) + fold)
	for j in rows.size() - 1:
		for i in n:
			r.quad(pt.call(j, i + 1), pt.call(j, i), pt.call(j + 1, i), pt.call(j + 1, i + 1), "cloth")
	r.col = Color.WHITE
	# the one on the table: belly open, wires and springs on the carpet
	r.frame = Transform3D(f, Vector3(x, fy, zc - 0.86))
	r.box(Vector3(-0.28, 0.16, 0.228), Vector3(0.28, 0.63, 0.234), "hole")
	for i in 5:
		var px := -0.2 + i * 0.1
		r.col = [Color(0.7, 0.1, 0.08), Color(0.1, 0.25, 0.6), Color(0.8, 0.65, 0.1), Color(0.1, 0.45, 0.2), Color(0.05, 0.05, 0.05)][i]
		r.tube(PackedVector3Array([Vector3(px, 0.45, 0.22), Vector3(px + 0.03, 0.30, 0.34), Vector3(px - 0.05, 0.05, 0.42 + 0.03 * i), Vector3(px + 0.08, 0.012, 0.58 + 0.05 * (i % 3))]), 0.007, "paint", 5)
	r.col = Color.WHITE
	for s in 3:
		var coil := PackedVector3Array()
		for q in 28:
			coil.append(Vector3(-0.22 + s * 0.24 + q * 0.0042, 0.028 + sin(q * 1.1) * 0.018, 0.66 + s * 0.05 + cos(q * 1.1) * 0.018))
		r.tube(coil, 0.003, "steel", 4)
	r.tbox(Vector3(-0.42, 0.33, 0.44), Vector3(0.52, 0.48, 0.015), "tufted", 0.5, -0.25)   # the door, leaning
	r.col = Color(0.62, 0.07, 0.05)
	r.tbox(Vector3(0.10, 0.10, 0.92), Vector3(0.42, 0.18, 0.20), "paint", 0.25)
	r.tbox(Vector3(0.10, 0.27, 1.02), Vector3(0.42, 0.03, 0.20), "paint", 0.25, -0.9)
	r.col = Color.WHITE
	r.tube(PackedVector3Array([Vector3(-0.02, 0.24, 0.92), Vector3(0.22, 0.24, 0.92)]), 0.012, "steel", 6)
	r.tbox(Vector3(0.48, 0.02, 0.80), Vector3(0.03, 0.02, 0.30), "steel", 0.7)
	var lp := Vector3(0.0, 0.80, 0.42)   # a clamp lamp on the deck
	r.lathe(lp, PackedVector2Array([Vector2(0.075, 0), Vector2(0.05, 0.07), Vector2(0.02, 0.10)]), 10, "steel")
	r.lathe(lp, PackedVector2Array([Vector2(0.07, 0), Vector2(0.001, 0.04)]), 10, "lamp", 0.0, TAU, true)
	r.frame = keep
	Shell.pool(r, x + 0.75, fy + 0.016, zc - 0.7, 1.3, Color(1.0, 0.62, 0.32, 0.22))
	Small.ropes(r, k, [Vector2(-14.5, zc - 1.7), Vector2(-13.05, zc - 1.6), Vector2(-13.0, zc + 0.1), Vector2(-13.1, zc + 1.6)], fy, 0.07)
