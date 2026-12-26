# ClubFurniture - D-216 what stands in Sweet Sensations (furniture types "club_..." of data/landmarks/downtown_bars.json), built from
# rounded shapes: runway stage with lit edges, DJ riser and desk, long bar with lit shelves and turned bottles, pleated velvet
# booths and tub chairs, cocktail tables with lamps, speaker stacks, light trusses, drapes, balustrade, ropes, canopy, pendants.
# Each entry = {type, level, pos [x, z] or from / to, yaw (deg, 0 = its front looks to -z) ...} at floor height y.
# Big pieces collide with plain boxes. Glowing parts use materials "club_glow_*" (ClubLights moves their brightness).
# Tool time only. Depends on: LandmarkKit, smooth_kit.gd.
extends RefCounted

const S := preload("res://tools/landmarks/smooth_kit.gd")

# Sofa section: [out, y]; out 0 = front edge of the seat, growing towards the back
const SOFA := [[0.05, 0.06], [0.0, 0.1], [0.0, 0.34], [0.02, 0.41], [0.09, 0.45], [0.44, 0.43], [0.5, 0.47], [0.55, 0.62], [0.6, 0.86], [0.63, 0.94], [0.69, 0.97], [0.76, 0.94], [0.78, 0.86], [0.78, 0.0]]


static func add(k: LandmarkKit, f: Dictionary, y: float, rng: RandomNumberGenerator) -> void:
	var p := Vector3(f.pos[0], y, f.pos[1]) if f.has("pos") else Vector3.ZERO
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(f.get("yaw", 0.0)))), p)
	var a := Vector3(f.from[0], y, f.from[1]) if f.has("from") else p
	var b := Vector3(f.to[0], y, f.to[1]) if f.has("to") else p
	match str(f.type):
		"club_stage": _stage(k, xf, f)
		"club_dj": _dj(k, xf)
		"club_bar": _bar(k, a, b, float(f.get("side", 1.0)))
		"club_backbar": _backbar(k, a, b, rng, float(f.get("h", 2.3)))
		"club_stools":
			for i in int(f.n):
				_stool(k, Transform3D(Basis(), a.lerp(b, (i + 0.5) / float(f.n))))
		"club_booth": _booth(k, xf, float(f.get("r", 1.15)), float(f.get("spread", 105.0)), str(f.get("mat", "club_velvet")))
		"club_sofa": _sofa(k, xf, float(f.get("w", 1.9)), str(f.get("mat", "club_velvet")))
		"club_chair": _tub(k, xf, str(f.get("mat", "club_velvet_red")))
		"club_table": _table(k, xf, float(f.get("r", 0.34)), float(f.get("h", 0.72)), bool(f.get("lamp", true)), rng, bool(f.get("drinks", true)))
		"club_speakers": _speakers(k, xf, int(f.get("subs", 2)), float(f.get("fly", 0.0)))
		"club_truss": _truss(k, a + Vector3.UP * float(f.y), b + Vector3.UP * float(f.y), float(f.get("w", 0.32)))
		"club_drape": _drape(k, a, b, float(f.get("h", 2.6)), str(f.get("mat", "club_velvet_red")))
		"club_rail": _rail(k, a, b)
		"club_ropes": _ropes(k, f.points, y + float(f.get("dy", 0.0)))
		"club_tube": S.tube(k, Vector3(f.from3[0], f.from3[1], f.from3[2]), Vector3(f.to3[0], f.to3[1], f.to3[2]), 0.022, str(f.mat), 8)
		"club_canopy": _canopy(k, xf, f)
		"club_pendants":
			for i in int(f.n):
				_pendant(k, a.lerp(b, (i + 0.5) / float(f.n)), float(f.y), float(f.top))
		"club_panel":  # upholstered wall: diamond-less channel tufting between from and to
			_panel(k, a, b, float(f.get("y0", 0.3)), float(f.get("h", 1.2)), str(f.get("mat", "club_velvet")))
		"club_strip":  # LED strip in a slim channel
			_strip(k, a + Vector3.UP * float(f.y), b + Vector3.UP * float(f.y), str(f.get("mat", "club_glow_a")))
		"club_screen_frame": _frame(k, a, b, float(f.y0), float(f.h))
		"club_carpet":
			k.block(Vector3(a.x, y + 0.002, a.z), Vector3(b.x, y + 0.012, b.z), str(f.get("mat", "club_carpet")), false)
		"club_floor_frame": _floor_frame(k, xf, f.size)
		"club_lining":  # a thin skin on a wall, ceiling or slab edge: from [x, z] to [x, z], y0 / y1 above the floor
			k.block(Vector3(a.x, y + float(f.y0), a.z), Vector3(b.x, y + float(f.y1), b.z), str(f.mat), false)
		"club_confetti": _confetti(k, a, b, int(f.n), rng)
		"club_glasses":  # left on a bar or table: [[x, y above the floor, z, kind], ...] with coasters and wet rings
			for q: Array in f.at:
				var g := Vector3(q[0], y + float(q[1]), q[2])
				S.lathe(k, Transform3D(Basis(), g), [[0.0, 0.003], [0.05, 0.003], [0.05, 0.0]], "club_label" if rng.randf() < 0.6 else "club_velvet_red", 12)
				S.lathe(k, Transform3D(Basis(), g + Vector3(rng.randf_range(-0.13, 0.13), 0.0015, rng.randf_range(-0.13, 0.13))), [[0.04, 0.0], [0.036, 0.0006], [0.031, 0.0]], "club_wet", 14)
				glass(k, g + Vector3.UP * 0.003, int(q[3]))
		"club_bucket": _bucket(k, xf, f, rng)
		"club_coats": _coats(k, a, b, int(f.n), float(f.get("y", 1.7)), rng)
		"club_coat": _coat(k, xf * Transform3D(Basis(), Vector3(0, float(f.y), 0)), str(f.get("mat", "club_coat_a")), 0.55)
		"club_shoe": _shoe(k, xf)
		"club_cashbox": _cashbox(k, xf * Transform3D(Basis(), Vector3(0, float(f.y), 0)), rng)
		"club_ashbin": _ashbin(k, Transform3D(Basis(), Vector3(0, float(f.dy), 0)) * xf, rng)
		"club_plinth": _plinth(k, xf, rng)
		_: push_warning("ClubFurniture: unknown type '%s'" % f.type)


