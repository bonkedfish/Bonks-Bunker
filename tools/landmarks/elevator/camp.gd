# ElevatorCamp - D-219 where Dorn lives: the annex roof beside the headhouse, 36.7 m over the yard. Workbench with the coils of his railgun, transmitter rack,
# antenna mast and dishes, chalk maths on the concrete, telescope, books, a cot under a tarp, solar panels, a chess game against himself, string lights
# that lead there from ladder A. Things stand along the walls; the middle stays free. Tool time only.
# Depends on: ElevatorParts, WornFurniture, WornTrim, data/landmarks/bunge_elevator.json "camp".
extends RefCounted

const P := preload("res://tools/landmarks/elevator/parts.gd")
const Smooth := preload("res://tools/landmarks/smooth_kit.gd")


static func build(k: LandmarkKit, d: Dictionary) -> void:
	var y := float(d.measured.silos.roof_y)
	_chalk(k, d.camp.chalk)
	_bench(k, Vector3(11.0, y, -46.95))
	_rack(k, Vector3(9.32, y, -35.6))
	_mast(k, Vector3(14.6, y, -46.9))
	_dish(k, Transform3D(Basis(Vector3.UP, 0.6), Vector3(14.4, y, -32.2)), 0.95)
	_dish(k, Transform3D(Basis(Vector3.UP, 1.25), Vector3(14.6, y, -34.6)), 0.6)
	_shelter(k, y)
	_telescope(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(14.5, y, -39.0)))
	_solar(k, Transform3D(Basis(Vector3.UP, 0.0), Vector3(7.2, y, -31.6)))
	_chess(k, Vector3(14.6, y, -42.9))
	var r := RandomNumberGenerator.new()
	r.seed = 41
	var piles := [Vector3(9.4, y, -39.4), Vector3(9.35, y, -38.9), Vector3(9.75, y, -39.2), Vector3(12.9, y, -47.3), Vector3(9.4, y, -41.6)]
	for p: Vector3 in piles:   # books in stacks: he has read them
		var h := 0.0
		for i in r.randi_range(6, 13):
			var t := r.randf_range(0.025, 0.055)
			k._draw_box(Transform3D(Basis(Vector3.UP, r.randf_range(-0.4, 0.4)), p + Vector3(r.randf_range(-0.02, 0.02), h + t * 0.5, r.randf_range(-0.02, 0.02))),
				Vector3(0.16, t - 0.002, 0.23), ["book_red", "book_green", "book_blue", "book_tan"][r.randi() % 4], [])
			h += t
	WornFurniture.papers(k, Vector3(11.4, y + 0.004, -44.6), 1.1, 16, "paper_old", 8)
	WornFurniture.papers(k, Vector3(9.9, y + 0.004, -36.6), 0.8, 9, "paper_old", 9)
	for c: Array in [[13.7, -47.2, 0.55, 0.2, 0.0], [13.75, -47.15, 0.42, 0.7, 0.55], [14.9, -31.2, 0.6, 0.1, 0.0], [10.0, -31.1, 0.6, 0.5, 0.0]]:
		WornFurniture.crate(k, Transform3D(Basis(Vector3.UP, c[3]), Vector3(c[0], y + float(c[4]), c[1])), Vector3.ONE * float(c[2]), "crate_board")
	WornFurniture.barrel(k, Transform3D(Basis(), Vector3(15.1, y, -37.1)), "drum_blue")   # rain water with a filter
	P.pipe(k, Vector3(15.1, y + 0.9, -37.1), Vector3(15.1, y + 1.3, -37.1), 0.16, "galv", 12)
	_string_lights(k, d.camp.lights_path)
	_cable(k, [Vector3(9.5, y + 0.02, -36.6), Vector3(9.3, y + 0.02, -34.0), Vector3(6.6, y + 0.02, -31.8), Vector3(4.75, y + 0.02, -30.9), Vector3(4.66, y - 0.1, -20.5), Vector3(4.66, 1.0, -20.4), Vector3(6.0, 0.05, -17.5), Vector3(9.6, 0.05, -12.8)])
	_power(k, Vector3(10.4, 0.03, -12.0))
	_headhouse_top(k, d)


