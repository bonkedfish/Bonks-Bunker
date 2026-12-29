# PlaceClubYard - D-227 the grounds of the Kearney Country Club: club_pier (gate post with lamp and plate), club_irongate, club_booth (guard hut), club_boom, club_lamp (lantern post),
# club_hedge, club_wall (dry stone retaining wall), club_paving, club_flags (natural stone), club_golfer (bronze man on his fountain), club_board (painted boards with words),
# club_pool (drained kidney in a ground hole), club_wading, club_court (tennis), club_fence, club_parasol, club_cart (golf cart), club_net (practice cage), club_ball_machine, club_balls,
# club_steps, club_barrier (cart tracks and furniture as a barricade), club_scarecrow (a dummy in golf clothes). Front = -z, y 0 = ground, zone "out".
# Depends on: PlaceMesh, club_front.gd (white rail).
extends RefCounted

const WHITE := [0.78, 0.76, 0.69]
const GREEN := [0.10, 0.20, 0.14]
const GOLD := Color(0.80, 0.68, 0.38)


static func add(r: PlaceMesh, name: String, o: Dictionary) -> bool:
	match name:
		"club_pier": _pier(r, o)
		"club_irongate": _irongate(r, o)
		"club_booth": _booth(r)
		"club_boom": _boom(r, o)
		"club_lamp": _lamp(r, o)
		"club_hedge": _hedge(r, o)
		"club_wall": _wall(r, o)
		"club_paving": _paving(r, o)
		"club_golfer": _golfer(r)
		"club_board": _board(r, o)
		"club_pool": _pool(r, o)
		"club_wading": _wading(r, o)
		"club_court": _court(r, o)
		"club_fence": _fence(r, o)
		"club_parasol": _parasol(r, o)
		"club_cart": cart(r, o)
		"club_net": _net(r, o)
		"club_ball_machine": ball_machine(r, o)
		"club_balls": balls(r, Vector3.ZERO, float(o.get("rad", 1.0)), int(o.get("n", 20)))
		"club_steps": _steps(r, o)
		_: return false
	r.plain()
	return true


# --- the gate -----------------------------------------------------------------------------------------------------------
static func _pier(r: PlaceMesh, o: Dictionary) -> void:
	var h := float(o.get("h", 2.5)); var w := 0.95
	r.c3([0.62, 0.57, 0.47], 0.03)
	for f: Array in [["x", -w * 0.5, -1.0], ["x", w * 0.5, 1.0], ["z", -w * 0.5, -1.0], ["z", w * 0.5, 1.0]]:
		r.wface(f, -w * 0.5, w * 0.5, -0.6, h, 0.0, "ledgestone")
	r.c3([0.60, 0.57, 0.50])
	r.soft(Vector3(0, h + 0.07, 0), Vector3(w + 0.24, 0.15, w + 0.24), 0.03, "stone")
	r.soft(Vector3(0, h + 0.20, 0), Vector3(w - 0.1, 0.12, w - 0.1), 0.03, "stone")
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h + 0.3, w))
	r.tint(0.08)
	r.pipe(Vector3(0, h + 0.25, 0), Vector3(0, h + 0.42, 0), 0.05, "iron", 8)
	for i in 6:
		var q := Vector3(sin(i * PI / 3.0), 0, cos(i * PI / 3.0))
		r.pipe(Vector3(0, h + 0.42, 0) + q * 0.12, Vector3(0, h + 0.92, 0) + q * 0.19, 0.012, "iron", 4)
	r.turned(Vector3(0, h + 0.92, 0), [[0.24, 0.0], [0.22, 0.05], [0.08, 0.18], [0.03, 0.24], [0.0, 0.30]], "iron", 6)
	r.plain()
	r.turned(Vector3(0, h + 0.44, 0), [[0.0, 0.0], [0.11, 0.0], [0.17, 0.46], [0.0, 0.46]], "lamp" if bool(o.get("lit", true)) else "glass", 6)
	if o.has("text"):
		r.c3(GREEN)
		r.soft(Vector3(0, h * 0.62, -w * 0.5 - 0.02), Vector3(0.78, 0.62, 0.05), 0.02, "paint")
		r.fit = 0.70
		var y := h * 0.62 + 0.16
		for t in str(o.text).split("|"):
			r.word(t, "oswald", 0.15, Vector3(0, y, -w * 0.5 - 0.05), 180.0, GOLD, -1.0, 0.015)
			y -= 0.18
		r.fit = 0.0


# One leaf of the drive's gate, w wide from the hinge at 0 along +x, standing where it was pushed; it can't be shut any more.
static func _irongate(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 3.0)); var s := float(o.get("dir", 1.0)); var tilt := float(o.get("tilt", 0.0))
	r.push(Vector3.ZERO, 0, 0, tilt)
	r.tint(0.10)
	var top := func(x: float) -> float: return 1.55 + 0.55 * sin(PI * 0.5 * x / w)
	for x: float in [0.0, w]:
		r.box(Vector3(s * x - 0.03, 0.08, -0.03), Vector3(s * x + 0.03, top.call(x) + 0.12, 0.03), "iron")
	for y: float in [0.18, 1.05]:
		r.box(Vector3(minf(0.0, s * w), y - 0.02, -0.02), Vector3(maxf(0.0, s * w), y + 0.02, 0.02), "iron")
	var n := int(w / 0.14)
	var pts := PackedVector3Array()
	for i in n + 1:
		var x := w * i / n
		pts.append(Vector3(s * x, top.call(x), 0))
		if i > 0 and i < n:
			r.pipe(Vector3(s * x, 0.18, 0), Vector3(s * x, top.call(x) + 0.14, 0), 0.010, "iron", 5)
			r.turned(Vector3(s * x, top.call(x) + 0.12, 0), [[0.022, 0.0], [0.028, 0.03], [0.0, 0.12]], "iron", 5)
	r.tube(pts, 0.018, "iron", 6)
	r.tint(0.55, 0.44, 0.22)
	r.push(Vector3(s * w * 0.5, 1.05, -0.03), 0, -90)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.27, 0.0], [0.27, 0.02], [0.22, 0.03], [0.0, 0.03]], "chrome", 22)
	r.pop()
	r.word("K C C", "oswald", 0.17, Vector3(s * w * 0.5, 1.05, -0.065), 180.0, Color(0.08, 0.10, 0.08), -1.0, 0.012)
	r.solid(Vector3(s * w * 0.5, 0.9, 0), Vector3(w, 1.8, 0.1))
	r.pop()