static func _at(xf: Transform3D, x: float, y: float, z: float) -> Transform3D:
	return xf * Transform3D(Basis(), Vector3(x, y, z))


static func _strip(k: LandmarkKit, a: Vector3, b: Vector3, mat: String) -> void:
	S.tube(k, a, b, 0.018, mat, 6)
	var d := (b - a).normalized()
	var side := Vector3(d.z, 0, -d.x)
	if side.length() > 0.1:
		k.box_xf(Transform3D(Basis(side, Vector3.UP, d), (a + b) * 0.5 + Vector3.UP * 0.026), Vector3(0.05, 0.014, a.distance_to(b)), "club_black", false)


# Main stage w x d, a runway to -z ending in a round tip, poles; polished top, a lit lip all round, brass flanges.
static func _stage(k: LandmarkKit, xf: Transform3D, f: Dictionary) -> void:
	var w := float(f.size[0]); var d := float(f.size[1]); var h := float(f.get("h", 0.6))
	var rl := float(f.get("runway", [0, 0])[0]); var rw := float(f.get("runway", [0, 0])[1]); var tip := float(f.get("tip", 0.0))
	var z0 := -d * 0.5
	var out := PackedVector2Array()  # outline, walked so that "left of the path" is outside
	var c := 0.35  # rounded corners
	out.append_array(S.arc(Vector2(w * 0.5 - c, d * 0.5 - c), c, 90, 0, 6))
	out.append_array(S.arc(Vector2(w * 0.5 - c, z0 + c), c, 0, -90, 6))
	if rl > 0.0:
		var tz := z0 - rl
		if tip > rw * 0.5:
			var ang := rad_to_deg(asin(rw * 0.5 / tip))
			out.append(Vector2(rw * 0.5, z0))
			out.append_array(S.arc(Vector2(0, tz), tip, 90 - ang, -270 + ang, 40))
			out.append(Vector2(-rw * 0.5, z0))
	out.append_array(S.arc(Vector2(-w * 0.5 + c, z0 + c), c, -90, -180, 6))
	out.append_array(S.arc(Vector2(-w * 0.5 + c, d * 0.5 - c), c, 180, 90, 6))
	out.append(out[0])
	S.sweep(k, xf, out, [[-0.1, 0.0], [-0.1, h - 0.16], [-0.02, h - 0.1]], "club_channel", 0.06, 0.16, 0.025)
	S.sweep(k, xf, out, [[-0.012, h - 0.105], [0.012, h - 0.09], [0.012, h - 0.06], [-0.012, h - 0.045]], "club_glow_a", 0.2)
	S.sweep(k, xf, out, [[-0.02, h - 0.045], [0.02, h - 0.04], [0.02, h - 0.004], [-0.03, h + 0.004], [-0.075, h + 0.004]], "club_brass", 0.2)
	var poly := Geometry2D.triangulate_polygon(out.slice(0, out.size() - 1))
	for i in range(0, poly.size(), 3):
		var v := []
		for j in 3:
			v.append(xf * Vector3(out[poly[i + j]].x, h, out[poly[i + j]].y))
		S.tri(k, v[0], v[1], v[2], Vector3.UP, Vector3.UP, Vector3.UP, "club_stage_top")
	S.solid(k, _at(xf, 0, h * 0.5, 0), Vector3(w, h, d))
	if rl > 0.0:
		S.solid(k, _at(xf, 0, h * 0.5, z0 - rl * 0.5), Vector3(rw, h, rl))
		if tip > 0.0:
			var sh := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = tip; cy.height = h
			sh.shape = cy; sh.transform = k.frame * _at(xf, 0, h * 0.5, z0 - rl); k.body.add_child(sh)
	for pl: Array in f.get("poles", []):
		var q := _at(xf, float(pl[0]), h, float(pl[1]))
		var ph := float(f.get("pole_h", 3.3)) - h
		S.lathe(k, q, [[0.17, 0.0], [0.17, 0.012], [0.15, 0.03], [0.05, 0.05], [0.024, 0.1], [0.024, ph - 0.1], [0.05, ph - 0.05], [0.14, ph - 0.02], [0.14, ph]], "chrome", 16)
		var cs := CollisionShape3D.new(); var c2 := CylinderShape3D.new(); c2.radius = 0.03; c2.height = ph
		cs.shape = c2; cs.transform = k.frame * q * Transform3D(Basis(), Vector3(0, ph * 0.5, 0)); k.body.add_child(cs)
	if bool(f.get("steps", true)):
		var sx := w * 0.5
		for i in 3:
			var sw := 0.3
			S.soft_box(k, _at(xf, sx + sw * (2.5 - i), h * (i + 1) / 8.0, d * 0.5 - 0.6), Vector3(sw + 0.02, h * (i + 1) / 4.0, 0.95), 0.015, "club_black")
			S.tube(k, xf * Vector3(sx + sw * (3.0 - i) + 0.005, h * (i + 1) / 4.0 - 0.02, d * 0.5 - 1.05), xf * Vector3(sx + sw * (3.0 - i) + 0.005, h * (i + 1) / 4.0 - 0.02, d * 0.5 - 0.15), 0.01, "club_glow_a", 6)
		k.ramp(xf * Vector3(sx + 1.0, 0, d * 0.5 - 0.6), xf * Vector3(sx, h, d * 0.5 - 0.6), 0.9, 0.15, "")