static func _chalk(k: LandmarkKit, c: Dictionary) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "ChalkMaths"
	var q := QuadMesh.new()
	q.size = Vector2(c.size[0], c.size[1])
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/elevator_art/chalk.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.albedo_color = Color(0.95, 0.95, 0.92, 0.95)
	mi.material_override = m
	mi.position = Vector3(c.pos[0], c.pos[1], c.pos[2])
	mi.rotation.y = PI * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 60.0
	k.root.add_child(mi)


static func _coil(k: LandmarkKit, at: Vector3, r: float, w: float, turns: int) -> void:   # copper ring lying along x
	var xf := Transform3D(Basis(Vector3.FORWARD, PI * 0.5), at)
	var prof := [[r * 0.55, 0.0]]
	for i in turns:
		prof.append([r, w * (i + 0.15) / turns]); prof.append([r, w * (i + 0.85) / turns]); prof.append([r * 0.93, w * (i + 1.0) / turns])
	prof.append([r * 0.55, w])
	Smooth.lathe(k, xf, prof, "copper", 14)


static func _bench(k: LandmarkKit, c: Vector3) -> void:   # 3 m long, back to the north rail
	for i in 5:
		k._draw_box(Transform3D(Basis(), c + Vector3(0, 0.88, -0.36 + i * 0.18)), Vector3(3.0, 0.05, 0.172), "bench_wood", [])
	for x: float in [-1.4, 0.0, 1.4]:
		for z: float in [-0.36, 0.36]:
			k._draw_box(Transform3D(Basis(), c + Vector3(x, 0.43, z)), Vector3(0.09, 0.86, 0.09), "bench_wood", [])
	k._draw_box(Transform3D(Basis(), c + Vector3(0, 0.25, 0)), Vector3(2.9, 0.04, 0.7), "bench_wood", [])
	k._draw_box(Transform3D(Basis(), c + Vector3(0, 1.45, -0.42)), Vector3(3.0, 1.05, 0.03), "pegboard", [])
	P.solid(k, c + Vector3(-1.5, 0, -0.45), c + Vector3(1.5, 0.905, 0.45))
	var t := c + Vector3(0, 0.905, 0)
	for i in 4:   # spare coils, a capacitor bank with a glow, tools on the board
		_coil(k, t + Vector3(-1.32 + i * 0.13, 0.085, -0.2), 0.085, 0.10, 5)
	for i in 8:
		var q := t + Vector3(0.62 + (i % 4) * 0.13, 0, -0.27 + floori(i / 4.0) * 0.14)
		Smooth.lathe(k, Transform3D(Basis(), q), [[0.055, 0.0], [0.055, 0.24], [0.045, 0.25], [0.0, 0.25]], "cap_blue", 12)
		Smooth.lathe(k, Transform3D(Basis(), q), [[0.012, 0.25], [0.012, 0.275], [0.0, 0.275]], "copper", 8)
	for i in 3:
		k._draw_box(Transform3D(Basis(), t + Vector3(0.815, 0.268, -0.27 + i * 0.07)), Vector3(0.52, 0.006, 0.02), "copper", [])
	k._draw_box(Transform3D(Basis(Vector3.UP, 0.25), t + Vector3(-0.72, 0.13, -0.2)), Vector3(0.34, 0.26, 0.24), "machine_grey", [])   # oscilloscope
	k._draw_box(Transform3D(Basis(Vector3.UP, 0.25), t + Vector3(-0.72, 0.15, -0.2) + Basis(Vector3.UP, 0.25) * Vector3(-0.05, 0, 0.122)), Vector3(0.17, 0.14, 0.004), "scope_green", [])
	k._draw_box(Transform3D(Basis(), t + Vector3(1.3, 0.07, 0.25)), Vector3(0.12, 0.14, 0.16), "frame_steel", [])   # vice
	k._draw_box(Transform3D(Basis(), t + Vector3(1.3, 0.17, 0.25)), Vector3(0.16, 0.06, 0.07), "frame_steel", [])
	P.pipe(k, t + Vector3(1.3, 0.07, 0.33), t + Vector3(1.3, 0.07, 0.48), 0.012, "frame_steel", 6)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in 16:
		var p := c + Vector3(-1.35 + (i % 8) * 0.36, 1.75 - floori(i / 8.0) * 0.42, -0.395)
		k._draw_box(Transform3D(Basis(Vector3.BACK, r.randf_range(-0.06, 0.06)), p), Vector3(0.035 + r.randf() * 0.02, r.randf_range(0.16, 0.30), 0.014), ["frame_steel", "tool_red", "bench_wood"][i % 3], [])
	k._draw_box(Transform3D(Basis(Vector3.UP, 0.15), t + Vector3(-0.1, 0.004, 0.12)), Vector3(0.62, 0.006, 0.42), "paper_blue", [])   # the plan of the gun
	WornFurniture.stool(k, Transform3D(Basis(), c + Vector3(-0.4, 0, 0.95)), "office_vinyl", "frame_steel", 0.62)
	WornTrim.lamp(k, c + Vector3(0.1, 2.0, 0.1), Color(1.0, 0.80, 0.52), 1.6, 5.5, "BenchLamp")
	P.pipe(k, c + Vector3(-0.2, 1.9, -0.42), c + Vector3(-0.2, 2.15, -0.42), 0.014, "frame_steel", 6)
	P.pipe(k, c + Vector3(-0.2, 2.15, -0.42), c + Vector3(0.1, 2.15, 0.05), 0.014, "frame_steel", 6)
	Smooth.lathe(k, Transform3D(Basis(), c + Vector3(0.1, 2.02, 0.05)), [[0.15, 0.0], [0.05, 0.12], [0.0, 0.14]], "machine_green", 14)
	WornDress.ball(k, Transform3D(Basis(), c + Vector3(0.1, 2.03, 0.05)), 0.04, "bulb_warm", 6)