# The hut of the man who had the list: 1.9 x 1.9 m, hip roof, a hatch to the drive (-z).
static func _booth(r: PlaceMesh) -> void:
	r.c3(WHITE, 0.03)
	for s: float in [-0.95, 0.95]:
		for z: float in [-0.95, 0.95]:
			r.box(Vector3(s - 0.07, 0, z - 0.07), Vector3(s + 0.07, 2.35, z + 0.07), "paint")
	r.box(Vector3(-0.95, 0, -0.93), Vector3(0.95, 1.05, -0.86), "siding")
	r.box(Vector3(-0.93, 0, -0.95), Vector3(-0.86, 1.05, 0.95), "siding")
	r.box(Vector3(0.86, 0, -0.95), Vector3(0.93, 1.05, 0.95), "siding")
	r.box(Vector3(-0.95, 0, 0.86), Vector3(-0.15, 2.3, 0.93), "siding")
	r.box(Vector3(-0.95, 2.2, -0.95), Vector3(0.95, 2.4, 0.95), "paint")
	r.c3([0.40, 0.27, 0.17])
	r.soft(Vector3(0, 1.08, -0.98), Vector3(1.9, 0.05, 0.42), 0.015, "wood")
	r.c3([0.34, 0.33, 0.31], 0.04)
	var p := [Vector3(-1.3, 2.36, -1.3), Vector3(1.3, 2.36, -1.3), Vector3(1.3, 2.36, 1.3), Vector3(-1.3, 2.36, 1.3)]
	for i in 4:
		r.face([p[(i + 1) % 4], p[i], Vector3(0, 3.25, 0)], "shingle")
	r.c3(WHITE)
	r.face([p[0], p[1], p[2], p[3]], "plaster", true)
	r.solid(Vector3(0, 1.2, -0.9), Vector3(1.9, 2.4, 0.12))
	r.solid(Vector3(-0.9, 1.2, 0), Vector3(0.12, 2.4, 1.9))
	r.solid(Vector3(0.9, 1.2, 0), Vector3(0.12, 2.4, 1.9))
	r.solid(Vector3(-0.55, 1.2, 0.9), Vector3(0.8, 2.4, 0.12))
	r.push(Vector3(0.25, 1.11, -0.9), 8)
	r.tint(0.72, 0.69, 0.60)
	r.box(Vector3(-0.15, 0, -0.11), Vector3(0.15, 0.012, 0.11), "cloth")
	r.pop()


static func _boom(r: PlaceMesh, o: Dictionary) -> void:  # a post and a striped pole over the drive; up = how far it stands open (degrees)
	var w := float(o.get("w", 4.2))
	r.tint(0.34)
	r.soft(Vector3(0, 0.55, 0), Vector3(0.36, 1.1, 0.36), 0.03, "paint")
	r.solid(Vector3(0, 0.55, 0), Vector3(0.36, 1.1, 0.36))
	r.push(Vector3(0, 1.02, -0.22), 0, 0, float(o.get("angle", 62)))
	for i in int(w / 0.5):
		r.c3([0.62, 0.10, 0.08] if i % 2 == 0 else [0.78, 0.76, 0.70], 0.05)
		r.box(Vector3(i * 0.5, -0.05, -0.02), Vector3(i * 0.5 + 0.5, 0.05, 0.02), "paint")
	r.tint(0.2)
	r.box(Vector3(-0.7, -0.12, -0.05), Vector3(-0.2, 0.12, 0.05), "iron")
	r.pop()


static func _lamp(r: PlaceMesh, o: Dictionary) -> void:
	var h := float(o.get("h", 3.2))
	r.push(Vector3.ZERO, 0, 0, float(o.get("lean", 0.0)))
	r.tint(0.09)
	r.turned(Vector3(0, -0.2, 0), [[0.20, 0.0], [0.20, 0.32], [0.12, 0.40], [0.10, 0.95], [0.055, 1.05], [0.045, h], [0.09, h + 0.02], [0.05, h + 0.08], [0.05, h + 0.2]], "iron", 10)
	for i in 4:
		var q := Vector3(sin((i + 0.5) * PI * 0.5), 0, cos((i + 0.5) * PI * 0.5))
		r.pipe(Vector3(0, h + 0.02, 0) + q * 0.10, Vector3(0, h + 0.50, 0) + q * 0.19, 0.012, "iron", 4)
	r.turned(Vector3(0, h + 0.50, 0), [[0.26, 0.0], [0.22, 0.05], [0.06, 0.19], [0.02, 0.25], [0.0, 0.30]], "iron", 4)
	r.plain()
	r.turned(Vector3(0, h + 0.02, 0), [[0.0, 0.0], [0.09, 0.0], [0.16, 0.46], [0.0, 0.46]], "lamp" if bool(o.get("lit", false)) else "glass", 8)
	r.pop()
	r.solid(Vector3(0, h * 0.5, 0), Vector3(0.24, h, 0.24))