# Raised DJ riser, desk with two decks and a mixer, laptop, headphones hook, monitors.
static func _dj(k: LandmarkKit, xf: Transform3D) -> void:
	var h := 1.1
	S.solid(k, _at(xf, 0, h * 0.5, 0.1), Vector3(4.2, h, 2.0))
	S.soft_box(k, _at(xf, 0, h * 0.5, 0.1), Vector3(4.2, h, 2.0), 0.05, "club_black")
	k.box_xf(_at(xf, 0, h + 0.004, 0.1), Vector3(4.0, 0.008, 1.8), "club_carpet", false)
	# the desk: a curved lacquer front with fins of light
	var arc := S.arc(Vector2(0, 1.55), 2.45, -132, -48, 24)
	S.sweep(k, xf, arc, [[0.0, h - 0.25], [0.02, h - 0.2], [0.02, h + 0.86], [0.05, h + 0.92], [0.05, h + 0.97], [0.0, h + 1.0], [-0.55, h + 1.0], [-0.55, h + 0.94]], "club_black", 0.12)
	for i in 13:
		var t := deg_to_rad(lerpf(-128, -52, i / 12.0))
		var o := Vector3(cos(t) * 2.49, 0, 1.55 + sin(t) * 2.49)
		S.tube(k, xf * (o + Vector3.UP * (h - 0.1)), xf * (o + Vector3.UP * (h + 0.35 + 0.42 * absf(sin(i * 1.05)))), 0.014, "club_glow_b" if i % 2 else "club_glow_a", 6)
	S.solid(k, _at(xf, 0, h + 0.5, -0.72), Vector3(3.2, 1.0, 0.5))
	var top := h + 1.0
	for s: float in [-0.62, 0.62]:
		S.soft_box(k, _at(xf, s, top + 0.045, -0.6), Vector3(0.42, 0.09, 0.4), 0.015, "metal_dark")
		S.lathe(k, _at(xf, s, top + 0.09, -0.6), [[0.16, 0.0], [0.16, 0.016], [0.15, 0.02], [0.015, 0.02], [0.012, 0.03], [0.0, 0.03]], "chrome", 24)
		S.lathe(k, _at(xf, s, top + 0.112, -0.6), [[0.05, 0.0], [0.05, 0.004], [0.0, 0.004]], "club_glow_b", 14)
		k.box_xf(_at(xf, s + 0.17, top + 0.1, -0.52), Vector3(0.03, 0.012, 0.14), "chrome", false)
	S.soft_box(k, _at(xf, 0, top + 0.055, -0.6), Vector3(0.36, 0.11, 0.42), 0.012, "metal_dark")
	for i in 4:
		for j in 5:
			S.lathe(k, _at(xf, -0.12 + i * 0.08, top + 0.11, -0.74 + j * 0.055), [[0.011, 0.0], [0.009, 0.02], [0.0, 0.02]], ["chrome", "club_glow_a", "chrome", "club_glow_b"][(i + j) % 4], 8)
	for i in 4:
		k.box_xf(_at(xf, -0.12 + i * 0.08, top + 0.118, -0.46), Vector3(0.018, 0.016, 0.03), "chrome", false)
	var lap := _at(xf, 1.12, top, -0.55) * Transform3D(Basis(Vector3.UP, -0.5), Vector3.ZERO)
	k.box_xf(lap * Transform3D(Basis(), Vector3(0, 0.012, 0)), Vector3(0.33, 0.018, 0.23), "metal_dark", false)
	k.box_xf(lap * Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 0.12, -0.14)), Vector3(0.33, 0.22, 0.012), "metal_dark", false)
	k.box_xf(lap * Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 0.12, -0.132)), Vector3(0.3, 0.19, 0.004), "club_screen_blue", false)
	for s: float in [-1.75, 1.75]:
		S.soft_box(k, _at(xf, s, h + 0.62, -0.1) * Transform3D(Basis(Vector3.UP, -s * 0.35), Vector3.ZERO), Vector3(0.36, 0.55, 0.36), 0.02, "metal_dark")
		S.tube(k, xf * Vector3(s, h, -0.1), xf * Vector3(s, h + 0.36, -0.1), 0.03, "metal_dark")


# The long bar a -> b: channelled lacquer front, brass foot rail, stone top with a lit underside. side +1: guests at +x of a -> b (z grows).
static func _bar(k: LandmarkKit, a: Vector3, b: Vector3, side: float) -> void:
	var len := a.distance_to(b)
	var xf := Transform3D(Basis(Vector3.UP, atan2((b - a).x, (b - a).z)), a)  # local z along the bar, x to the guests
	var g := side
	var end := PackedVector2Array([Vector2(-0.36 * g, 0.0)])
	var path := PackedVector2Array()
	path.append(Vector2(-0.36 * g, 0.0))
	path.append_array(S.arc(Vector2(0.0, 0.36), 0.36, -90, 0, 8) if g > 0 else S.arc(Vector2(0.0, 0.36), 0.36, -90, -180, 8))
	path.append_array(S.arc(Vector2(0.0, len - 0.36), 0.36, 0, 90, 8) if g > 0 else S.arc(Vector2(0.0, len - 0.36), 0.36, 180, 90, 8))
	path.append(Vector2(-0.36 * g, len))
	var o := -1.0 if g > 0 else 1.0  # sweep's "out" is left of the path
	S.sweep(k, xf, path, [[0.0, 0.0], [0.0, 0.14]], "club_black", 0.2)
	S.sweep(k, xf, path, [[o * -0.05, 0.14], [0.0, 0.18], [0.0, 0.92], [o * -0.05, 0.98]], "club_channel", 0.04, 0.12, o * 0.03, 1)
	S.sweep(k, xf, path, [[o * 0.03, 0.03], [o * 0.045, 0.045], [o * 0.03, 0.06]], "club_glow_a", 0.2)
	S.sweep(k, xf, path, [[o * 0.12, 1.02], [o * 0.15, 1.03], [o * 0.15, 1.045], [o * 0.12, 1.05]], "club_glow_warm", 0.2)
	S.sweep(k, xf, path, [[o * -0.05, 1.05], [o * 0.18, 1.05], [o * 0.205, 1.065], [o * 0.205, 1.095], [o * 0.18, 1.11], [o * -0.45, 1.11]], "club_stone", 0.2)
	k.box_xf(xf * Transform3D(Basis(), Vector3(-0.06 * g, 1.1, len * 0.5)), Vector3(0.6, 0.02, len - 0.1), "club_stone", false)
	k.box_xf(xf * Transform3D(Basis(), Vector3(-0.3 * g, 0.9, len * 0.5)), Vector3(0.3, 0.03, len - 0.4), "steel", false)
	S.tube(k, xf * Vector3(0.62 * g, 0.2, 0.3), xf * Vector3(0.62 * g, 0.2, len - 0.3), 0.022, "club_brass", 8)
	var z := 0.6
	while z < len - 0.3:
		S.tube(k, xf * Vector3(0.36 * g, 0.2, z), xf * Vector3(0.62 * g, 0.2, z), 0.014, "club_brass", 6)
		z += 1.4
	S.solid(k, xf * Transform3D(Basis(), Vector3(0, 0.55, len * 0.5)), Vector3(0.8, 1.1, len))
	# taps, a bar mat, a tray of glasses
	for t: float in [0.3, 0.72]:
		S.tube(k, xf * Vector3(-0.12 * g, 1.11, len * t), xf * Vector3(-0.12 * g, 1.42, len * t), 0.03, "chrome", 12)
		for i: int in [-1, 0, 1]:
			S.tube(k, xf * Vector3(-0.12 * g, 1.38, len * t + i * 0.12), xf * Vector3(0.0, 1.36, len * t + i * 0.12), 0.012, "chrome", 6)
			S.lathe(k, xf * Transform3D(Basis(), Vector3(-0.12 * g, 1.42, len * t + i * 0.12)), [[0.012, 0.0], [0.018, 0.05], [0.022, 0.16], [0.0, 0.18]], ["club_velvet_red", "club_brass", "club_black"][i + 1], 8)
		S.tube(k, xf * Vector3(-0.12 * g, 1.38, len * t - 0.16), xf * Vector3(-0.12 * g, 1.38, len * t + 0.16), 0.022, "chrome", 8)