static func _rack(k: LandmarkKit, c: Vector3) -> void:   # two 19 inch racks against the headhouse, face east (+x)
	for i in 2:
		var p := c + Vector3(0.02, 0, -i * 0.72)
		k._draw_box(Transform3D(Basis(), p + Vector3(0, 1.0, 0)), Vector3(0.62, 2.0, 0.66), "machine_grey", [])
		P.solid(k, p + Vector3(-0.32, 0, -0.34), p + Vector3(0.32, 2.0, 0.34))
		for q in 7:
			var h := 0.24 + q * 0.26
			k._draw_box(Transform3D(Basis(), p + Vector3(0.325, h, 0)), Vector3(0.03, 0.235, 0.56), ["machine_grey", "machine_green", "plain_black"][(q + i) % 3], [])
			for z: float in [-0.2, -0.1, 0.0, 0.1, 0.2]:
				var on := k._seed(Vector3(h, z, i)) < 0.45
				Smooth.lathe(k, Transform3D(Basis(Vector3.FORWARD, -PI * 0.5), p + Vector3(0.335, h - 0.06, z)), [[0.016, 0.0], [0.016, 0.02], [0.0, 0.02]], "led_amber" if on else "plain_black", 8)
			if (q + i) % 3 == 0:
				k._draw_box(Transform3D(Basis(), p + Vector3(0.342, h + 0.05, -0.1)), Vector3(0.006, 0.09, 0.18), "scope_green", [])
	P.pipe(k, c + Vector3(0, 2.0, -0.36), c + Vector3(0, 6.5, -0.36), 0.03, "plain_black", 6)
	P.pipe(k, c + Vector3(0, 6.5, -0.36), Vector3(8.7, 57.4, c.z - 0.36), 0.03, "plain_black", 6)
	k._draw_box(Transform3D(Basis(), c + Vector3(0.95, 0.42, -1.55)), Vector3(0.55, 0.04, 0.8), "bench_wood", [])   # key and microphone on a box
	k._draw_box(Transform3D(Basis(), c + Vector3(0.95, 0.2, -1.55)), Vector3(0.48, 0.4, 0.7), "crate_board", [])
	P.solid(k, c + Vector3(0.65, 0, -1.95), c + Vector3(1.25, 0.44, -1.15))
	P.pipe(k, c + Vector3(0.9, 0.44, -1.4), c + Vector3(0.9, 0.68, -1.4), 0.008, "frame_steel", 6)
	WornDress.ball(k, Transform3D(Basis(), c + Vector3(0.9, 0.7, -1.4)), 0.032, "plain_black", 6)
	WornTrim.lamp(k, c + Vector3(0.9, 1.7, -0.4), Color(1.0, 0.66, 0.35), 0.8, 3.5, "RackGlow")


