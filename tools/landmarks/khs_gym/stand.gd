# KhsGym stand - the bleachers along the west wall (D-218): eight rows of worn benches on boxed steps, three stairs (ramps underneath), the
# walkway at the wall where Hunter shoots from, and what he keeps at each of his places. Rows can't be climbed on foot, the stairs can.
# Tool only. Depends on: LandmarkKit, khs_gym.gd (k_tube).
extends RefCounted


static func build(k: LandmarkKit, g: Dictionary, rng: RandomNumberGenerator) -> void:
	var b: Dictionary = g.bleachers
	var y := float(g.floor_y)
	var x0 := float(b.x0)
	var x1 := float(b.x1)
	var run := float(b.row_run)
	var rise := float(b.row_rise)
	var rows := int(b.rows)
	var half := float(b.aisle_w) * 0.5
	var blocks: Array = []  # [z0, z1] between the stairs
	var z := float(b.z0)
	for a: float in b.aisles:
		blocks.append([z, a - half])
		z = a + half
	blocks.append([z, float(b.z1)])
	for i in rows:
		var front := x1 - i * run
		var top := y + (i + 1) * rise
		for s: Array in blocks:
			var a := float(s[0])
			var e := float(s[1])
			k.block(Vector3(x0, y, a), Vector3(front, top, e), "", true)
			k.block(Vector3(front - 0.05, top - rise, a), Vector3(front, top - 0.03, e), "gym_bench_dark" if i else "gym_steel_blue", false)
			k.block(Vector3(front - run, top - 0.03, a), Vector3(front - 0.02, top, e), "gym_bench_dark", false)
			if i == rows - 1:
				continue
			# the bench: two boards on brackets, here and there one missing or loose
			for board in 2:
				var at := a + 0.05
				while at < e - 0.2:
					var to := minf(at + 3.6, e - 0.05)
					var r := rng.randf()
					if r > 0.05:
						var c := Vector3(front - 0.2 - board * 0.17, top + 0.40 - rise * 0.0, (at + to) * 0.5)
						k.box_xf(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.012, 0.012) if r > 0.12 else 0.05, 0, 0)), c), Vector3(0.155, 0.045, to - at - 0.012), "gym_bench", false)
					at = to
			var p := a + 0.5
			while p < e:
				k.block(Vector3(front - 0.42, top, p - 0.025), Vector3(front - 0.12, top + 0.375, p + 0.025), "gym_steel", false)
				p += 1.8
	# stairs: half steps, gold nosing, a ramp to walk on
	var walk := x0 + float(b.walk_w)
	for a: float in b.aisles:
		k.ramp(Vector3(x1 + 0.1, y - 0.02, a), Vector3(walk, y + rows * rise, a), half * 2.0, 0.2, "")
		for i in rows * 2:
			var front := x1 - i * run * 0.5
			var top := y + (i + 1) * rise * 0.5
			k.block(Vector3(front - run * 0.5, y if i == 0 else top - rise, a - half), Vector3(front, top - 0.02, a + half), "gym_steel", false)
			k.block(Vector3(front - run * 0.5, top - 0.02, a - half), Vector3(front, top, a + half), "gym_bench_dark", false)
			k.block(Vector3(front - 0.05, top, a - half), Vector3(front, top + 0.006, a + half), "gym_gold", false)
	k.block(Vector3(x0, y, float(b.z0)), Vector3(walk + 0.001, y + rows * rise - 0.01, float(b.z1)), "", true)
	k.block(Vector3(x0, y + rows * rise - 0.03, float(b.z0)), Vector3(walk, y + rows * rise + 0.002, float(b.z1)), "gym_bench_dark", false)
	var up := y + rows * rise
	for e: float in [float(b.z0), float(b.z1)]:  # closed ends with a rail
		for i in rows:
			k.block(Vector3(x0, y + i * rise, e - 0.03), Vector3(x1 - i * run, y + (i + 1) * rise, e + 0.03), "gym_steel_blue", false)
		var out := 0.05 if e > 80.0 else -0.05
		for h: float in [0.55, 1.05]:
			_rail(k, Vector3(x1 - 0.1, y + rise + h, e + out), Vector3(walk, up + h, e + out))
			_rail(k, Vector3(walk, up + h, e + out), Vector3(x0, up + h, e + out))
		for i in 5:
			var t := i / 4.0
			var p := Vector3(lerpf(x1 - 0.1, walk, t), lerpf(y + rise, up, t), e + out)
			_rail(k, p, p + Vector3(0, 1.05, 0))
	_places(k, g, up, rng)


static func _rail(k: LandmarkKit, a: Vector3, b: Vector3) -> void:
	KhsGym.k_tube(k, a, b, 0.024, "gym_galv", 6)


# What he keeps up there: at every place a mat to kneel on, brass on the boards, a tally; one has his chair, one his thermos and a radio.
static func _places(k: LandmarkKit, g: Dictionary, up: float, rng: RandomNumberGenerator) -> void:
	var x := float(g.bleachers.x0)
	var i := 0
	for z: float in g.perches:
		k.box(Vector3(x + 0.95, up + 0.03, z), Vector3(0.6, 0.05, 1.0), "gym_pad" if i % 2 else "gym_brown", rng.randf_range(-0.15, 0.15), false)
		for n in 9:
			var c := Vector3(x + rng.randf_range(0.4, 1.5), up + 0.012, z + rng.randf_range(-0.8, 0.8))
			KhsGym.k_tube(k, c, c + Vector3(cos(n * 1.9), 0.0, sin(n * 1.9)) * 0.05, 0.007, "gym_gold", 5)
		var tally := 3 + (i * 5) % 7
		for n in tally:  # one scratch a shot, one across for five
			var s := Vector3(x + 0.03, up + 1.35, z - 0.35 + n * 0.07)
			if n % 5 == 4:
				k.box_xf(Transform3D(Basis(Vector3.RIGHT, 1.1), s - Vector3(0, 0, 0.17)), Vector3(0.012, 0.36, 0.014), "gym_paper", false)
			else:
				k.box(s, Vector3(0.012, 0.2, 0.014), "gym_paper", 0.0, false)
		i += 1
	var c := Vector3(x + 0.45, up, float(g.perches[2]) + 1.4)
	k.box(c + Vector3(0, 0.24, 0), Vector3(0.42, 0.48, 0.42), "gym_bench_dark", 0.1, false)  # a crate: thermos, cup, field radio
	k.cylinder(c + Vector3(-0.08, 0.48, 0.05), 0.045, 0.26, "gym_steel_blue", 10)
	k.cylinder(c + Vector3(0.1, 0.48, -0.1), 0.04, 0.08, "gym_red", 10)
	k.box(c + Vector3(0.05, 0.56, 0.12), Vector3(0.12, 0.16, 0.08), "gym_rubber", 0.4, false)