const BOTTLES := [
	[[0.036, 0.0], [0.038, 0.01], [0.038, 0.17], [0.03, 0.205], [0.014, 0.235], [0.013, 0.29], [0.0, 0.29]],
	[[0.044, 0.0], [0.046, 0.01], [0.046, 0.12], [0.036, 0.155], [0.015, 0.175], [0.015, 0.235], [0.0, 0.235]],
	[[0.032, 0.0], [0.033, 0.01], [0.033, 0.2], [0.014, 0.25], [0.013, 0.33], [0.0, 0.33]],
	[[0.03, 0.0], [0.05, 0.04], [0.05, 0.09], [0.02, 0.15], [0.016, 0.22], [0.0, 0.22]]]


static func _bottle(k: LandmarkKit, p: Vector3, rng: RandomNumberGenerator) -> void:
	var i := rng.randi() % 4
	var mat: String = ["glass_green", "glass_amber", "glass_clear", "club_glass_blue", "glass_amber", "club_glass_rose"][rng.randi() % 6]
	S.lathe(k, Transform3D(Basis(), p), BOTTLES[i], mat, 8)
	var r := float(BOTTLES[i][2][0]) + 0.001
	S.lathe(k, Transform3D(Basis(), p), [[r, 0.05], [r, 0.11]], ["club_label", "club_brass", "club_velvet_red"][rng.randi() % 3], 8)


# Lit shelves full of bottles with a mirror behind; a -> b along the wall, shelves face +x (away from a wall at -x).
static func _backbar(k: LandmarkKit, a: Vector3, b: Vector3, rng: RandomNumberGenerator, h: float) -> void:
	var len := b.z - a.z
	var x := a.x
	var mid := (a.z + b.z) * 0.5
	S.soft_box(k, Transform3D(Basis(), Vector3(x, a.y + 0.45, mid)), Vector3(0.55, 0.9, len), 0.02, "club_black")
	k.box(Vector3(x, a.y + 0.92, mid), Vector3(0.6, 0.04, len + 0.04), "club_stone", 0.0, false)
	S.solid(k, Transform3D(Basis(), Vector3(x, a.y + 0.6, mid)), Vector3(0.55, 1.2, len))
	k.box(Vector3(x - 0.24, a.y + 0.94 + h * 0.5 - 0.1, mid), Vector3(0.02, h - 0.2, len), "club_smoke_mirror", 0.0, false)
	var bays := maxi(2, roundi(len / 1.9))
	for i in bays + 1:
		S.soft_box(k, Transform3D(Basis(), Vector3(x - 0.08, a.y + 0.94 + (h - 0.1) * 0.5, a.z + len * i / bays)), Vector3(0.34, h - 0.1, 0.07), 0.012, "club_brass")
	for s in 3:
		var sy := a.y + 0.94 + s * 0.52 + (0.0 if s == 0 else 0.06)
		if s > 0:
			k.box(Vector3(x - 0.1, sy - 0.012, mid), Vector3(0.28, 0.016, len), "club_glass_shelf", 0.0, false)
		k.box(Vector3(x + 0.035, sy - 0.022, mid), Vector3(0.012, 0.012, len), "club_glow_warm", 0.0, false)
		k.box(Vector3(x - 0.225, sy + 0.24, mid), Vector3(0.006, 0.03, len - 0.1), "club_glow_c", 0.0, false)
		var z := a.z + 0.14
		while z < b.z - 0.12:
			if absf(fposmod((z - a.z) / (len / bays) + 0.5, 1.0) - 0.5) * len / bays > 0.09 and rng.randf() < 0.86:
				_bottle(k, Vector3(x - 0.12 + rng.randf_range(-0.035, 0.035), sy, z), rng)
				if rng.randf() < 0.35:
					_bottle(k, Vector3(x - 0.02, sy, z + 0.05), rng)
			z += rng.randf_range(0.1, 0.15)
	S.soft_box(k, Transform3D(Basis(), Vector3(x - 0.05, a.y + 0.94 + h, mid)), Vector3(0.5, 0.16, len + 0.1), 0.03, "club_black")
	_strip(k, Vector3(x + 0.19, a.y + 0.84 + h, a.z), Vector3(x + 0.19, a.y + 0.84 + h, b.z), "club_glow_a")