static func _mast(k: LandmarkKit, c: Vector3) -> void:   # 11 m lattice with beam antennas
	P.tower(k, Vector2(c.x, c.z), 0.42, c.y, c.y + 11.0, 0.8, "frame_steel", 0.035)
	P.pipe(k, c + Vector3(0, 11.0, 0), c + Vector3(0, 13.5, 0), 0.03, "frame_steel", 6)
	for a: Array in [[8.0, 0.5, 2.6, 7], [9.6, 1.9, 2.0, 6], [11.4, -0.6, 3.0, 8]]:
		var b := Basis(Vector3.UP, a[1])
		var o := c + Vector3(0, a[0], 0)
		P.pipe(k, o - b.z * float(a[2]) * 0.5, o + b.z * float(a[2]) * 0.5, 0.02, "galv", 6)
		for i in int(a[3]):
			var q := o + b.z * lerpf(-0.48, 0.48, i / float(int(a[3]) - 1)) * float(a[2])
			var l := lerpf(0.75, 0.42, i / float(int(a[3]) - 1))
			P.pipe(k, q - b.x * l, q + b.x * l, 0.009, "galv", 5)
	for e: Vector3 in [Vector3(9.1, c.y + 0.2, -47.8), Vector3(15.3, c.y + 0.2, -39.8), Vector3(9.0, c.y + 5.0, -43.8)]:
		P.pipe(k, c + Vector3(0, 9.0, 0), e, 0.006, "frame_steel", 5)
	WornDress.ball(k, Transform3D(Basis(), c + Vector3(0, 13.55, 0)), 0.09, "beacon_red", 8)


static func _dish(k: LandmarkKit, xf: Transform3D, r: float) -> void:
	P.pipe(k, xf.origin, xf.origin + Vector3.UP * (r + 0.55), 0.045, "frame_steel", 8)
	for i in 3:
		var a := TAU * i / 3.0
		P.pipe(k, xf.origin + Vector3(cos(a), 0, sin(a)) * 0.45, xf.origin + Vector3.UP * 0.7, 0.02, "frame_steel", 6)
	var tilt := Transform3D(xf.basis * Basis(Vector3.RIGHT, 0.95), xf.origin + Vector3.UP * (r + 0.6))
	var front := []
	for i in 7:
		var q := i / 6.0
		front.append([0.02 + r * q, 0.30 * r * q * q])
	Smooth.lathe(k, tilt, front, "dish_white", 22)
	var back := front.duplicate()
	back.reverse()
	Smooth.lathe(k, tilt * Transform3D(Basis(), Vector3(0, -0.015, 0)), back, "dish_white", 22)
	for i in 3:
		var a := TAU * i / 3.0
		P.pipe(k, tilt * Vector3(cos(a) * r * 0.9, r * 0.24, sin(a) * r * 0.9), tilt * Vector3(0, r * 0.85, 0), 0.01, "frame_steel", 5)
	Smooth.lathe(k, tilt, [[0.05, r * 0.78], [0.07, r * 0.92], [0.0, r * 0.95]], "machine_grey", 10)
	P.solid(k, xf.origin - Vector3(0.3, 0, 0.3), xf.origin + Vector3(0.3, 1.3, 0.3))


