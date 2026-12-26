# CasinoCentre - D-216 the one thing only this casino has: a golden pronghorn, half as big again as life, leaping through a neon sun over a
# drum of brass prairie grass under a dome painted with the night sky (its constellation is the loper too). The drum carries the name; eight slot
# machines stand round it. Depends on: CasinoRoomMesh, assets/casino/models/loper.glb (tools/casino/build_loper.py).
extends RefCounted

const Shell := preload("res://tools/landmarks/casino/shell.gd")
const LOPER := "res://assets/casino/models/loper.glb"


static func build(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary, mats: Dictionary) -> void:
	var fy := float(d.floor_y)
	var c := Vector3(d.centre.at[0], fy, d.centre.at[1])
	var R := float(d.centre.podium_r)
	r.lathe(c, PackedVector2Array([Vector2(R + 0.10, 0), Vector2(R + 0.10, 0.14), Vector2(R + 0.04, 0.18)]), 48, "walnut")
	r.lathe(c, PackedVector2Array([Vector2(R + 0.04, 0.18), Vector2(R + 0.04, 0.24), Vector2(R, 0.26)]), 48, "brass")
	r.lathe(c, PackedVector2Array([Vector2(R, 0.26), Vector2(R, 1.80)]), 48, "tufted")
	r.lathe(c, PackedVector2Array([Vector2(R, 1.80), Vector2(R + 0.20, 1.92), Vector2(R + 0.20, 2.02), Vector2(R + 0.02, 2.06)]), 48, "gold_leaf")
	r.lathe(c, PackedVector2Array([Vector2(R + 0.02, 2.06), Vector2(R - 0.12, 2.68)]), 48, "black")
	r.lathe(c, PackedVector2Array([Vector2(R - 0.12, 2.68), Vector2(R + 0.0, 2.74), Vector2(R + 0.0, 2.82), Vector2(R - 0.18, 2.84), Vector2(R - 0.30, 2.72)]), 48, "gold_leaf")
	r.lathe(c, PackedVector2Array([Vector2(R - 0.30, 2.74), Vector2(0.9, 2.86), Vector2(0.001, 2.95)]), 32, "dark")
	r.bulbs(r.circle(c + Vector3.UP * 1.97, R + 0.22, 64), 0.036, 1.0)
	r.bulbs(r.circle(c + Vector3.UP * 2.79, R + 0.02, 56), 0.030, 1.0)
	r.col = Color(1.0, 0.60, 0.16)
	for m: float in [PI, 0.0]:
		r.letters_round("THE GOLDEN LOPER", "rye", 0.38, 0.05, c + Vector3.UP * 2.38, R - 0.035, m, "neon", "brass", 1.04, -0.21)
	r.col = Color(1.0, 0.25, 0.12)
	for m: float in [PI * 0.5, -PI * 0.5]:
		r.letters_round("*", "rye", 0.5, 0.05, c + Vector3.UP * 2.30, R - 0.03, m, "neon", "brass", 1.0, -0.21)
	r.col = Color.WHITE
	for z: float in [-0.10, 0.10]:
		Shell.halo(r, c + Vector3(0, 4.25, z), Vector3(signf(z), 0, 0), 5.6, 5.6, Color(1.0, 0.24, 0.02, 0.10))
	_grass(r, c + Vector3.UP * 2.76, R - 0.35)
	_sun(r, c + Vector3.UP * 4.25)
	_loper(r, k, c, mats)
	k.cylinder(c, R + 0.05, 2.7, "", 16, true)