static func _stool(k: LandmarkKit, xf: Transform3D) -> void:
	S.lathe(k, xf, [[0.21, 0.0], [0.21, 0.015], [0.06, 0.04], [0.028, 0.08], [0.028, 0.66]], "club_brass", 14)
	S.lathe(k, xf, [[0.16, 0.285], [0.172, 0.3], [0.16, 0.315], [0.148, 0.3], [0.16, 0.285]], "club_brass", 16)
	for a in 3:
		var d := Vector3(cos(a * TAU / 3), 0, sin(a * TAU / 3))
		S.tube(k, xf * (d * 0.02 + Vector3.UP * 0.3), xf * (d * 0.16 + Vector3.UP * 0.3), 0.008, "club_brass", 5)
	S.lathe(k, xf, [[0.15, 0.655], [0.185, 0.67], [0.195, 0.7], [0.185, 0.735], [0.14, 0.755], [0.0, 0.76]], "club_velvet_red", 16)


# Pleated velvet booth: a horseshoe of radius r (seat front), open towards -z, with its table and lamp.
static func _booth(k: LandmarkKit, xf: Transform3D, r: float, spread: float, mat: String) -> void:
	var path := S.arc(Vector2.ZERO, r * 0.72, 90 + spread, 90 - spread, 30)
	S.sweep(k, xf, path, SOFA, mat, 0.045, 0.15, 0.022, 6)
	S.sweep(k, xf, path, [[0.785, 0.0], [0.79, 0.9], [0.77, 0.965]], "club_black", 0.12)
	S.sweep(k, xf, path, [[0.79, 0.05], [0.8, 0.06], [0.79, 0.08]], "club_glow_b", 0.12)
	for e: float in [90 + spread, 90 - spread]:  # the arms' ends
		var d := Vector2(cos(deg_to_rad(e)), sin(deg_to_rad(e)))
		var c := d * (r * 0.72 + 0.39)
		S.soft_box(k, xf * Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)), Vector3(c.x, 0.36, c.y)), Vector3(0.82, 0.72, 0.16), 0.06, mat)
	var n := 7
	for i in n:
		var a := deg_to_rad(lerpf(90 + spread, 90 - spread, (i + 0.5) / n))
		var q := Vector3(cos(a), 0, sin(a)) * (r * 0.72 + 0.42)
		S.solid(k, xf * Transform3D(Basis(Vector3.UP, -a + PI * 0.5), q + Vector3.UP * 0.3), Vector3(0.62, 0.6, 0.72))


static func _sofa(k: LandmarkKit, xf: Transform3D, w: float, mat: String) -> void:
	var h := w * 0.5
	S.sweep(k, xf, PackedVector2Array([Vector2(h - 0.1, -0.36), Vector2(-h + 0.1, -0.36)]), SOFA.map(func(p: Array) -> Array: return [-float(p[0]), p[1]]), mat, 0.045, 0.16, -0.022, 6)
	for s: float in [-1.0, 1.0]:
		S.soft_box(k, _at(xf, s * (h - 0.09), 0.32, 0.02), Vector3(0.2, 0.62, 0.8), 0.07, mat)
	S.soft_box(k, _at(xf, 0, 0.45, 0.42), Vector3(w - 0.1, 0.9, 0.05), 0.02, "club_black")
	S.solid(k, _at(xf, 0, 0.3, 0.03), Vector3(w, 0.6, 0.82))


static func _tub(k: LandmarkKit, xf: Transform3D, mat: String) -> void:
	var arc := S.arc(Vector2.ZERO, 0.27, 210, -30, 22)
	S.sweep(k, xf, arc, [[0.0, 0.36], [0.02, 0.5], [0.05, 0.68], [0.08, 0.735], [0.13, 0.75], [0.17, 0.72], [0.18, 0.6], [0.14, 0.18], [0.1, 0.14]], mat, 0.04, 0.1, 0.012, 2)
	S.lathe(k, xf, [[0.0, 0.2], [0.27, 0.2], [0.3, 0.24], [0.3, 0.38], [0.27, 0.435], [0.2, 0.455], [0.0, 0.46]], mat, 20)
	S.lathe(k, xf, [[0.24, 0.0], [0.24, 0.015], [0.04, 0.03], [0.035, 0.2]], "club_brass", 14)
	S.solid(k, _at(xf, 0, 0.25, 0.05), Vector3(0.62, 0.5, 0.62))


static func glass(k: LandmarkKit, p: Vector3, i: int) -> void:
	var xf := Transform3D(Basis(), p)
	match i % 4:
		0:  # tumbler
			S.lathe(k, xf, [[0.032, 0.0], [0.037, 0.09]], "club_glass", 10)
			S.lathe(k, xf, [[0.0, 0.008], [0.031, 0.008], [0.034, 0.05], [0.0, 0.05]], "glass_amber", 8)
		1:  # cocktail glass
			S.lathe(k, xf, [[0.034, 0.0], [0.03, 0.006], [0.004, 0.012], [0.004, 0.09], [0.052, 0.15]], "club_glass", 12)
			S.lathe(k, xf, [[0.006, 0.098], [0.042, 0.14], [0.0, 0.14]], "club_glass_rose", 10)
		2:  # bottle
			S.lathe(k, xf, [[0.03, 0.0], [0.03, 0.13], [0.013, 0.17], [0.013, 0.23], [0.0, 0.23]], "glass_amber", 8)
			S.lathe(k, xf, [[0.0305, 0.04], [0.0305, 0.1]], "club_label", 8)
		_:  # highball
			S.lathe(k, xf, [[0.028, 0.0], [0.031, 0.14]], "club_glass", 10)
			S.lathe(k, xf, [[0.0, 0.006], [0.027, 0.006], [0.029, 0.11], [0.0, 0.11]], "club_glass_blue", 8)