# Tarp from the headhouse wall over cot, trunk and coffee.
static func _shelter(k: LandmarkKit, y: float) -> void:
	var x0 := 8.97; var x1 := 11.7; var z0 := -44.4; var z1 := -40.9
	var n := 8
	var pts := []
	for i in n + 1:
		var row := []
		for j in n + 1:
			var u := i / float(n); var v := j / float(n)
			var sag := sin(u * PI) * 0.16 + sin(v * PI) * 0.10 * u + 0.03 * sin(v * 17.0 + u * 5.0)
			row.append(Vector3(lerpf(x0, x1, u), y + lerpf(2.95, 2.15, u) - sag, lerpf(z0, z1, v)))
		pts.append(row)
	for i in n:
		for j in n:
			var a: Vector3 = pts[i][j]; var b: Vector3 = pts[i + 1][j]; var c: Vector3 = pts[i + 1][j + 1]; var e: Vector3 = pts[i][j + 1]
			var nn := (e - a).cross(b - a).normalized()
			if nn.y < 0.0:
				nn = -nn
			Smooth.quad(k, [a, b, c, e], [nn, nn, nn, nn], "tarp")
			var dn := Vector3(0, -0.012, 0)
			Smooth.quad(k, [a + dn, b + dn, c + dn, e + dn], [-nn, -nn, -nn, -nn], "tarp")
	for z: float in [z0 + 0.05, z1 - 0.05]:
		P.pipe(k, Vector3(x1 - 0.03, y, z), Vector3(x1 - 0.03, y + 2.2, z), 0.028, "bench_wood", 6, true)
	WornFurniture.bed(k, Transform3D(Basis(), Vector3(9.55, y, -43.15)), 0.85, 1.95, "frame_steel", "sheet_old", "blanket_navy", "iron", 5)
	k._draw_box(Transform3D(Basis(Vector3.UP, 0.08), Vector3(10.6, y + 0.22, -44.0)), Vector3(0.8, 0.44, 0.45), "trunk_green", [])
	for q: float in [-0.25, 0.25]:
		k._draw_box(Transform3D(Basis(Vector3.UP, 0.08), Vector3(10.6 + q, y + 0.225, -44.0)), Vector3(0.05, 0.46, 0.47), "frame_steel", [])
	P.solid(k, Vector3(10.2, y, -44.25), Vector3(11.0, y + 0.44, -43.75))
	Smooth.lathe(k, Transform3D(Basis(), Vector3(10.45, y + 0.44, -44.0)), [[0.07, 0.0], [0.075, 0.12], [0.05, 0.2], [0.055, 0.21], [0.0, 0.24]], "galv", 14)
	Smooth.lathe(k, Transform3D(Basis(), Vector3(10.72, y + 0.44, -43.95)), [[0.035, 0.0], [0.04, 0.09], [0.032, 0.09], [0.03, 0.02]], "dish_white", 12)
	WornFurniture.chair(k, Transform3D(Basis(Vector3.UP, 1.9), Vector3(11.1, y, -41.6)), "office_vinyl", "frame_steel", "shell")
	WornTrim.lamp(k, Vector3(10.3, y + 2.1, -42.4), Color(1.0, 0.74, 0.42), 1.1, 4.5, "TarpLamp")
	WornDress.ball(k, Transform3D(Basis(), Vector3(10.3, y + 2.2, -42.4)), 0.045, "bulb_warm", 6)


static func _telescope(k: LandmarkKit, xf: Transform3D) -> void:
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		P.pipe(k, xf * Vector3(cos(a) * 0.45, 0, sin(a) * 0.45), xf * Vector3(0, 1.12, 0), 0.022, "bench_wood", 6)
	var t := xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.35), Vector3(0, 1.28, -0.5))
	Smooth.lathe(k, t, [[0.0, -0.12], [0.028, -0.12], [0.028, 0.02], [0.05, 0.03], [0.05, 0.7], [0.065, 0.72], [0.065, 0.95], [0.055, 0.95], [0.055, 0.8], [0.0, 0.8]], "brass_old", 14)
	Smooth.lathe(k, xf * Transform3D(Basis(), Vector3(0, 1.08, 0)), [[0.05, 0.0], [0.05, 0.14], [0.0, 0.16]], "frame_steel", 10)
	P.solid(k, xf.origin - Vector3(0.25, 0, 0.25), xf.origin + Vector3(0.25, 1.4, 0.25))