# A clipped hedge nobody clips any more: a leafy block w long, h high, t thick, shoots out of its top and sides, a bare patch here and there.
static func _hedge(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var h := float(o.get("h", 1.1)); var t := float(o.get("t", 0.8)); var step := float(o.get("fall", 0.0))  # fall: how much lower its +x end stands
	var green: Array = o.get("color", [0.15, 0.22, 0.09])
	var top := func(x: float, z: float) -> float: return h + 0.10 * sin(x * 3.1 + z * 2.0) + 0.06 * sin(x * 7.7) - step * (x / w + 0.5)
	r.c3([green[0] * 0.42, green[1] * 0.42, green[2] * 0.42], 0.1)  # the dark inside
	var n := maxi(1, roundi(w / 1.5))
	for i in n:
		var x0 := -w * 0.5 + w * i / n; var x1 := x0 + w / n
		var ym := minf(top.call(x0, 0.0), top.call(x1, 0.0)) - 0.12
		r.box(Vector3(x0, -0.4 - step, -t * 0.36), Vector3(x1, ym, t * 0.36), "cloth", false)
	var leaf := func(p: Vector3, nrm: Vector3, s: float) -> void:
		var a := nrm.cross(Vector3.UP if absf(nrm.y) < 0.8 else Vector3.RIGHT).normalized().rotated(nrm, r.rng.randf() * TAU)
		var up := (nrm * 0.5 + a * 0.85).normalized() * s; var side := nrm.cross(a).normalized() * s * 0.42
		var dead := r.rng.randf() < float(o.get("dead", 0.10))
		r.vary(Color(0.36, 0.26, 0.12) if dead else Color(green[0], green[1], green[2]) * r.rng.randf_range(0.75, 1.5), 0.2)
		r.face([p, p + up * 0.5 + side, p + up, p + up * 0.5 - side], "cloth", true)
	for i in int(w * (h * 2.0 + t) * float(o.get("dense", 42.0))):
		var x := r.rng.randf_range(-w * 0.5, w * 0.5); var u := r.rng.randf() * (h * 2.0 + t)
		if u < h * 2.0:
			var s := -1.0 if u < h else 1.0
			var y := fmod(u, h)
			leaf.call(Vector3(x, y - step * (x / w + 0.5), s * (t * 0.38 + 0.05 * sin(x * 5.0 + y * 6.0))), Vector3(0, 0.2, s).normalized(), r.rng.randf_range(0.09, 0.17))
		else:
			var z := r.rng.randf_range(-t * 0.42, t * 0.42)
			leaf.call(Vector3(x, top.call(x, z) - 0.10, z), Vector3(r.rng.randf_range(-0.3, 0.3), 1, r.rng.randf_range(-0.3, 0.3)).normalized(), r.rng.randf_range(0.10, 0.24))
	for i in int(w * 3.0):  # wild shoots
		var x := r.rng.randf_range(-w * 0.5, w * 0.5); var b := Vector3(x, top.call(x, 0.0) - 0.1, r.rng.randf_range(-t, t) * 0.3); var l := r.rng.randf_range(0.2, 0.55)
		var tip := b + Vector3(r.rng.randf_range(-0.14, 0.14), l, r.rng.randf_range(-0.14, 0.14))
		r.vary(Color(0.24, 0.19, 0.10), 0.2)
		r.pipe(b, tip, 0.006, "cloth", 3)
		for k in 4:
			leaf.call(b.lerp(tip, 0.35 + 0.2 * k), Vector3(r.rng.randf_range(-1, 1), 0.6, r.rng.randf_range(-1, 1)).normalized(), 0.12)
	r.solid(Vector3(0, h * 0.5 - 0.1 - step * 0.5, 0), Vector3(w, h + 0.1, t * 0.8))


# Retaining wall of dry stone, w long, h high over the lower ground at -z; the ground behind stands to its top. step = how much lower its foot goes.
static func _wall(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var h := float(o.get("h", 1.4)); var t := float(o.get("t", 0.45))
	r.c3([0.60, 0.55, 0.45], 0.03)
	r.wface(["x", -t * 0.5, -1.0], -w * 0.5, w * 0.5, -0.4, h, 0.0, "ledgestone")
	r.wface(["x", t * 0.5, 1.0], -w * 0.5, w * 0.5, -0.4, h, 0.0, "ledgestone")
	r.wface(["z", -w * 0.5, -1.0], -t * 0.5, t * 0.5, -0.4, h, 0.0, "ledgestone")
	r.wface(["z", w * 0.5, 1.0], -t * 0.5, t * 0.5, -0.4, h, 0.0, "ledgestone")
	var n := maxi(1, roundi(w / 0.9))
	for i in n:
		r.c3([0.58, 0.55, 0.48], 0.10)
		r.soft(Vector3(-w * 0.5 + (i + 0.5) * w / n, h + 0.03, 0), Vector3(w / n - 0.015, r.rng.randf_range(0.10, 0.15), t + r.rng.randf_range(0.08, 0.16)), 0.03, "stone", r.rng.randf_range(-1.5, 1.5))
	r.solid(Vector3(0, h * 0.5 - 0.1, 0), Vector3(w, h + 0.35, t))


static func _steps(r: PlaceMesh, o: Dictionary) -> void:  # up along +z: w wide, rise h over run d
	var w := float(o.get("w", 2.0)); var h := float(o.h); var d := float(o.d); var n := maxi(1, roundi(h / 0.16))
	for i in n:
		r.c3([0.58, 0.55, 0.48], 0.06)
		r.soft(Vector3(0, h * (i + 1) / n - 0.3, d * (i + 0.5) / n), Vector3(w, 0.6, d / n + 0.04), 0.02, "stone")
	var a := Vector3(0, 0, 0); var b := Vector3(0, h, d); var bs := Basis(Vector3.RIGHT, -atan2(h, d))
	r.k.box_xf(r.frame * Transform3D(bs, (a + b) * 0.5 - bs.y * 0.1), Vector3(w, 0.2, a.distance_to(b)), "", true)


# --- floors outside -----------------------------------------------------------------------------------------------------
static func _paving(r: PlaceMesh, o: Dictionary) -> void:  # rects [x0, z0, x1, z1] at y, mat stone_floor | brick | concrete; kerb = a border of another stone; not = holes
	var y := float(o.get("y", 0.05))
	var holes: Array = (o.get("not", []) as Array).map(func(q: Array) -> Rect2: return Rect2(q[0], q[1], float(q[2]) - float(q[0]), float(q[3]) - float(q[1])))
	for q: Array in o.rects:
		r.c3(o.get("color", [0.55, 0.52, 0.45]), 0.04)
		r.level(q, y, str(o.get("mat", "stone_floor")), holes)
		if holes.is_empty():
			r.k.block(r.frame * Vector3(q[0], -0.4, q[1]), r.frame * Vector3(q[2], y, q[3]), "")
		else:
			load("res://tools/landmarks/places/footprint.gd").slab(r.k, q, -0.4, y, holes)
		for f: Array in [["x", q[1], -1.0, q[0], q[2]], ["x", q[3], 1.0, q[0], q[2]], ["z", q[0], -1.0, q[1], q[3]], ["z", q[2], 1.0, q[1], q[3]]]:
			r.wquad([f[0], f[1], f[2]], f[3], f[4], y - 0.3, y, 0.0, "stone")
	for i in int(o.get("weeds", 0)):
		var q: Array = o.rects[r.rng.randi() % (o.rects as Array).size()]
		tuft(r, Vector3(r.rng.randf_range(q[0], q[2]), y, r.rng.randf_range(q[1], q[3])), r.rng.randf_range(0.1, 0.34))


static func tuft(r: PlaceMesh, p: Vector3, h: float) -> void:
	for i in 9:
		var a := r.rng.randf() * TAU; var out := Vector3(sin(a), 0, cos(a)) * h * r.rng.randf_range(0.2, 0.7)
		r.vary(Color(0.42, 0.36, 0.18) if r.rng.randf() < 0.5 else Color(0.24, 0.29, 0.11), 0.3)
		var side := Vector3(cos(a), 0, -sin(a)) * 0.012
		r.face([p - side, p + side, p + out + Vector3.UP * h * r.rng.randf_range(0.6, 1.0)], "cloth", true)


# --- the bronze founder, in the middle of the turning circle: a round basin, a plinth, a man at the end of his swing -----------------
static func _golfer(r: PlaceMesh) -> void:
	r.c3([0.62, 0.59, 0.51], 0.03)
	r.turned(Vector3.ZERO, [[2.55, -0.2], [2.55, 0.42], [2.62, 0.46], [2.62, 0.56], [2.18, 0.56], [2.18, 0.10], [0.0, 0.10]], "stone", 36)
	r.solid_round(Vector3.ZERO, 2.5, 0.5)
	r.tint(0.10, 0.12, 0.06)
	r.turned(Vector3(0, 0.12, 0), [[2.17, 0.0], [0.0, 0.004]], "glass_wet", 30)
	r.c3([0.60, 0.57, 0.50], 0.03)
	r.turned(Vector3(0, 0.1, 0), [[0.85, 0.0], [0.85, 0.18], [0.62, 0.24], [0.62, 1.10], [0.78, 1.18], [0.78, 1.32], [0.0, 1.32]], "stone", 8)
	r.solid(Vector3(0, 0.8, 0), Vector3(1.3, 1.6, 1.3))
	r.fit = 0.44
	for s: float in [0.0, 1.0]:
		r.push(Vector3.ZERO, 180.0 * s)
		r.c3([0.50, 0.40, 0.20])
		r.soft(Vector3(0, 0.80, -0.585), Vector3(0.46, 0.44, 0.03), 0.01, "chrome")
		var y := 0.92
		for t: String in ["THE FOUNDER", "1915", "HE PAID HIS DUES"]:
			r.word(t, "oswald", 0.07, Vector3(0, y, -0.605), 180.0, Color(0.07, 0.07, 0.05), -1.0, 0.006)
			y -= 0.12
		r.pop()
	r.fit = 0.0
	r.push(Vector3(0, 1.42, 0), 25)
	var B := func(a: Vector3, b: Vector3, ra: float, rb: float) -> void:
		r.vary(Color(0.22, 0.29, 0.23) if r.rng.randf() < 0.35 else Color(0.26, 0.19, 0.12), 0.10)
		var ax := (b - a).normalized(); var x := ax.cross(Vector3.FORWARD if absf(ax.z) < 0.9 else Vector3.RIGHT).normalized()
		var keep := r.frame
		r.frame = keep * Transform3D(Basis(x, ax, x.cross(ax)), a)
		var L := a.distance_to(b)
		r.turned(Vector3.ZERO, [[0.0, -ra * 0.6], [ra * 0.8, -ra * 0.3], [ra, 0.0], [lerpf(ra, rb, 0.5) * 1.05, L * 0.5], [rb, L], [rb * 0.8, L + rb * 0.3], [0.0, L + rb * 0.6]], "iron", 10)
		r.frame = keep
	r.tint(0.24, 0.18, 0.12)
	for q: Array in [[Vector3(-0.21, 0.05, 0.03), 12.0], [Vector3(0.20, 0.10, 0.0), -35.0]]:  # shoes, the right one up on its toe
		r.push(q[0], q[1], 0.0 if float(q[1]) > 0 else 40.0)
		r.soft(Vector3(0, 0.0, -0.06), Vector3(0.11, 0.10, 0.32), 0.04, "iron")
		r.pop()
	B.call(Vector3(-0.21, 0.08, 0.05), Vector3(-0.15, 0.54, 0.0), 0.055, 0.075)
	B.call(Vector3(-0.15, 0.54, 0.0), Vector3(-0.07, 0.98, 0.0), 0.10, 0.12)   # plus fours
	B.call(Vector3(0.20, 0.16, 0.03), Vector3(0.10, 0.58, -0.08), 0.055, 0.075)
	B.call(Vector3(0.10, 0.58, -0.08), Vector3(0.05, 0.98, 0.0), 0.10, 0.12)
	B.call(Vector3(0.0, 0.94, 0.0), Vector3(-0.03, 1.26, 0.0), 0.165, 0.165)
	B.call(Vector3(-0.03, 1.22, 0.0), Vector3(-0.05, 1.50, 0.0), 0.175, 0.15)
	B.call(Vector3(-0.05, 1.50, 0.0), Vector3(-0.06, 1.64, -0.02), 0.06, 0.055)
	B.call(Vector3(-0.06, 1.68, -0.03), Vector3(-0.05, 1.82, -0.02), 0.095, 0.085)
	r.tint(0.23, 0.18, 0.12)
	r.push(Vector3(-0.05, 1.86, -0.03), 90)  # flat cap
	r.soft(Vector3(0, 0.02, -0.03), Vector3(0.26, 0.07, 0.30), 0.03, "iron")
	r.pop()
	B.call(Vector3(0.12, 1.46, 0.0), Vector3(-0.05, 1.62, -0.24), 0.062, 0.05)
	B.call(Vector3(-0.05, 1.62, -0.24), Vector3(-0.24, 1.74, -0.10), 0.048, 0.04)
	B.call(Vector3(-0.22, 1.46, 0.0), Vector3(-0.38, 1.58, -0.12), 0.062, 0.05)
	B.call(Vector3(-0.38, 1.58, -0.12), Vector3(-0.27, 1.76, -0.08), 0.048, 0.04)
	r.tint(0.26, 0.20, 0.12)
	r.pipe(Vector3(-0.25, 1.75, -0.09), Vector3(0.62, 1.42, 0.40), 0.012, "iron", 6)
	r.soft(Vector3(0.66, 1.39, 0.42), Vector3(0.12, 0.07, 0.07), 0.02, "iron", 30)
	r.pop()
	r.vary(Color(0.42, 0.35, 0.20), 0.2)
	for i in 30:
		var a := r.rng.randf() * TAU; var d := sqrt(r.rng.randf()) * 2.0
		if d > 0.95:
			ball(r, Vector3(sin(a) * d, 0.13, cos(a) * d))


static func ball(r: PlaceMesh, p: Vector3) -> void:
	r.vary(Color(0.76, 0.75, 0.70), 0.05)
	r.turned(p, [[0.0, 0.0], [0.016, 0.005], [0.0215, 0.02], [0.016, 0.037], [0.0, 0.043]], "plastic", 7)


static func balls(r: PlaceMesh, at: Vector3, rad: float, n: int) -> void:
	for i in n:
		var a := r.rng.randf() * TAU; var d := sqrt(r.rng.randf()) * rad
		ball(r, at + Vector3(sin(a) * d, 0.0, cos(a) * d))


# --- words on boards ----------------------------------------------------------------------------------------------------
# lines "A|B|C", w x h, foot = posts of that height (0 = hangs on a wall at +z), paint "club" (green and gold) | "raider" (planks, marker), size = letter height.
static func _board(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.get("w", 1.4)); var h := float(o.get("h", 0.9)); var foot := float(o.get("foot", 1.0)); var y := float(o.get("y", foot + h * 0.5)); var club := str(o.get("paint", "club")) == "club"
	if foot > 0.0:
		for x: float in [-w * 0.42, w * 0.42]:
			r.c3(WHITE if club else [0.44, 0.33, 0.22], 0.05)
			r.box(Vector3(x - 0.05, -0.5, 0.0), Vector3(x + 0.05, foot + h + (0.12 if club else 0.0), 0.1), "paint" if club else "plank")
			if club:
				r.turned(Vector3(x, foot + h + 0.12, 0.05), [[0.05, 0.0], [0.07, 0.05], [0.0, 0.12]], "paint", 8)
		r.solid(Vector3(0, (foot + h) * 0.5, 0.05), Vector3(w, foot + h, 0.14))
	r.push(Vector3(0, y, -0.03), 0, 0, float(o.get("roll", 0.0 if club else r.rng.randf_range(-3, 3))))
	if club:
		r.c3(GREEN, 0.04)
		r.soft(Vector3.ZERO, Vector3(w, h, 0.05), 0.02, "paint")
		r.tint(0.60, 0.50, 0.28)
		for q: Array in [[-w * 0.5 + 0.04, h * 0.5 - 0.055, w * 0.5 - 0.04, h * 0.5 - 0.04], [-w * 0.5 + 0.04, -h * 0.5 + 0.04, w * 0.5 - 0.04, -h * 0.5 + 0.055], [-w * 0.5 + 0.04, -h * 0.5 + 0.04, -w * 0.5 + 0.055, h * 0.5 - 0.04], [w * 0.5 - 0.055, -h * 0.5 + 0.04, w * 0.5 - 0.04, h * 0.5 - 0.04]]:
			r.box(Vector3(q[0], q[1], -0.029), Vector3(q[2], q[3], -0.024), "paint")
	else:
		var n := maxi(2, roundi(h / 0.2))
		for i in n:
			r.vary(Color(0.50, 0.39, 0.27), 0.2)
			r.soft(Vector3(r.rng.randf_range(-0.04, 0.04), -h * 0.5 + (i + 0.5) * h / n, 0), Vector3(w + r.rng.randf_range(-0.05, 0.08), h / n - 0.012, 0.03), 0.006, "plank", 0, 0, r.rng.randf_range(-1.0, 1.0))
	var ls := str(o.lines).split("|")
	r.fit = w - 0.16
	var step := (h - 0.14) / ls.size()
	for i in ls.size():
		r.word(ls[i], "oswald" if club else str(o.get("font", "marker")), minf(float(o.get("size", 0.16)), step * 0.86), Vector3(0, (ls.size() * 0.5 - i - 0.5) * step, -0.032), 180.0, GOLD if club else Color(o.get("ink", [0.10, 0.08, 0.07])[0], o.get("ink", [0.10, 0.08, 0.07])[1], o.get("ink", [0.10, 0.08, 0.07])[2]), -1.0, 0.01)
	r.fit = 0.0
	r.pop()


# --- pool ------------------------------------------------------------------------------------------------------------------
# poly (kidney, absolute in the piece's frame) sunk by depth into the deck at y 0.05: tiled rim, painted walls, black lines, a ramp of rubble out of the deep end (o.ramp).
static func _pool(r: PlaceMesh, o: Dictionary) -> void:
	var top := 0.05; var fl := top - float(o.depth)
	var poly := PackedVector2Array()
	for q: Array in o.poly:
		poly.append(Vector2(q[0], q[1]))
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
	var smooth := PackedVector2Array()  # the kidney without corners
	var m := poly.size()
	for i in m:
		for k in 5:
			var t := k / 5.0
			smooth.append(poly[i].cubic_interpolate(poly[(i + 1) % m], poly[(i + m - 1) % m], poly[(i + 2) % m], t))
	poly = smooth
	var faces := PackedVector3Array()
	var idx := Geometry2D.triangulate_polygon(poly)
	for i in range(0, idx.size(), 3):
		var t := [Vector3(poly[idx[i]].x, fl, poly[idx[i]].y), Vector3(poly[idx[i + 1]].x, fl, poly[idx[i + 1]].y), Vector3(poly[idx[i + 2]].x, fl, poly[idx[i + 2]].y)]
		if ((t[1] as Vector3) - t[0]).cross((t[2] as Vector3) - t[0]).y < 0.0:
			t = [t[0], t[2], t[1]]
		r.c3([0.42, 0.60, 0.64])
		r.face(t, "concrete")
		for v: Vector3 in t:
			faces.append(r.frame * v)
	for i in poly.size():
		var a := poly[i]; var b := poly[(i + 1) % poly.size()]; var d := (b - a).normalized(); var n := Vector2(-d.y, d.x)  # into the pool
		if not Geometry2D.is_point_in_polygon((a + b) * 0.5 + n * 0.05, poly):
			n = -n
		var q := [Vector3(a.x, fl, a.y), Vector3(b.x, fl, b.y), Vector3(b.x, top, b.y), Vector3(a.x, top, a.y)]
		if ((q[1] as Vector3) - q[0]).cross((q[2] as Vector3) - q[0]).dot(Vector3(n.x, 0, n.y)) < 0.0:
			q = [q[1], q[0], q[3], q[2]]
		for band: Array in [[0.0, 0.80, [0.42, 0.60, 0.64], "concrete"], [0.80, 1.0, [0.16, 0.30, 0.44], "walltile"]]:
			r.c3(band[2], 0.03)
			r.face([q[0].lerp(q[3], band[0]), q[1].lerp(q[2], band[0]), q[1].lerp(q[2], band[1]), q[0].lerp(q[3], band[1])], band[3])
		for v: Vector3 in [q[0], q[1], q[2], q[0], q[2], q[3]]:
			faces.append(r.frame * v)
		r.c3([0.66, 0.63, 0.56], 0.05)
		var mid := (a + b) * 0.5 - n * 0.12
		r.soft(Vector3(mid.x, top + 0.02, mid.y), Vector3(a.distance_to(b) + 0.05, 0.09, 0.36), 0.02, "stone", -rad_to_deg(atan2(d.y, d.x)))
	r.k.trimesh(faces)
	_deck_round(r, o.opening, poly, top, o.get("color", [0.55, 0.52, 0.45]))
	var g: Dictionary = o.ramp
	var p0 := Vector3(g.bottom[0], fl, g.bottom[1]); var p1 := Vector3(g.top[0], top, g.top[1])
	r.k.ramp(r.frame * p0, r.frame * p1, float(g.width), 0.3, "")
	r.c3([0.52, 0.49, 0.43], 0.08)
	r.push(p0, rad_to_deg(atan2((p1 - p0).x, (p1 - p0).z)))
	var L := Vector2(p1.x - p0.x, p1.z - p0.z).length()
	var wd := float(g.width)
	r.face([Vector3(wd * 0.5, 0, 0), Vector3(-wd * 0.5, 0, 0), Vector3(-wd * 0.5, p1.y - p0.y, L), Vector3(wd * 0.5, p1.y - p0.y, L)], "plank", true)
	for i in 8:
		r.vary(Color(0.44, 0.33, 0.22), 0.15)
		r.box(Vector3(-wd * 0.5, (p1.y - p0.y) * (i + 0.5) / 8.0, L * (i + 0.5) / 8.0 - 0.03), Vector3(wd * 0.5, (p1.y - p0.y) * (i + 0.5) / 8.0 + 0.05, L * (i + 0.5) / 8.0 + 0.03), "plank")
	r.pop()
	var pu: Array = o.puddle
	r.tint(0.10, 0.12, 0.06)
	r.turned(Vector3(pu[0], fl + 0.03, pu[1]), [[float(pu[2]), 0.0], [0.0, 0.002]], "glass_wet", 20)


# The deck over the ground hole [x0, z0, x1, z1], except the pool.
static func _deck_round(r: PlaceMesh, q: Array, poly: PackedVector2Array, top: float, c: Array) -> void:
	var faces := PackedVector3Array()
	var cx := (float(q[0]) + float(q[2])) * 0.5
	for half: Array in [[float(q[0]), cx], [cx, float(q[2])]]:
		var rc := PackedVector2Array([Vector2(half[0], q[1]), Vector2(half[1], q[1]), Vector2(half[1], q[3]), Vector2(half[0], q[3])])
		for piece: PackedVector2Array in Geometry2D.clip_polygons(rc, poly):
			var idx := Geometry2D.triangulate_polygon(piece)
			for i in range(0, idx.size(), 3):
				var t := [Vector3(piece[idx[i]].x, top, piece[idx[i]].y), Vector3(piece[idx[i + 1]].x, top, piece[idx[i + 1]].y), Vector3(piece[idx[i + 2]].x, top, piece[idx[i + 2]].y)]
				if ((t[1] as Vector3) - t[0]).cross((t[2] as Vector3) - t[0]).y < 0.0:
					t = [t[0], t[2], t[1]]
				r.c3(c)
				r.face(t, "stone_floor")
				for v: Vector3 in t:
					faces.append(r.frame * v)
	r.k.trimesh(faces)


static func _wading(r: PlaceMesh, o: Dictionary) -> void:
	var rad := float(o.rad)
	r.c3([0.42, 0.60, 0.64])
	r.turned(Vector3(0, 0.06, 0), [[rad, 0.0], [0.0, 0.004]], "concrete", 30)
	r.c3([0.66, 0.63, 0.56], 0.03)
	r.turned(Vector3(0, 0.0, 0), [[rad, 0.05], [rad, 0.34], [rad + 0.04, 0.38], [rad + 0.32, 0.38], [rad + 0.36, 0.34], [rad + 0.36, 0.0]], "stone", 34)
	for i in 20:
		var a := TAU * i / 20.0
		r.solid(Vector3(sin(a) * (rad + 0.17), 0.19, cos(a) * (rad + 0.17)), Vector3(TAU * (rad + 0.2) / 20.0 + 0.05, 0.38, 0.34), rad_to_deg(a))


# --- tennis -----------------------------------------------------------------------------------------------------------------
static func _court(r: PlaceMesh, o: Dictionary) -> void:  # one court along z, y 0.03
	var hw := 5.485; var hl := 11.885; var y := 0.035
	r.c3(o.get("in", [0.20, 0.33, 0.30]), 0.03)
	r.level([-hw, -hl, hw, hl], y + 0.004, "vct" if false else "concrete")
	r.tint(0.72, 0.70, 0.64)
	for l: Array in [[-hw, -hl, hw, -hl], [-hw, hl, hw, hl], [-hw, -hl, -hw, hl], [hw, -hl, hw, hl], [-4.115, -hl, -4.115, hl], [4.115, -hl, 4.115, hl], [-4.115, -6.4, 4.115, -6.4], [-4.115, 6.4, 4.115, 6.4], [0, -6.4, 0, 6.4]]:
		var long := maxf(absf(float(l[2]) - float(l[0])), absf(float(l[3]) - float(l[1])))
		var n := maxi(1, int(long / 0.7))
		for i in n:  # paint that has flaked off in places
			if r.rng.randf() < 0.14:
				continue
			var a := Vector2(l[0], l[1]).lerp(Vector2(l[2], l[3]), float(i) / n); var b := Vector2(l[0], l[1]).lerp(Vector2(l[2], l[3]), float(i + 1) / n)
			r.box(Vector3(minf(a.x, b.x) - 0.025, y + 0.004, minf(a.y, b.y) - 0.025), Vector3(maxf(a.x, b.x) + 0.025, y + 0.008, maxf(a.y, b.y) + 0.025), "paint", false)
	for i in 5:
		r.mark(Vector3(r.rng.randf_range(-hw + 1, hw - 1), y + 0.01, r.rng.randf_range(-hl + 1, hl - 1)), Vector3.UP, 1.7, 1.7, [6, 2, 6, 14, 5][i], r.rng.randf() * 360)
	r.tint(0.12, 0.18, 0.13)
	for s: float in [-1.0, 1.0]:
		r.pipe(Vector3(s * (hw + 0.9), 0, 0), Vector3(s * (hw + 0.9), 1.1, 0), 0.045, "iron", 8)
		r.solid(Vector3(s * (hw + 0.9), 0.55, 0), Vector3(0.1, 1.1, 0.1))
	var sag := func(x: float) -> float: return 1.05 - 0.14 * (1.0 - pow(x / (hw + 0.9), 2.0))
	r.tint(0.72, 0.70, 0.64)
	var tape := PackedVector3Array()
	for i in 13:
		var x := lerpf(-hw - 0.9, hw + 0.9, i / 12.0)
		tape.append(Vector3(x, sag.call(x), 0))
	var torn := r.rng.randi_range(3, 9)
	r.tube(tape, 0.02, "cloth", 5)
	r.tint(0.07)
	for i in 62:
		var x := lerpf(-hw - 0.85, hw + 0.85, i / 61.0)
		if absi(int(i / 5.2) - torn) < 1:
			continue
		r.box(Vector3(x - 0.004, 0.06, -0.003), Vector3(x + 0.004, sag.call(x), 0.003), "cloth", false)
	for i in 6:
		for s: Array in [[-hw - 0.85, -hw - 0.85 + (torn) * 0.98], [-hw - 0.85 + (torn + 1) * 0.98, hw + 0.85]]:
			r.box(Vector3(s[0], 0.08 + i * 0.15, -0.003), Vector3(s[1], 0.088 + i * 0.15, 0.003), "cloth", false)


# Chain-link along x, w long, h high; gaps are left by the plan. torn = a hole one can crawl through (the mesh is folded up over 1.5 m at x).
static func _fence(r: PlaceMesh, o: Dictionary) -> void:
	var w := float(o.w); var h := float(o.get("h", 2.6)); var n := maxi(1, roundi(w / 2.6)); var c: Array = o.get("color", [0.13, 0.19, 0.14])
	r.c3(c, 0.03)
	for i in n + 1:
		var x := -w * 0.5 + w * i / n
		r.pipe(Vector3(x, -0.3, 0), Vector3(x, h + 0.05, 0), 0.032, "iron", 7)
		r.turned(Vector3(x, h + 0.05, 0), [[0.036, 0.0], [0.036, 0.03], [0.0, 0.06]], "iron", 7)
	for y: float in [h - 0.02, 0.10]:
		r.pipe(Vector3(-w * 0.5, y, 0), Vector3(w * 0.5, y, 0), 0.018, "iron", 5)
	var step := 0.15
	var m := int((w + h) / step)
	for i in m:  # the wires, two ways
		for s: float in [1.0, -1.0]:
			var x0 := -w * 0.5 + i * step; var a := Vector2(x0, 0.1); var b := Vector2(x0 - h + 0.1, h)
			if a.x > w * 0.5:
				b = b.lerp(a, 0.0); a = a.lerp(b, (a.x - w * 0.5) / (h - 0.1))
			if b.x < -w * 0.5:
				b = a.lerp(b, (a.x + w * 0.5) / (a.x - b.x))
			if a.distance_to(b) > 0.05:
				r.quad(Vector3(s * a.x - 0.004, a.y, 0), Vector3(s * a.x + 0.004, a.y, 0), Vector3(s * b.x + 0.004, b.y, 0), Vector3(s * b.x - 0.004, b.y, 0), "iron")
				r.quad(Vector3(s * a.x + 0.004, a.y, 0), Vector3(s * a.x - 0.004, a.y, 0), Vector3(s * b.x - 0.004, b.y, 0), Vector3(s * b.x + 0.004, b.y, 0), "iron")
	r.solid(Vector3(0, h * 0.5, 0), Vector3(w, h, 0.08))


# --- terrace and range ------------------------------------------------------------------------------------------------------
static func _parasol(r: PlaceMesh, o: Dictionary) -> void:  # iron table, n chairs, a parasol (open | torn | none)
	r.tint(0.12, 0.16, 0.13)
	r.turned(Vector3(0, 0.70, 0), [[0.0, 0.0], [0.55, 0.0], [0.56, 0.02], [0.55, 0.035], [0.0, 0.035]], "iron", 20)
	r.turned(Vector3.ZERO, [[0.30, 0.0], [0.28, 0.04], [0.05, 0.07], [0.035, 0.70]], "iron", 12)
	r.solid(Vector3(0, 0.37, 0), Vector3(0.8, 0.74, 0.8))
	var c: Array = o.get("color", [0.13, 0.27, 0.18]); var st := str(o.get("state", "open"))
	if st != "none":
		r.tint(0.62, 0.52, 0.36)
		r.pipe(Vector3(0, 0.05, 0), Vector3(0, 2.45, 0), 0.024, "wood", 7)
		for i in 8:
			if st == "torn" and i in [2, 3, 6]:
				continue
			var a0 := TAU * i / 8.0; var a1 := TAU * (i + 1) / 8.0
			var p0 := Vector3(sin(a0) * 1.35, 2.02, cos(a0) * 1.35); var p1 := Vector3(sin(a1) * 1.35, 2.02, cos(a1) * 1.35); var t := Vector3(0, 2.5, 0); var m := (p0 + p1) * 0.5 - Vector3.UP * 0.02
			r.c3(c if i % 2 == 0 else [0.72, 0.69, 0.60], 0.05)
			r.face([p0, m, t], "cloth", true)
			r.face([m, p1, t], "cloth", true)
			r.face([p0 - Vector3.UP * 0.16, m - Vector3.UP * 0.20, m, p0], "cloth", true)
			r.face([m - Vector3.UP * 0.20, p1 - Vector3.UP * 0.16, p1, m], "cloth", true)
		r.tint(0.62, 0.52, 0.36)
		for i in 8:
			var a0 := TAU * i / 8.0
			r.pipe(Vector3(0, 2.46, 0), Vector3(sin(a0) * 1.33, 2.0, cos(a0) * 1.33), 0.009, "wood", 4)
	var n := int(o.get("n", 4))
	for i in n:
		var a := TAU * i / n + 0.4 + r.rng.randf_range(-0.2, 0.2); var d := r.rng.randf_range(0.85, 1.15)
		r.push(Vector3(sin(a) * d, 0, cos(a) * d), rad_to_deg(a) + r.rng.randf_range(-20, 20), 0, 0)
		if r.rng.randf() < 0.12:
			r.push(Vector3(0, 0.25, 0), 0, 88)
			iron_chair(r)
			r.pop()
		else:
			iron_chair(r)
		r.pop()


static func iron_chair(r: PlaceMesh) -> void:  # sits facing -z
	r.tint(0.12, 0.16, 0.13)
	r.turned(Vector3(0, 0.44, 0), [[0.0, 0.0], [0.21, 0.0], [0.22, 0.015], [0.0, 0.02]], "iron", 14)
	for x: float in [-0.17, 0.17]:
		r.pipe(Vector3(x, 0, -0.18), Vector3(x * 0.9, 0.44, -0.13), 0.011, "iron", 5)
		r.tube(PackedVector3Array([Vector3(x, 0, 0.2), Vector3(x * 0.95, 0.44, 0.17), Vector3(x, 0.86, 0.24)]), 0.011, "iron", 5)
	r.tube(PackedVector3Array([Vector3(-0.17, 0.86, 0.24), Vector3(-0.09, 0.95, 0.25), Vector3(0.09, 0.95, 0.25), Vector3(0.17, 0.86, 0.24)]), 0.011, "iron", 5)
	for x: float in [-0.08, 0.0, 0.08]:
		r.pipe(Vector3(x, 0.46, 0.17), Vector3(x, 0.93, 0.25), 0.007, "iron", 4)


# A golf cart, nose to -z. color, bags (golf bags on the back), plate = armour and spikes of the club's patrol, flat = tyre state.
static func cart(r: PlaceMesh, o: Dictionary) -> void:
	var c: Array = o.get("color", [0.70, 0.68, 0.60])
	r.push(Vector3.ZERO, 0, 0, float(o.get("tilt", 0.0)))
	r.tint(0.08)
	for x: float in [-0.50, 0.50]:
		for z: float in [-0.82, 0.78]:
			r.push(Vector3(x, 0.23, z), 0, 0, 90)
			r.tint(0.055)
			r.turned(Vector3(0, -0.10, 0), [[0.10, 0.0], [0.20, 0.0], [0.23, 0.03], [0.23, 0.17], [0.20, 0.20], [0.10, 0.20]], "rubber", 18)
			r.tint(0.60)
			r.turned(Vector3(0, -0.085, 0), [[0.0, 0.03], [0.05, 0.0], [0.115, 0.02], [0.115, 0.15], [0.05, 0.17], [0.0, 0.14]], "chrome", 14)
			r.pop()
	r.tint(0.10)
	r.box(Vector3(-0.40, 0.20, -1.0), Vector3(0.40, 0.30, 0.95), "iron")
	r.c3(c, 0.03)
	r.soft(Vector3(0, 0.33, 0.0), Vector3(1.14, 0.09, 1.30), 0.03, "paint")      # floor pan
	r.push(Vector3(0, 0.60, -0.93), 0, -22)
	r.soft(Vector3.ZERO, Vector3(1.12, 0.56, 0.34), 0.13, "paint")                # nose
	r.pop()
	r.soft(Vector3(0, 0.47, -0.98), Vector3(1.10, 0.22, 0.40), 0.09, "paint")
	r.soft(Vector3(0, 0.53, 0.70), Vector3(1.16, 0.42, 0.92), 0.10, "paint")        # rear body
	for x: float in [-0.5, 0.5]:
		r.soft(Vector3(x, 0.50, -0.82), Vector3(0.24, 0.16, 0.62), 0.07, "paint")
	r.tint(0.13)
	r.soft(Vector3(0, 0.34, -1.22), Vector3(1.0, 0.12, 0.10), 0.04, "rubber")
	r.soft(Vector3(0, 0.36, 1.20), Vector3(1.0, 0.12, 0.08), 0.03, "rubber")
	r.plain()
	for x: float in [-0.40, 0.40]:  # lamps
		r.push(Vector3(x, 0.60, -1.13), 0, -90)
		r.tint(0.72)
		r.turned(Vector3.ZERO, [[0.0, 0.03], [0.06, 0.02], [0.075, 0.0], [0.08, -0.05]], "glass" if r.rng.randf() < 0.4 else "chrome", 12)
		r.pop()
	r.c3(o.get("seat", [0.52, 0.46, 0.36]), 0.05)
	r.soft(Vector3(0, 0.80, 0.40), Vector3(1.06, 0.15, 0.48), 0.05, "vinyl")
	r.push(Vector3(0, 1.04, 0.68), 0, 12)
	r.soft(Vector3.ZERO, Vector3(1.06, 0.36, 0.11), 0.045, "vinyl")
	r.pop()
	r.tint(0.10)
	r.soft(Vector3(0, 0.84, -0.66), Vector3(1.08, 0.12, 0.26), 0.04, "plastic")      # dash
	r.pipe(Vector3(-0.26, 0.78, -0.62), Vector3(-0.26, 1.02, -0.32), 0.02, "iron", 6)
	r.ring(Vector3(-0.26, 1.03, -0.30), 0.17, 0.014, "rubber", 18, Basis(Vector3.RIGHT, deg_to_rad(38)), 6)
	r.tint(0.13)
	for x: float in [-0.52, 0.52]:
		r.tube(PackedVector3Array([Vector3(x, 0.72, -0.86), Vector3(x, 1.20, -0.72), Vector3(x, 1.84, -0.46)]), 0.018, "iron", 6)
		r.tube(PackedVector3Array([Vector3(x, 0.72, 0.86), Vector3(x, 1.20, 0.80), Vector3(x, 1.84, 0.72)]), 0.018, "iron", 6)
	r.c3(o.get("roof", c), 0.03)
	r.soft(Vector3(0, 1.88, 0.10), Vector3(1.18, 0.08, 1.62), 0.04, "plastic")
	if r.rng.randf() < 0.7:
		r.plain()
		r.quad(Vector3(0.50, 0.92, -0.80), Vector3(-0.50, 0.92, -0.80), Vector3(-0.50, 1.80, -0.48), Vector3(0.50, 1.80, -0.48), "glass")
		r.quad(Vector3(-0.50, 0.92, -0.80), Vector3(0.50, 0.92, -0.80), Vector3(0.50, 1.80, -0.48), Vector3(-0.50, 1.80, -0.48), "glass")
	for i in int(o.get("bags", 2)):
		r.push(Vector3(-0.24 + i * 0.48, 0.66, 1.06), 0, 10)
		bag(r, {})
		r.pop()
	if bool(o.get("plate", false)):  # the greens committee's own work
		for q: Array in [[Vector3(0, 0.62, -1.30), Vector3(1.30, 0.50, 0.03), 0.0], [Vector3(-0.64, 0.66, 0.0), Vector3(0.03, 0.44, 1.5), 0.0], [Vector3(0.64, 0.66, 0.0), Vector3(0.03, 0.44, 1.5), 0.0]]:
			r.vary(Color(0.40, 0.30, 0.24), 0.2)
			r.soft(q[0], q[1], 0.006, "corrugated", 0, r.rng.randf_range(-3, 3))
		r.tint(0.45)
		for i in 7:
			r.push(Vector3(-0.54 + i * 0.18, 0.74, -1.32), 0, -90)
			r.turned(Vector3.ZERO, [[0.022, 0.0], [0.0, 0.26]], "steel", 6)
			r.pop()
		r.vary(Color(0.48, 0.08, 0.06), 0.1)
		r.pipe(Vector3(0.52, 1.88, 0.8), Vector3(0.52, 3.0, 0.86), 0.010, "iron", 5)
		r.face([Vector3(0.52, 2.98, 0.86), Vector3(0.52, 2.66, 0.86), Vector3(0.52, 2.74, 1.36)], "cloth", true)
	if o.has("number"):
		for s: float in [-1.0, 1.0]:
			r.word(str(o.number), "oswald", 0.17, Vector3(s * 0.585, 0.56, 0.72), 90.0 * s, Color(0.10, 0.20, 0.14), -1.0, 0.006)
	r.pop()
	if not bool(o.get("no_solid", false)):
		r.solid(Vector3(0, 0.55, 0), Vector3(1.25, 1.1, 2.5))
		r.solid(Vector3(0, 1.86, 0.1), Vector3(1.2, 0.12, 1.6))


# A golf bag standing on y 0, its clubs up. color, clubs = how many are left.
static func bag(r: PlaceMesh, o: Dictionary) -> void:
	var c: Array = o.get("color", [[0.14, 0.20, 0.32], [0.36, 0.10, 0.09], [0.12, 0.24, 0.16], [0.44, 0.34, 0.20]][r.rng.randi() % 4])
	r.c3(c, 0.05)
	r.turned(Vector3.ZERO, [[0.0, 0.0], [0.115, 0.0], [0.125, 0.03], [0.115, 0.10], [0.12, 0.55], [0.135, 0.80], [0.135, 0.86], [0.10, 0.86], [0.0, 0.80]], "vinyl", 14)
	r.soft(Vector3(0, 0.36, -0.13), Vector3(0.18, 0.34, 0.09), 0.03, "vinyl")
	r.soft(Vector3(0, 0.62, -0.12), Vector3(0.14, 0.12, 0.06), 0.02, "vinyl")
	r.tint(0.62, 0.58, 0.48)
	r.tube(PackedVector3Array([Vector3(0.11, 0.22, 0.02), Vector3(0.24, 0.45, 0.04), Vector3(0.12, 0.78, 0.02)]), 0.014, "cloth", 5)
	for i in int(o.get("clubs", r.rng.randi_range(2, 8))):
		var a := r.rng.randf() * TAU; var p := Vector3(sin(a), 0, cos(a)) * 0.07
		club(r, p + Vector3.UP * 0.55, p * 1.6 + Vector3(r.rng.randf_range(-0.05, 0.05), r.rng.randf_range(1.0, 1.22), r.rng.randf_range(-0.05, 0.05)), r.rng.randf() < 0.3)


# One golf club: shaft from a (grip) to b (head end); wood = a big head.
static func club(r: PlaceMesh, a: Vector3, b: Vector3, wood := false) -> void:
	r.tint(0.62)
	r.pipe(a, b, 0.0055, "chrome", 5)
	r.tint(0.06)
	r.pipe(a, a.lerp(b, 0.25), 0.011, "rubber", 6)
	var y := (b - a).normalized(); var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized().rotated(y, r.rng.randf() * TAU)
	var keep := r.frame
	r.frame = keep * Transform3D(Basis(x, y, x.cross(y)), b)
	if wood:
		r.vary(Color(0.20, 0.06, 0.05), 0.4)
		r.soft(Vector3(0.05, 0.02, 0), Vector3(0.12, 0.055, 0.09), 0.025, "plastic")
	else:
		r.tint(0.66)
		r.push(Vector3(0.035, 0.012, 0.0), 0, 24)
		r.soft(Vector3.ZERO, Vector3(0.085, 0.05, 0.016), 0.005, "chrome")
		r.pop()
	r.frame = keep


static func _net(r: PlaceMesh, o: Dictionary) -> void:  # n practice bays 3 m wide along x, hit towards -z into a net: mats, dividers, ball baskets
	var n := int(o.get("n", 4)); var h := 3.0; var d := 3.4; var w := n * 3.0
	r.tint(0.13, 0.19, 0.14)
	for i in n + 1:
		var x := -w * 0.5 + i * 3.0
		for z: float in [-d, 0.4]:
			r.pipe(Vector3(x, -0.3, z), Vector3(x, h, z), 0.03, "iron", 6)
			r.solid(Vector3(x, h * 0.5, z), Vector3(0.1, h, 0.1))
		r.pipe(Vector3(x, h, -d), Vector3(x, h, 0.4), 0.022, "iron", 5)
	for z: float in [-d, 0.4]:
		r.pipe(Vector3(-w * 0.5, h, z), Vector3(w * 0.5, h, z), 0.022, "iron", 5)
	r.tint(0.06)
	for i in int(w / 0.16):
		var x := -w * 0.5 + i * 0.16
		if fmod(x * 0.7 + 20.0, 5.0) < 0.5:
			continue
		var bulge := 0.25 * sin(PI * fmod(i * 0.16, 3.0) / 3.0)
		r.tube(PackedVector3Array([Vector3(x, h, -d), Vector3(x, h * 0.5, -d - bulge), Vector3(x, 0.05, -d - 0.05)]), 0.004, "cloth", 3)
	for i in 18:
		r.pipe(Vector3(-w * 0.5, 0.1 + i * 0.165, -d - 0.12 * sin(PI * i / 18.0)), Vector3(w * 0.5, 0.1 + i * 0.165, -d - 0.12 * sin(PI * i / 18.0)), 0.004, "cloth", 3)
	for i in n:
		var x := -w * 0.5 + 1.5 + i * 3.0
		r.vary(Color(0.14, 0.26, 0.13), 0.1)
		r.soft(Vector3(x, 0.03, -0.6), Vector3(1.6, 0.05, 1.5), 0.01, "carpet", r.rng.randf_range(-3, 3))
		balls(r, Vector3(x, 0.03, -d + 0.4), 0.8, 16)
		r.tint(0.35, 0.10, 0.08)
		r.turned(Vector3(x + 1.0, 0.04, -0.5), [[0.12, 0.0], [0.17, 0.26], [0.16, 0.26], [0.11, 0.02], [0.0, 0.02]], "plastic", 12)
		for k in 14:
			ball(r, Vector3(x + 1.0 + r.rng.randf_range(-0.09, 0.09), 0.07 + 0.045 * int(k / 5.0), -0.5 + r.rng.randf_range(-0.09, 0.09)))


# The range's ball machine; gun = what the committee made of it (a barrel on a cart's frame).
static func ball_machine(r: PlaceMesh, o: Dictionary) -> void:
	r.c3([0.12, 0.26, 0.18], 0.03)
	r.soft(Vector3(0, 0.75, 0.1), Vector3(0.9, 1.0, 0.8), 0.04, "paint")
	r.tint(0.6)
	r.turned(Vector3(0, 1.25, 0.1), [[0.20, 0.0], [0.42, 0.42], [0.44, 0.42], [0.22, 0.0]], "steel", 14)
	for k in 30:
		ball(r, Vector3(r.rng.randf_range(-0.27, 0.27), 1.46 + r.rng.randf_range(0, 0.1), 0.1 + r.rng.randf_range(-0.27, 0.27)))
	r.word("RANGE BALLS", "oswald", 0.10, Vector3(0, 0.98, -0.302), 180.0, GOLD, -1.0, 0.006)
	r.word("ONE TOKEN", "oswald", 0.06, Vector3(0, 0.84, -0.302), 180.0, GOLD, -1.0, 0.006)
	if bool(o.get("gun", false)):
		r.tint(0.24)
		r.pipe(Vector3(0, 0.55, -0.3), Vector3(0, 0.95, -1.35), 0.085, "iron", 14)
		r.pipe(Vector3(0, 0.93, -1.30), Vector3(0, 0.97, -1.42), 0.105, "iron", 14, true)
		r.tint(0.05)
		r.pipe(Vector3(0, 0.96, -1.41), Vector3(0, 0.965, -1.425), 0.07, "black", 12, true)
	r.tint(0.09)
	for x: float in [-0.5, 0.5]:
		r.push(Vector3(x, 0.24, 0.1), 0, 0, 90)
		r.turned(Vector3(0, -0.06, 0), [[0.0, 0.0], [0.24, 0.0], [0.24, 0.12], [0.0, 0.12]], "rubber", 16)
		r.pop()
	r.solid(Vector3(0, 0.75, 0), Vector3(1.0, 1.5, 0.9))