static func _table(k: LandmarkKit, xf: Transform3D, r: float, h: float, lamp: bool, rng: RandomNumberGenerator, drinks: bool) -> void:
	S.lathe(k, xf, [[r * 0.62, 0.0], [r * 0.62, 0.015], [r * 0.2, 0.04], [0.03, 0.09], [0.03, h - 0.08], [r * 0.3, h - 0.04]], "club_brass", 18)
	S.lathe(k, xf, [[0.0, h - 0.04], [r, h - 0.04], [r + 0.012, h - 0.02], [r, h], [0.0, h]], "club_stone", 28)
	S.solid(k, _at(xf, 0, h * 0.5, 0), Vector3(r * 1.3, h, r * 1.3))
	if lamp:
		S.lathe(k, _at(xf, 0, h, 0), [[0.045, 0.0], [0.045, 0.012], [0.01, 0.02], [0.01, 0.13]], "club_brass", 10)
		S.lathe(k, _at(xf, 0, h, 0), [[0.065, 0.12], [0.075, 0.13], [0.04, 0.23], [0.0, 0.235]], "club_glow_lamp", 14)
	if drinks:
		var n := 3
		for i in n:
			var a := rng.randf() * 0.8 + TAU * i / n
			glass(k, xf * (Vector3(cos(a), 0, sin(a)) * r * rng.randf_range(0.5, 0.75) + Vector3.UP * h), rng.randi() % 4)


# A bass stack on the floor and, with fly > 0, a curved line array hanging at that height.
static func _speakers(k: LandmarkKit, xf: Transform3D, subs: int, fly: float) -> void:
	for i in subs:
		var c := _at(xf, 0, 0.36 + i * 0.72, 0)
		S.soft_box(k, c, Vector3(1.1, 0.7, 0.75), 0.02, "club_cab")
		for s: float in [-0.26, 0.26]:
			_cone(k, c * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(s, 0, -0.378)), 0.22)
	if subs > 0:
		S.solid(k, _at(xf, 0, subs * 0.36, 0), Vector3(1.1, subs * 0.72, 0.75))
	if fly > 0.0:
		var yy := fly
		var z := 0.0
		for i in 6:
			var tilt := 0.06 * i * i * 0.35
			var c := _at(xf, 0, yy, z) * Transform3D(Basis(Vector3.RIGHT, tilt), Vector3.ZERO)
			S.soft_box(k, c, Vector3(0.95, 0.27, 0.42), 0.02, "club_cab")
			for s: float in [-0.3, 0.3]:
				_cone(k, c * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(s, 0, -0.212)), 0.1)
			k.box_xf(c * Transform3D(Basis(), Vector3(0, 0, -0.213)), Vector3(0.24, 0.16, 0.01), "club_brass", false)
			yy -= 0.28 * cos(tilt)
			z += 0.28 * sin(tilt) * 0.5
		for s: float in [-0.35, 0.35]:
			S.tube(k, xf * Vector3(s, fly + 0.13, 0), xf * Vector3(s, 7.55 - xf.origin.y, 0), 0.012, "steel", 5)


static func _cone(k: LandmarkKit, xf: Transform3D, r: float) -> void:
	S.lathe(k, xf, [[r, 0.0], [r * 1.02, 0.012], [r * 0.93, 0.02], [r * 0.86, 0.004]], "club_rubber", 20)
	S.lathe(k, xf, [[r * 0.86, 0.004], [r * 0.35, -0.05], [r * 0.28, -0.035], [0.0, -0.022]], "club_cone", 20)


# Square lattice truss between two points.
static func _truss(k: LandmarkKit, a: Vector3, b: Vector3, w: float) -> void:
	var d := (b - a).normalized()
	var s := Vector3(d.z, 0, -d.x) * w * 0.5
	var u := Vector3.UP * w * 0.5
	var c := [s + u, -s + u, -s - u, s - u]
	for i in 4:
		S.tube(k, a + c[i], b + c[i], 0.024, "steel", 6)
	var n := maxi(2, roundi(a.distance_to(b) / 0.4))
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		for e in 4:
			var f0: Vector3 = c[e]
			var f1: Vector3 = c[(e + 1) % 4]
			S.tube(k, p + (f0 if i % 2 else f1), q + (f1 if i % 2 else f0), 0.01, "steel", 4)
	for t: float in [0.12, 0.88]:
		S.tube(k, a.lerp(b, t) + u, Vector3(a.lerp(b, t).x, 7.6, a.lerp(b, t).z), 0.008, "steel", 4)


# Heavy cloth in folds.
static func _drape(k: LandmarkKit, a: Vector3, b: Vector3, h: float, mat: String) -> void:
	S.sweep(k, Transform3D(Basis(), Vector3(0, a.y, 0)), PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, b.z)]),
		[[0.05, 0.02], [0.02, h * 0.35], [-0.01, h * 0.7], [-0.02, h]], mat, 0.022, 0.13, 0.09)
	S.tube(k, a + Vector3.UP * (h + 0.02), b + Vector3.UP * (h + 0.02), 0.02, "club_brass", 8)


# Glass balustrade with a brass rail; a light line along the floor edge.
static func _rail(k: LandmarkKit, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var xf := Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), (a + b) * 0.5)
	var len := d.length()
	k.box_xf(xf * Transform3D(Basis(), Vector3(0, 0.53, 0)), Vector3(0.016, 0.86, len - 0.06), "club_glass", false)
	S.tube(k, a + Vector3.UP * 1.04, b + Vector3.UP * 1.04, 0.026, "club_brass", 10)
	var n := maxi(1, roundi(len / 1.7))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		S.tube(k, p, p + Vector3.UP * 1.04, 0.016, "club_brass", 8)
		S.lathe(k, Transform3D(Basis(), p), [[0.045, 0.0], [0.045, 0.01], [0.016, 0.03]], "club_brass", 10)
	S.solid(k, xf * Transform3D(Basis(), Vector3(0, 0.53, 0)), Vector3(0.08, 1.06, len))