static func _solar(k: LandmarkKit, xf: Transform3D) -> void:   # three panels tilted south, batteries behind
	for i in 3:
		var o := xf * Transform3D(Basis(Vector3.RIGHT, 0.65), Vector3(-1.5 + i * 1.25, 0.62, 0.35))
		k._draw_box(o, Vector3(1.05, 0.045, 1.6), "galv", [])
		k._draw_box(o * Transform3D(Basis(), Vector3(0, 0.025, 0)), Vector3(0.98, 0.01, 1.52), "solar_blue", [])
		for q in 5:
			k._draw_box(o * Transform3D(Basis(), Vector3(0, 0.032, -0.6 + q * 0.3)), Vector3(0.98, 0.004, 0.008), "galv", [])
		P.pipe(k, xf * Vector3(-1.5 + i * 1.25, 0, -0.22), xf * Vector3(-1.5 + i * 1.25, 1.08, -0.25), 0.02, "frame_steel", 6)
	P.solid(k, xf * Vector3(-2.1, 0, -0.3), xf * Vector3(1.6, 1.1, 0.95))
	for i in 4:
		k._draw_box(Transform3D(Basis(), xf * Vector3(-1.2 + i * 0.42, 0.12, -0.75)), Vector3(0.34, 0.24, 0.2), "plain_black", [])
		k._draw_box(Transform3D(Basis(), xf * Vector3(-1.3 + i * 0.42, 0.25, -0.75)), Vector3(0.05, 0.03, 0.05), "tool_red", [])


static func _chess(k: LandmarkKit, c: Vector3) -> void:
	k._draw_box(Transform3D(Basis(Vector3.UP, 0.1), c + Vector3(0, 0.29, 0)), Vector3(0.55, 0.58, 0.55), "crate_board", [])
	P.solid(k, c - Vector3(0.28, 0, 0.28), c + Vector3(0.28, 0.6, 0.28))
	for i in 64:
		var p := c + Basis(Vector3.UP, 0.1) * Vector3((i % 8 - 3.5) * 0.055, 0.588, (floori(i / 8.0) - 3.5) * 0.055)
		k._draw_box(Transform3D(Basis(Vector3.UP, 0.1), p), Vector3(0.055, 0.012, 0.055), "book_tan" if (i + i / 8) % 2 == 0 else "bench_wood", [])
		if i in [3, 4, 10, 12, 20, 27, 28, 35, 43, 49, 53, 59, 60, 62]:
			var tall := 0.10 if i in [4, 60, 3] else 0.06
			Smooth.lathe(k, Transform3D(Basis(), p + Vector3(0, 0.006, 0)), [[0.018, 0.0], [0.017, 0.01], [0.008, 0.02], [0.007, tall * 0.7], [0.014, tall * 0.8], [0.0, tall]], "dish_white" if i > 32 else "plain_black", 8)


# Bulbs on a cable: [[x, y, z], ...] posts; the bulbs are little glowing balls, only a few of them real lamps.
static func _string_lights(k: LandmarkKit, path: Array) -> void:
	var n := 0
	for i in path.size() - 1:
		var a := Vector3(path[i][0], path[i][1], path[i][2]); var b := Vector3(path[i + 1][0], path[i + 1][1], path[i + 1][2])
		var m := maxi(2, roundi(a.distance_to(b) / 1.3))
		var last := a
		for j in range(1, m + 1):
			var t := j / float(m)
			var p := a.lerp(b, t) - Vector3(0, 0.35 * 4.0 * t * (1.0 - t), 0)
			P.pipe(k, last, p, 0.007, "plain_black", 5)
			if j < m:
				WornDress.ball(k, Transform3D(Basis(), p - Vector3(0, 0.05, 0)), 0.032, "bulb_warm", 5)
				n += 1
				if n % 9 == 4:
					WornTrim.lamp(k, p - Vector3(0, 0.2, 0), Color(1.0, 0.72, 0.4), 0.7, 5.0, "String")
			last = p


