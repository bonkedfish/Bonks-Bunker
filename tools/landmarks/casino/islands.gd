# CasinoIslands - D-216 the slot islands: plinth, partition and a hanging light box with the machine's name over each row, plus what players left on and
# round the machines (drinks on little brass shelves, ashtrays, tickets on the floor), a chair somebody forgot a coat on. Depends on: CasinoRoomMesh.
extends RefCounted

const Shell := preload("res://tools/landmarks/casino/shell.gd")
const Small := preload("res://tools/landmarks/casino/small.gd")
const CELL := {"loper7s": 0, "stampede": 1, "crane_season": 2, "twister": 3, "corn_cash": 4, "hwy30": 5}


static func build(r: CasinoRoomMesh, k: LandmarkKit, d: Dictionary, _props: PropStream) -> void:
	var fy := float(d.floor_y)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	var faces := [["crane_season", "twister"], ["corn_cash", "hwy30"]]
	for i in d.islands.size():
		var I: Dictionary = d.islands[i]
		var keep := r.frame
		r.frame = Transform3D(Basis(Vector3.UP, deg_to_rad(float(I.yaw))), Vector3(I.at[0], fy, I.at[1]))
		r.box(Vector3(-1.62, 0.0, -0.035), Vector3(1.62, 1.95, 0.035), "walnut")
		r.box(Vector3(-1.66, 1.95, -0.05), Vector3(1.66, 1.99, 0.05), "brass")
		for x: float in [-1.60, 1.60]:   # end posts: lit glass columns
			r.lathe(Vector3(x, 0, 0), PackedVector2Array([Vector2(0.16, 0), Vector2(0.16, 0.10), Vector2(0.10, 0.14)]), 12, "brass")
			r.lathe(Vector3(x, 0.14, 0), PackedVector2Array([Vector2(0.085, 0), Vector2(0.085, 1.86)]), 12, "lamp_soft")
			for j in 7:
				r.lathe(Vector3(x, 0.30 + j * 0.27, 0), PackedVector2Array([Vector2(0.10, 0), Vector2(0.10, 0.03)]), 12, "brass")
			r.lathe(Vector3(x, 2.0, 0), PackedVector2Array([Vector2(0.10, 0), Vector2(0.15, 0.05), Vector2(0.001, 0.12)]), 12, "gold_leaf")
		# The light box over it
		var y0 := 2.72
		var y1 := 3.48
		for side: float in [-1.0, 1.0]:
			var c: int = CELL[faces[i][0 if side < 0.0 else 1]]
			var uv := Rect2((c % 3) / 3.0 + 0.004, (c / 3) * 0.5 + 0.022, 1.0 / 3.0 - 0.008, 0.156)
			var a := Vector3(-1.52 * side, y0, 0.24 * side)
			var b := Vector3(1.52 * side, y0, 0.24 * side)
			r.quad(a, b, b + Vector3.UP * (y1 - y0), a + Vector3.UP * (y1 - y0), "slot_art", uv)
			var fr := r.line(Vector3(-1.58, y0 - 0.05, 0.27 * side), Vector3(1.58, y0 - 0.05, 0.27 * side), 0.13)
			fr.append_array(r.line(Vector3(1.58, y0 + 0.07, 0.27 * side), Vector3(1.58, y1 + 0.05, 0.27 * side), 0.13))
			fr.append_array(r.line(Vector3(1.45, y1 + 0.05, 0.27 * side), Vector3(-1.58, y1 + 0.05, 0.27 * side), 0.13))
			fr.append_array(r.line(Vector3(-1.58, y1 - 0.08, 0.27 * side), Vector3(-1.58, y0 + 0.07, 0.27 * side), 0.13))
			r.bulbs(fr, 0.026, 1.0)
		for e: Array in [[-1.64, y0 - 0.11, 1.64, y0], [-1.64, y1, 1.64, y1 + 0.11], [-1.64, y0, -1.52, y1], [1.52, y0, 1.64, y1]]:
			r.box(Vector3(e[0], e[1], -0.25), Vector3(e[2], e[3], 0.25), "gold_leaf")
		for x: float in [-1.2, 1.2]:
			r.box(Vector3(x - 0.015, y1 + 0.1, -0.015), Vector3(x + 0.015, float(d.ceiling) - fy, 0.015), "brass")
		r.frame = keep
		Shell.pool(r, I.at[0], fy + 0.012, I.at[1], 3.2, Color(1.0, 0.42, 0.20, 0.09))
	# At every machine: a brass drink shelf beside it, sometimes used.
	for t: Array in d.tables:
		if str(t[0]) != "slot_machine":
			continue
		r.frame = Transform3D(Basis(Vector3.UP, deg_to_rad(float(t[3]))), Vector3(t[1], fy, t[2]))
		r.box(Vector3(-0.46, 0.855, 0.10), Vector3(-0.335, 0.867, 0.30), "brass")
		var u := rng.randf()
		if u < 0.55:
			Small.coaster(r, Vector3(-0.395, 0.867, 0.24), Color(0.10, 0.32, 0.34) if u < 0.25 else Color(0.55, 0.10, 0.08))
			Small.glass(r, Vector3(-0.395, 0.870, 0.24), rng.randi() % 3, rng.randf_range(0.1, 0.8))
		if u > 0.35 and u < 0.8:
			Small.ashtray(r, Vector3(-0.395, 0.867, 0.14), rng)
		r.frame = Transform3D.IDENTITY
		var f := Basis(Vector3.UP, deg_to_rad(float(t[3]))) * Vector3(0, 0, 0.85)
		Small.floor_bits(r, t[1] + f.x, fy, t[2] + f.z, 0.8, 1 + rng.randi() % 5, rng)
	for a in 8:
		var an := TAU * a / 8.0
		Shell.pool(r, sin(an) * 3.3, fy + 0.013, -4.5 + cos(an) * 3.3, 1.5, Color(1.0, 0.52, 0.2, 0.08))