static func _ropes(k: LandmarkKit, pts: Array, y: float) -> void:
	for i in pts.size():
		var p := Vector3(pts[i][0], y, pts[i][1])
		S.lathe(k, Transform3D(Basis(), p), [[0.16, 0.0], [0.16, 0.02], [0.05, 0.05], [0.022, 0.08], [0.022, 0.88], [0.035, 0.9], [0.035, 0.94], [0.0, 0.985]], "club_brass", 14)
		if i + 1 < pts.size() and not (pts[i].size() > 2):
			var q := Vector3(pts[i + 1][0], y, pts[i + 1][1])
			var last := p + Vector3.UP * 0.86
			for j in range(1, 11):
				var t := j / 10.0
				var c := p.lerp(q, t) + Vector3.UP * (0.86 - 0.26 * sin(PI * t))
				S.tube(k, last, c, 0.022, "club_velvet_red", 7)
				last = c


# Canopy over the door, bulbs all along its edge (their own material, chased by the shader), lit underside.
static func _canopy(k: LandmarkKit, xf: Transform3D, f: Dictionary) -> void:
	var w := float(f.size[0]); var d := float(f.size[1]); var y := float(f.y)
	S.soft_box(k, _at(xf, 0, y, -d * 0.5), Vector3(w, 0.42, d), 0.08, "club_black")
	k.box_xf(_at(xf, 0, y - 0.215, -d * 0.5), Vector3(w - 0.3, 0.01, d - 0.3), "club_glow_warm", false)
	for e: float in [y - 0.17, y + 0.17]:
		var n := int((w + 2.0 * d) / 0.17)
		for i in n:
			var s := (i + 0.5) / n * (w + 2.0 * d)
			var p := Vector3(-w * 0.5 - 0.01, e, -s) if s < d else (Vector3(-w * 0.5 + s - d, e, -d - 0.01) if s < d + w else Vector3(w * 0.5 + 0.01, e, -d + (s - d - w)))
			S.lathe(k, _at(xf, p.x, p.y - 0.03, p.z), [[0.012, 0.0], [0.03, 0.02], [0.03, 0.04], [0.0, 0.06]], "club_bulb_a" if i % 2 else "club_bulb_b", 6)


static func _pendant(k: LandmarkKit, p: Vector3, y: float, top: float) -> void:
	S.tube(k, p + Vector3.UP * (y + 0.2), p + Vector3.UP * top, 0.005, "club_black", 4)
	S.lathe(k, Transform3D(Basis(), p + Vector3.UP * y), [[0.15, 0.0], [0.155, 0.01], [0.11, 0.1], [0.04, 0.18], [0.02, 0.24]], "club_brass", 16)
	S.lathe(k, Transform3D(Basis(), p + Vector3.UP * y), [[0.0, -0.035], [0.035, -0.02], [0.05, 0.015], [0.035, 0.05]], "club_glow_lamp", 10)


static func _panel(k: LandmarkKit, a: Vector3, b: Vector3, y0: float, h: float, mat: String) -> void:
	var o := Transform3D(Basis(), Vector3(0, a.y, 0))
	S.sweep(k, o, PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, b.z)]), [[0.0, y0], [0.05, y0 + 0.05], [0.06, y0 + h * 0.5], [0.05, y0 + h - 0.05], [0.0, y0 + h]], mat, 0.045, 0.22, 0.03, 1)


static func _frame(k: LandmarkKit, a: Vector3, b: Vector3, y0: float, h: float) -> void:
	for y: float in [y0, y0 + h]:
		k.box((a + b) * 0.5 + Vector3.UP * y, Vector3(a.distance_to(b) + 0.16, 0.08, 0.14), "club_black", 0.0, false)
	for p: Vector3 in [a, b]:
		k.box(p + Vector3.UP * (y0 + h * 0.5), Vector3(0.08, h, 0.14), "club_black", 0.0, false)


static func _floor_frame(k: LandmarkKit, xf: Transform3D, size: Array) -> void:
	var w := float(size[0]); var d := float(size[1])
	for s: float in [-1.0, 1.0]:
		S.soft_box(k, _at(xf, s * (w * 0.5 + 0.05), 0.012, 0), Vector3(0.1, 0.03, d + 0.2), 0.012, "club_brass")
		S.soft_box(k, _at(xf, 0, 0.012, s * (d * 0.5 + 0.05)), Vector3(w + 0.2, 0.03, 0.1), 0.012, "club_brass")


# A brass urn with dry prairie grass, lit from below: the only plants that still come for free.
static func _plinth(k: LandmarkKit, xf: Transform3D, rng: RandomNumberGenerator) -> void:
	S.soft_box(k, _at(xf, 0, 0.35, 0), Vector3(0.34, 0.7, 0.34), 0.02, "club_black")
	S.lathe(k, _at(xf, 0, 0.7, 0), [[0.07, 0.0], [0.09, 0.02], [0.14, 0.12], [0.13, 0.22], [0.08, 0.29], [0.1, 0.33]], "club_brass", 16)
	S.solid(k, _at(xf, 0, 0.5, 0), Vector3(0.36, 1.0, 0.36))
	for i in 26:
		var a := rng.randf() * TAU
		var o := Vector3(cos(a), 0, sin(a))
		var p0 := xf * (o * 0.05 + Vector3.UP * 1.0)
		var p1 := p0 + o * rng.randf_range(0.05, 0.28) + Vector3.UP * rng.randf_range(0.45, 0.85)
		S.tube(k, p0, p1, 0.004, "club_grass", 3)
		if i % 3 == 0:
			S.lathe(k, Transform3D(Basis(), p1 - Vector3.UP * 0.06), [[0.0, 0.0], [0.016, 0.05], [0.013, 0.12], [0.0, 0.16]], "club_grass", 5)