static func _grass(r: CasinoRoomMesh, c: Vector3, R: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 300:
		var a := rng.randf() * TAU
		var q := sqrt(rng.randf_range(0.03, 1.0)) * R
		var base := c + Vector3(sin(a) * q, 0.0, cos(a) * q)
		var h := rng.randf_range(0.35, 0.8) * (1.15 - 0.35 * q / R)
		var lean := Vector3(sin(a) * 0.35 * q / R - 0.18, 0, cos(a) * 0.35 * q / R) + Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15))
		var side := Vector3(cos(a + rng.randf_range(-0.6, 0.6)), 0, sin(a)) * rng.randf_range(0.010, 0.018)
		var prev := base
		var glow := 0.55
		for s in 4:
			var t := float(s + 1) / 4.0
			var p := base + Vector3.UP * h * t + lean * t * t * h * 1.4
			var w := side * (1.0 - t * 0.85) + side * 0.12
			var w0 := side * (1.0 - (t - 0.25) * 0.85)
			r.col = Color(1.0, 0.92, 0.8) * (glow + 0.45 * t)
			r.quad(prev - w0, prev + w0, p + w, p - w, "grass")
			prev = p
		if i % 3 == 0:  # the seed head
			for s in 5:
				var p2 := prev - (prev - base).normalized() * 0.05 * s
				r.quad(p2 + side * 2.4 - Vector3.UP * 0.03, p2 - side * 2.4 - Vector3.UP * 0.03, p2 - side * 0.6 + Vector3.UP * 0.05, p2 + side * 0.6 + Vector3.UP * 0.05, "grass")
	r.col = Color.WHITE
	for i in 12:  # lamps in the grass throwing light up
		var a := TAU * i / 12.0
		r.bulbs(PackedVector3Array([c + Vector3(sin(a) * R * 0.8, 0.05, cos(a) * R * 0.8)]), 0.05, 0.0, Color(1.0, 0.6, 0.2))


static func _sun(r: CasinoRoomMesh, c: Vector3) -> void:
	var up := Basis(Vector3.RIGHT, PI * 0.5)  # the ring stands on edge, facing the door
	r.ring(c, 1.55, 0.05, "brass", 64, up, 8)
	r.col = Color(1.0, 0.42, 0.06)
	r.ring(c + Vector3(0, 0, -0.06), 1.55, 0.026, "neon", 64, up)
	r.ring(c + Vector3(0, 0, 0.06), 1.55, 0.026, "neon", 64, up)
	r.col = Color(1.0, 0.16, 0.10)
	r.ring(c + Vector3(0, 0, -0.05), 1.42, 0.018, "neon", 64, up)
	r.ring(c + Vector3(0, 0, 0.05), 1.42, 0.018, "neon", 64, up)
	r.col = Color.WHITE
	for i in 32:  # rays
		var a := TAU * i / 32.0
		if cos(a) < -0.88:
			continue
		var dr := Vector3(sin(a), cos(a), 0)
		var sd := Vector3(cos(a), -sin(a), 0)
		var L := 0.42 if i % 2 == 0 else 0.24
		var b := c + dr * 1.62
		for z: float in [1.0, -1.0]:
			var ridge := Vector3(0, 0, 0.035 * z)
			var tip := b + dr * L
			for e: float in [1.0, -1.0]:
				var p: Array[Vector3] = [b + sd * 0.075 * e, b + ridge, tip]
				var s := r.st("gold_leaf")
				var n := (p[1] - p[0]).cross(p[2] - p[0]).normalized()
				if n.z * z < 0:
					n = -n
					p = [p[1], p[0], p[2]]
				for j: int in [0, 2, 1]:
					r.vert(s, p[j], n, Vector2.ZERO)
		if i % 2 == 0:
			r.bulbs(PackedVector3Array([b + dr * (L + 0.05)]), 0.035, 1.0)


static func _loper(r: CasinoRoomMesh, k: LandmarkKit, c: Vector3, mats: Dictionary) -> void:
	var src := (load(LOPER) as PackedScene).instantiate()
	var mesh: Mesh = (src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	var mi := MeshInstance3D.new()
	mi.name = "Loper"
	mi.mesh = mesh
	mi.material_override = mats["statue"]
	mi.visibility_range_end = 70.0
	mi.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(198.0)).scaled(Vector3.ONE * 1.5), c + Vector3(0.0, 4.28, 0))
	k.root.add_child(mi)
	src.free()
	r.tube(PackedVector3Array([c + Vector3(0.45, 2.7, 0.0), c + Vector3(0.42, 3.2, 0.0), c + Vector3(0.25, 3.7, 0.0), c + Vector3(0.05, 4.15, 0.0)]), 0.045, "brass", 8)