static func _cable(k: LandmarkKit, pts: Array) -> void:
	for i in pts.size() - 1:
		P.pipe(k, pts[i], pts[i + 1], 0.018, "plain_black", 6)


# At the foot of ladder A: the generator, switch box and cable drum that feed the transmitter: what the last fight is about.
static func _power(k: LandmarkKit, c: Vector3) -> void:
	k._draw_box(Transform3D(Basis(), c + Vector3(0, 0.62, 0)), Vector3(1.0, 0.8, 1.7), "machine_green", [])
	k._draw_box(Transform3D(Basis(), c + Vector3(0, 0.12, 0)), Vector3(1.1, 0.16, 1.9), "frame_steel", [])
	for i in 7:
		k._draw_box(Transform3D(Basis(), c + Vector3(0.51, 0.4 + i * 0.07, 0.3)), Vector3(0.02, 0.03, 0.8), "plain_black", [])
	P.pipe(k, c + Vector3(-0.2, 1.0, -0.6), c + Vector3(-0.2, 1.65, -0.6), 0.04, "rust", 8)
	Smooth.lathe(k, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c + Vector3(0.0, 1.13, 0.1)), [[0.0, 0.0], [0.16, 0.0], [0.16, 0.6], [0.0, 0.6]], "tool_red", 14)
	k._draw_box(Transform3D(Basis(), c + Vector3(0.0, 0.75, 1.45)), Vector3(0.35, 1.5, 0.6), "machine_grey", [])
	k._draw_box(Transform3D(Basis(), c + Vector3(0.19, 1.1, 1.45)), Vector3(0.03, 0.3, 0.4), "led_amber", [])
	P.solid(k, c - Vector3(0.55, 0, 0.95), c + Vector3(0.55, 1.05, 0.95))
	P.solid(k, c + Vector3(-0.2, 0, 1.15), c + Vector3(0.2, 1.5, 1.75))
	var q := c + Vector3(-0.3, 0.62, -2.2)
	Smooth.lathe(k, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), q + Vector3(-0.4, 0, 0)), [[0.0, 0.0], [0.62, 0.0], [0.62, 0.06], [0.34, 0.06], [0.36, 0.7], [0.62, 0.74], [0.62, 0.8], [0.0, 0.8]], "bench_wood", 20)
	P.solid(k, q - Vector3(0.45, 0.62, 0.6), q + Vector3(0.45, 0.6, 0.6))


static func _headhouse_top(k: LandmarkKit, d: Dictionary) -> void:
	var y := float(d.measured.headhouse[4])
	P.pipe(k, Vector3(4.4, y + 7.5, -39.3), Vector3(4.4, y + 12.0, -39.3), 0.05, "frame_steel", 8)
	WornDress.ball(k, Transform3D(Basis(), Vector3(4.4, y + 12.1, -39.3)), 0.16, "beacon_red", 10)
	k._draw_box(Transform3D(Basis(), Vector3(1.7, y + 0.6, -41.8)), Vector3(1.6, 1.2, 1.6), "galv", [])   # old fan housing
	P.solid(k, Vector3(0.9, y, -42.6), Vector3(2.5, y + 1.2, -41.0))
	WornFurniture.chair(k, Transform3D(Basis(Vector3.UP, 1.4), Vector3(7.6, y, -36.0)), "office_vinyl", "frame_steel", "shell")
	WornFurniture.crate(k, Transform3D(Basis(Vector3.UP, 0.3), Vector3(7.7, y, -35.1)), Vector3(0.5, 0.45, 0.5), "crate_board")