# Paper specks and a few streamers on the floor between two corners.
static func _confetti(k: LandmarkKit, a: Vector3, b: Vector3, n: int, rng: RandomNumberGenerator) -> void:
	for i in n:
		var p := Vector3(rng.randf_range(a.x, b.x), a.y + 0.008 + rng.randf() * 0.004, rng.randf_range(a.z, b.z))
		var u := Vector3(cos(rng.randf() * TAU), 0, 0)
		u.z = sqrt(maxf(0.0, 1.0 - u.x * u.x))
		var v := Vector3(-u.z, 0, u.x)
		var s := rng.randf_range(0.009, 0.017)
		var l := s * (1.0 if i % 9 else 7.0)
		var up := Vector3(rng.randf_range(-0.4, 0.4), 1, rng.randf_range(-0.4, 0.4)).normalized()
		S.quad(k, [p - u * l - v * s * 0.6, p + u * l - v * s * 0.6, p + u * l + v * s * 0.6, p - u * l + v * s * 0.6], [up, up, up, up],
			["club_velvet_red", "club_brass", "club_paper", "club_foil"][i % 4])


static func _bucket(k: LandmarkKit, xf: Transform3D, f: Dictionary, rng: RandomNumberGenerator) -> void:
	var q := xf * Transform3D(Basis(), Vector3(0, float(f.y), 0))
	S.lathe(k, q, [[0.07, 0.0], [0.075, 0.01], [0.1, 0.2], [0.108, 0.21], [0.1, 0.215], [0.092, 0.19]], "chrome", 18)
	S.lathe(k, q, [[0.0, 0.17], [0.095, 0.165]], "club_glass_shelf", 12)
	var b := q * Transform3D(Basis(Vector3(0.6, 0, 0.8), 0.35), Vector3(0.02, 0.06, 0))
	S.lathe(k, b, [[0.04, 0.0], [0.041, 0.16], [0.03, 0.21], [0.015, 0.25], [0.015, 0.33], [0.0, 0.33]], "glass_green", 10)
	S.lathe(k, b, [[0.0155, 0.26], [0.0165, 0.33], [0.0, 0.335]], "club_brass", 10)


# A coat on a hanger or thrown over a back: shoulders and hanging folds, w wide.
static func _coat(k: LandmarkKit, xf: Transform3D, mat: String, h: float) -> void:
	for s: float in [-1.0, 1.0]:
		S.sweep(k, xf, PackedVector2Array([Vector2(-0.23 * s, 0.0), Vector2(0.23 * s, 0.0)]), [[0.07, -h], [0.08, -h * 0.5], [0.085, -0.1], [0.05, -0.02], [0.0, 0.0]], mat, 0.025, 0.115, 0.022)


static func _coats(k: LandmarkKit, a: Vector3, b: Vector3, n: int, y: float, rng: RandomNumberGenerator) -> void:
	S.tube(k, a + Vector3.UP * y, b + Vector3.UP * y, 0.018, "chrome", 8)
	for p: Vector3 in [a, b]:
		S.tube(k, p, p + Vector3.UP * y, 0.02, "chrome", 8)
	var d := (b - a).normalized()
	for i in n:
		if i % 5 == 3:
			continue  # an empty hanger's gap
		var p := a.lerp(b, (i + 0.5) / n) + Vector3.UP * (y - 0.09)
		var bs := Basis(Vector3.UP, atan2(d.x, d.z) + PI * 0.5 + rng.randf_range(-0.25, 0.25))
		_coat(k, Transform3D(bs * Basis(Vector3.UP, PI * 0.5), p), ["club_coat_a", "club_coat_b", "club_coat_c", "club_black"][rng.randi() % 4], rng.randf_range(0.7, 1.15))


# One lost high-heeled shoe.
static func _shoe(k: LandmarkKit, xf: Transform3D) -> void:
	S.soft_box(k, xf * Transform3D(Basis(), Vector3(0, 0.022, -0.075)), Vector3(0.075, 0.04, 0.11), 0.018, "club_foil")
	S.soft_box(k, xf * Transform3D(Basis(Vector3.RIGHT, 0.62), Vector3(0, 0.062, 0.03)), Vector3(0.06, 0.02, 0.15), 0.01, "club_foil")
	S.soft_box(k, xf * Transform3D(Basis(), Vector3(0, 0.125, 0.09)), Vector3(0.058, 0.055, 0.05), 0.018, "club_foil")
	S.lathe(k, xf * Transform3D(Basis(), Vector3(0, 0, 0.1)), [[0.006, 0.0], [0.007, 0.05], [0.018, 0.1]], "club_foil", 8)


static func _cashbox(k: LandmarkKit, xf: Transform3D, rng: RandomNumberGenerator) -> void:
	S.soft_box(k, xf * Transform3D(Basis(), Vector3(0, 0.05, 0)), Vector3(0.32, 0.1, 0.24), 0.012, "metal_dark")
	S.soft_box(k, xf * Transform3D(Basis(Vector3.RIGHT, -1.9), Vector3(0, 0.2, 0.17)), Vector3(0.32, 0.03, 0.24), 0.01, "metal_dark")
	for i in 7:
		k.box_xf(xf * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(-0.09 + 0.09 * (i % 3), 0.1 + i * 0.004, rng.randf_range(-0.03, 0.03))), Vector3(0.066, 0.003, 0.15), "club_note", false)
	for i in 9:
		S.lathe(k, xf * Transform3D(Basis(), Vector3(rng.randf_range(0.18, 0.32), 0.001, rng.randf_range(-0.12, 0.12))), [[0.014, 0.0], [0.014, 0.004], [0.0, 0.004]], "club_brass", 8)


# Outside: a sand bucket for the smokers, stubs round it, two crates to sit on.
static func _ashbin(k: LandmarkKit, xf: Transform3D, rng: RandomNumberGenerator) -> void:
	S.lathe(k, xf, [[0.15, 0.0], [0.2, 0.42], [0.21, 0.43], [0.19, 0.44], [0.18, 0.38], [0.0, 0.39]], "rust", 14)
	for i in 14:
		var inn := i < 6
		var r := rng.randf_range(0.02, 0.14) if inn else rng.randf_range(0.25, 0.9)
		var t := rng.randf() * TAU
		k.box_xf(xf * Transform3D(Basis(Vector3.UP, t * 3.0) * Basis(Vector3.RIGHT, 1.1 if inn else 0.0), Vector3(cos(t) * r, 0.41 if inn else 0.006, sin(t) * r)), Vector3(0.008, 0.008, 0.05), "club_paper", false)
