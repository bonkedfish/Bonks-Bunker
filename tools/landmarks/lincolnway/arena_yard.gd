# ArenaYard - D-227 round the futsal arena: what the people who play here nightly have dragged together. Stands of pallets, scaffold and car seats with a crowd that never
# leaves (shop dummies), score boards from scrap, the loudspeaker with its tape, lamp poles from the railway, a water barrel as the stake, the turf workshop, the way in.
# Low and outside the camera's way (the match camera stays within 1.25 m of the boards). Side frames as in arena_cage.gd: x along, +z out of the pitch.
# Depends on: PlaceMesh, park_pen.gd, arena_cage.gd, bars/{fittings, camp, seating}.gd, places/street.gd, data/landmarks/futsal_court.json.
extends RefCounted

const P := preload("res://tools/landmarks/lincolnway/park_pen.gd")
const Cage := preload("res://tools/landmarks/lincolnway/arena_cage.gd")
const F := preload("res://tools/landmarks/bars/fittings.gd")
const Camp := preload("res://tools/landmarks/bars/camp.gd")
const Seat := preload("res://tools/landmarks/bars/seating.gd")
const Street := preload("res://tools/landmarks/places/street.gd")
const WARM := Color(1.0, 0.66, 0.30)


static func build(r: PlaceMesh, c: Dictionary, d: Dictionary) -> void:
	_lights(r, c, d)
	for side in 2:
		Cage.enter(r, c, side)
		_scoreboard(r, side)
		r.pop()
	Cage.enter(r, c, 1)
	_way_in(r, c)
	_home_stand(r)
	r.pop()
	Cage.enter(r, c, 0)
	_away_stand(r)
	r.pop()
	Cage.enter(r, c, 2)
	_workshop(r, float(c.goal_d))
	r.pop()
	Cage.enter(r, c, 3)
	_tyre_end(r, float(c.goal_d))
	r.pop()


static func _lights(r: PlaceMesh, c: Dictionary, d: Dictionary) -> void:
	var h := float(d.light_h)
	var tops := []
	for i in (d.lights as Array).size():
		var l: Array = d.lights[i]
		var out := signf(float(l[0]))
		var p := Vector3(float(l[0]) + out * 1.2, 0, l[1])
		r.push(p, 0, 0, out * -1.5 if i % 2 == 0 else 0.8)
		r.vary(Color(0.40, 0.32, 0.25), 0.1)
		r.turned(Vector3.ZERO, [[0.17, -0.4], [0.165, 0.0], [0.145, h * 0.6], [0.125, h], [0.0, h + 0.02]], "plank", 12)
		P.beam(r, Vector3(-out * 0.45, h - 0.35, -0.75), Vector3(-out * 0.45, h - 0.35, 0.75), 0.10, 0.09, Color(0.42, 0.34, 0.26))
		P.beam(r, Vector3(-out * 0.45, h - 0.35, 0), Vector3(0, h - 0.9, 0), 0.07, 0.07, P.RUST, "rust")
		P.beam(r, Vector3(-out * 0.45, h - 0.35, 0), Vector3(0, h - 0.35, 0), 0.08, 0.08, P.RUST, "rust")
		for k in 4:  # irons to climb
			r.tint(0.3, 0.22, 0.17)
			r.pipe(Vector3(-0.22, 2.6 + k * 0.5, 0.1 * (1 if k % 2 else -1)), Vector3(0.22, 2.6 + k * 0.5, 0.1 * (1 if k % 2 else -1)), 0.012, "iron", 5)
		r.vary(Color(0.36, 0.37, 0.35), 0.1)
		r.soft(Vector3(0, 1.5, 0.2), Vector3(0.34, 0.5, 0.2), 0.02, "paint")
		r.pop()
		for e: float in [-0.5, 0.5]:  # two lamps a pole; one of each pair works, one pole's buzzes
			var on := e * out > 0.0
			var kind := (1.0 if i == int(d.tired_light) else 0.0) if on else (-1.0 if i % 2 else 2.0)
			P.flood(r, p + Vector3(-out * 0.52, h - 0.52, e), kind, 42.0, -out * 90.0 + e * 24.0 * -out, 14.0 if not on and i == 3 else 0.0)
		tops.append(p + Vector3(0, h - 0.6, 0))
	P.cable(r, tops[0], tops[2], 1.0)
	P.cable(r, tops[1], tops[3], 1.1)
	P.cable(r, tops[2], tops[3], 1.3)
	# fairy lights: twice across the cage's end posts and down to the stands
	var hw := float(c.width) * 0.5 + 0.16
	var hl := float(c.length) * 0.5 + 0.16
	var y := float(c.net_h) - 0.18
	for q: Array in [[Vector3(-hw, y, -hl), Vector3(-hw, y, hl)], [Vector3(hw, y, -hl), Vector3(hw, y, hl)]]:
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		for i in 7:
			var m := a.lerp(b, i / 7.0)
			var e := a.lerp(b, (i + 1) / 7.0)
			var col: Color = WARM if i % 3 != 1 else [Color(0.95, 0.36, 0.22), Color(0.36, 0.72, 0.42), Color(0.95, 0.80, 0.42)][(i / 3) % 3]
			F.string_lights(r, m, e, 0.42, 10, col, 0.038)


# Behind the glowing numbers (FutsalPitch): tin and plywood painted black, on two rails, bulbs round it.
static func _scoreboard(r: PlaceMesh, side: int) -> void:
	r.push(Vector3(0, 3.70, 0.34), 0, 0, 1.2 if side == 0 else -0.9)
	for i in 4:
		r.vary(Color(0.062, 0.064, 0.060), 0.2)
		r.box(Vector3(-2.7 + i * 1.35 + 0.01, -0.92, 0.0), Vector3(-2.7 + (i + 1) * 1.35 - 0.01, 0.92, 0.035), "wood")
	r.vary(Color(0.50, 0.44, 0.38), 0.1)
	for q: Array in [[-2.8, 0.90, 5.6, 0.11], [-2.8, -1.01, 5.6, 0.11]]:
		r.box(Vector3(q[0], q[1], -0.03), Vector3(float(q[0]) + float(q[2]), float(q[1]) + float(q[3]), 0.05), "rust")
	for x: float in [-2.80, 2.70]:
		r.box(Vector3(x, -1.0, -0.03), Vector3(x + 0.10, 1.0, 0.05), "rust")
	r.plain()
	var ring := PackedVector3Array()
	for i in 23:
		ring.append(Vector3(-2.75 + i * 0.25, 1.07, 0.0))
	r.dead_share = 0.2
	r.bulbs(ring, 0.036, 2.0, WARM)
	r.dead_share = 0.0
	r.vary(Color(0.55, 0.57, 0.52), 0.1)  # the back: tin
	r.box(Vector3(-2.72, -0.95, 0.036), Vector3(2.72, 0.95, 0.05), "corrugated")
	r.pop()
	for x: float in [-2.2, 2.2]:
		r.vary(P.TIMBER, 0.1)
		r.soft(Vector3(x, 2.35, 0.47), Vector3(0.13, 4.7, 0.13), 0.015, "plank")
		P.beam(r, Vector3(x, 2.4, 0.5), Vector3(x, 0.0, 1.45), 0.09, 0.09)
		r.solid(Vector3(x, 1.2, 0.47), Vector3(0.14, 2.4, 0.14))
	# the loudspeaker with the tape of a real crowd
	r.push(Vector3(2.95 if side == 1 else -2.95, 4.35, 0.45), 160)
	r.vary(Color(0.46, 0.45, 0.40), 0.08)
	r.push(Vector3.ZERO, 0, 90)
	r.turned(Vector3.ZERO, [[0.10, -0.34], [0.11, -0.12], [0.06, -0.10], [0.09, 0.06], [0.20, 0.24], [0.34, 0.34], [0.33, 0.35], [0.18, 0.24], [0.05, 0.08], [0.0, 0.08]], "paint", 16)
	r.pop()
	r.pop()
	r.vary(P.RUST, 0.1)
	r.pipe(Vector3(2.75 if side == 1 else -2.75, 0, 0.62), Vector3(2.75 if side == 1 else -2.75, 4.5, 0.62), 0.04, "rust", 7)
	P.cable(r, Vector3(2.75 if side == 1 else -2.75, 4.2, 0.62), Vector3(-10.0, 5.2, 0.3), 0.5)


# The side to the car park: two poles with the banner, the path, a board with the rules of the house. The red gate is at x -6.
static func _way_in(r: PlaceMesh, c: Dictionary) -> void:
	var gx := float(Cage.gap(c, 1)[0])
	for e: float in [-1.0, 1.0]:
		r.vary(Color(0.40, 0.32, 0.25), 0.1)
		r.turned(Vector3(gx + e * 3.0, 0, 5.2), [[0.12, 0.0], [0.10, 4.3], [0.0, 4.32]], "plank", 10)
		r.solid_round(Vector3(gx + e * 3.0, 0, 5.2), 0.12, 4.3)
		Street.pallets(_at(r, Vector3(gx + e * 3.9, 0, 5.2), 8.0 * e), 3)
		r.pop()
	r.vary(Color(0.62, 0.58, 0.48), 0.05)
	r.push(Vector3(gx, 3.62, 5.2), 0, 0, -1.4)
	r.box(Vector3(-2.95, -0.36, -0.012), Vector3(2.95, 0.36, 0.0), "cloth")
	P.sheet(r, "banner_0", Vector3(0, 0, 0.008), Vector3(0, 0, 1), 5.9, 0.0, 0.72)
	P.sheet(r, "banner_0", Vector3(0, 0, -0.02), Vector3(0, 0, -1), 5.9, 0.0, 0.72)
	r.pop()
	F.string_lights(r, Vector3(gx - 3.0, 4.25, 5.2), Vector3(gx + 3.0, 4.25, 5.2), 0.22, 12, WARM, 0.034)
	for e: float in [-1.0, 1.0]:
		F.string_lights(r, Vector3(gx + e * 3.0, 4.2, 5.2), Vector3(gx + e * 1.2, 4.9, 0.2), 0.35, 8, WARM, 0.034)
	# duckboards from the poles to the gate
	for i in 8:
		r.vary(Color(0.56, 0.45, 0.32), 0.14)
		r.soft(Vector3(gx + r.rng.randf_range(-0.05, 0.05), 0.035, 1.95 + i * 0.42), Vector3(2.1, 0.05, 0.36), 0.008, "plank", r.rng.randf_range(-3, 3))
	# house rules, the odds
	r.push(Vector3(gx + 2.35, 0, 2.6), 14)
	for x: float in [-0.62, 0.62]:
		P.beam(r, Vector3(x, 0, 0), Vector3(x, 1.75, 0.0), 0.08, 0.08)
	r.vary(Color(0.075, 0.08, 0.075), 0.1)
	r.box(Vector3(-0.72, 0.62, -0.03), Vector3(0.72, 1.70, 0.03), "wood")
	P.sheet(r, "chalk_2", Vector3(0, 1.42, 0.036), Vector3(0, 0, 1), 1.3)
	P.sheet(r, "chalk_1", Vector3(0, 0.94, 0.036), Vector3(0, 0, 1), 1.3)
	r.solid(Vector3(0, 0.9, 0), Vector3(1.5, 1.8, 0.12))
	r.pop()
	F.mess(r, Vector3(gx, 0.0, 6.4), 2.2, 14)


static func _at(r: PlaceMesh, p: Vector3, yaw := 0.0) -> PlaceMesh:
	r.push(p, yaw)
	return r


# Scaffold and planks with a tarpaulin, 9 m, three rows; the crowd sits in it.
static func _home_stand(r: PlaceMesh) -> void:
	r.push(Vector3(-1.2, 0, 2.5))
	P.bleacher(r, 9.6, 3, 0.08)
	var scarf := [Color(0.55, 0.14, 0.10), Color(0.62, 0.58, 0.48), Color(0.20, 0.30, 0.42), Color(0.44, 0.40, 0.18), Color(0.30, 0.22, 0.30)]
	for q: Array in [[1.1, 0, 4.0], [2.3, 1, -8.0], [3.0, 1, 6.0], [5.6, 0, -5.0], [6.7, 2, 12.0], [8.5, 1, -14.0]]:
		F.dummy(r, Vector3(q[0], 0.44 + int(q[1]) * 0.30 - 0.52, 0.22 + int(q[1]) * 0.62), float(q[2]), "sit", scarf[int(float(q[0]) * 7.0) % 5], int(q[1]) == 1)
	for x: float in [-0.15, 4.8, 9.75]:  # roof on scaffold tube
		r.vary(P.RUST, 0.12)
		r.pipe(Vector3(x, 0, -0.1), Vector3(x, 2.95, -0.1), 0.028, "rust", 7)
		r.pipe(Vector3(x, 0, 2.2), Vector3(x, 2.35, 2.2), 0.028, "rust", 7)
		r.pipe(Vector3(x, 2.92, -0.25), Vector3(x, 2.30, 2.4), 0.028, "rust", 7)
		r.solid(Vector3(x, 1.4, 2.2), Vector3(0.08, 2.8, 0.08))
	r.vary(Color(0.24, 0.34, 0.40), 0.05)
	var n := 12
	for i in n:  # the tarpaulin hangs between the tubes
		for j in 4:
			var f := func(a: int, b: int) -> Vector3:
				var u := float(a) / n
				var v := float(b) / 4.0
				var bay := fmod(u * 2.0, 1.0)
				return Vector3(-0.25 + 10.1 * u, lerpf(2.95, 2.33, v) - 0.24 * sin(PI * bay) * sin(PI * clampf(v, 0.1, 0.9)), lerpf(-0.3, 2.45, v))
			var q := [f.call(i, j), f.call(i, j + 1), f.call(i + 1, j + 1), f.call(i + 1, j)]
			r.quad(q[0], q[1], q[2], q[3], "cloth")
			r.quad(q[3], q[2], q[1], q[0], "cloth")
	r.plain()
	P.sheet(r, "banner_2", Vector3(4.8, 1.05, 2.26), Vector3(0, 0, 1), 4.2)
	r.vary(Color(0.45, 0.42, 0.36), 0.05)
	r.box(Vector3(2.65, 0.58, 2.22), Vector3(6.95, 1.52, 2.25), "cloth")
	F.string_lights(r, Vector3(-0.15, 2.9, -0.12), Vector3(4.8, 2.9, -0.12), 0.18, 10, WARM, 0.032)
	F.string_lights(r, Vector3(4.8, 2.9, -0.12), Vector3(9.75, 2.9, -0.12), 0.20, 10, WARM, 0.032)
	r.pop()
	# the stake, and somebody's sofa
	r.push(Vector3(10.6, 0, 2.7), -24)
	Seat.barrel(r, Vector3.ZERO, 0.92, 0.33, Color(0.30, 0.40, 0.46))
	Seat.barrel(r, Vector3(0.74, 0, 0.1), 0.92, 0.33, Color(0.30, 0.40, 0.46))
	P.sheet(r, "chalk_3", Vector3(0.34, 1.30, -0.03), Vector3(0, 0, -1), 1.15)
	r.vary(Color(0.08, 0.08, 0.08), 0.1)
	r.box(Vector3(-0.28, 1.02, -0.02), Vector3(0.96, 1.58, 0.02), "wood")
	P.beam(r, Vector3(0.34, 0.6, 0.03), Vector3(0.34, 1.3, 0.03), 0.06, 0.06)
	r.pop()
	r.push(Vector3(-10.6, 0, 2.6), 4)
	Seat.sofa(r, Vector3.ZERO, 180, 2.1, Color(0.36, 0.30, 0.17), "cloth")
	Seat.crate(r, Vector3(-1.45, 0, -0.1), Vector3(0.5, 0.36, 0.4), 12, Color(0.8, 0.62, 0.45), true, true)
	Camp.drum(r, Vector3(2.0, 0, 0.3), true)
	Seat.chair(r, Vector3(2.9, 0, 0.1), 150, "bent", Color(0.42, 0.36, 0.30))
	r.pop()


# Pallets, tyres and a bench out of a van.
static func _away_stand(r: PlaceMesh) -> void:
	r.push(Vector3(-0.6, 0, 2.5))
	for i in 5:
		Street.pallets(_at(r, Vector3(0.6 + i * 1.24, 0, 0.5), 0.0), 3)
		r.pop()
		Street.pallets(_at(r, Vector3(0.6 + i * 1.24, 0, 1.55), 0.0), 5 if i != 3 else 4)
		r.pop()
	for q: Array in [[0.9, 0.44, 0.45, 5.0], [3.3, 0.73, 1.5, -10.0], [5.4, 0.44, 0.5, 14.0]]:
		F.dummy(r, Vector3(q[0], float(q[1]) - 0.50, q[2]), q[3], "sit", Color(0.20, 0.32, 0.50), false)
	r.push(Vector3(2.0, 0.44, 0.5), -6)  # car seats
	r.vary(Color(0.20, 0.19, 0.20), 0.1)
	r.soft(Vector3(0, 0.12, 0), Vector3(1.25, 0.20, 0.50), 0.06, "vinyl")
	r.soft(Vector3(0, 0.44, 0.27), Vector3(1.25, 0.55, 0.16), 0.06, "vinyl", 0, 12)
	r.pop()
	r.pop()
	for q: Array in [[8.0, 2.7, 4], [8.75, 2.75, 3], [8.3, 3.4, 5], [9.4, 3.0, 2]]:
		P.tyres(r, Vector3(q[0], 0, q[1]), q[2])
	P.tyre(r, Vector3(9.9, 0.34, 2.4), 0.34, 60, true)
	r.push(Vector3(-10.4, 0, 2.7), -4)
	P.picnic(r, Vector3.ZERO, 0)
	Seat.crate(r, Vector3(-1.7, 0, 0.3), Vector3(0.5, 0.36, 0.4), -20, Color(0.8, 0.62, 0.45), true, true)
	F.mess(r, Vector3(0.6, 0, 1.2), 1.4, 12)
	r.pop()
	# somebody keeps score of the year on a sheet of tin
	r.push(Vector3(-13.8, 0, 2.4), 6)
	for x: float in [-0.8, 0.8]:
		P.beam(r, Vector3(x, 0, 0.05), Vector3(x, 1.9, 0.05), 0.08, 0.08)
	r.vary(Color(0.24, 0.26, 0.25), 0.08)
	r.box(Vector3(-0.95, 0.7, -0.02), Vector3(0.95, 1.85, 0.02), "corrugated")
	r.mark(Vector3(0, 1.22, -0.03), Vector3(0, 0, -1), 1.3, 0.95, 7)
	P.sheet(r, "chalk_0", Vector3(0, 1.72, -0.032), Vector3(0, 0, -1), 1.2)
	r.solid(Vector3(0, 0.95, 0), Vector3(1.95, 1.9, 0.14))
	r.pop()


# Behind the north goal: rolls of turf out of other people's stadiums, spare boards, glue, a bench.
static func _workshop(r: PlaceMesh, gd: float) -> void:
	r.push(Vector3(0, 0, gd + 2.0))
	for q: Array in [[-6.6, 0.24, 0.5, 0.24, 3.8], [-6.5, 0.24, 1.02, 0.24, 3.6], [-6.7, 0.66, 0.78, 0.22, 3.7]]:
		r.push(Vector3(q[0], q[1], q[2]), 0, 0, 90)
		var rad := float(q[3])
		r.vary(Color(0.24, 0.27, 0.14), 0.12)
		r.turned(Vector3(0, -float(q[4]) * 0.5, 0), [[0.0, 0.0], [rad, 0.0], [rad, q[4]], [0.0, q[4]]], "turf", 14)
		r.tint(0.09)
		for e: float in [-1.0, 1.0]:
			r.ring(Vector3(0, e * float(q[4]) * 0.501, 0), rad * 0.62, 0.012, "rubber", 20)
			r.ring(Vector3(0, e * float(q[4]) * 0.501, 0), rad * 0.32, 0.012, "rubber", 16)
		r.pop()
	r.solid(Vector3(-6.6, 0.45, 0.76), Vector3(3.8, 0.9, 1.05))
	r.push(Vector3(-2.6, 0, 0.7), 176)
	for y: float in [0.82, 0.30]:
		P.beam(r, Vector3(-1.1, y, 0), Vector3(1.1, y, 0), 0.06, 0.62)
	for q: Vector2 in [Vector2(-1.0, -0.26), Vector2(1.0, -0.26), Vector2(-1.0, 0.26), Vector2(1.0, 0.26)]:
		P.beam(r, Vector3(q.x, 0, q.y), Vector3(q.x, 0.8, q.y), 0.08, 0.08)
	r.solid(Vector3(0, 0.42, 0), Vector3(2.2, 0.85, 0.64))
	for q: Array in [[-0.8, 0.0, Color(0.55, 0.53, 0.48)], [-0.52, 0.1, Color(0.62, 0.60, 0.52)], [0.1, -0.1, Color(0.5, 0.2, 0.14)]]:
		r.vary(q[2], 0.1)
		r.turned(Vector3(q[0], 0.85, q[1]), [[0.0, 0.0], [0.10, 0.0], [0.10, 0.22], [0.104, 0.23], [0.09, 0.23], [0.085, 0.18], [0.0, 0.17]], "paint", 14)
	r.pop()
	for i in 4:  # spare boards leaning on a trestle
		r.vary([Color(0.60, 0.58, 0.50), Color(0.56, 0.46, 0.33), Color(0.40, 0.20, 0.15), Color(0.62, 0.60, 0.52)][i], 0.08)
		r.bx(Vector3(2.6 + i * 0.06, 0.48, 0.35 + i * 0.07), Vector3(1.9, 0.94, 0.03), "paint" if i != 1 else "wood", 0, 11)
	r.solid(Vector3(2.7, 0.45, 0.45), Vector3(2.0, 0.9, 0.5))
	for q: Array in [[4.6, 0.3, 4.9, 1.45], [4.85, 0.3, 5.2, 1.5]]:  # shovel, broom
		r.vary(P.TIMBER, 0.1)
		r.pipe(Vector3(q[0], 0.02, 0.2), Vector3(q[2], q[3], 0.55), 0.016, "plank", 6)
	P.weeds(r, Vector3(0, 0, 1.4), Vector2(7.5, 0.5), 40)
	r.pop()


# Behind the south goal: a wall of tyres against wild shots, and the heap of everything that broke.
static func _tyre_end(r: PlaceMesh, gd: float) -> void:
	r.push(Vector3(0, 0, gd + 2.1))
	for i in 9:
		P.tyres(r, Vector3(-3.0 + i * 0.70, 0, 0.1 + 0.06 * (i % 2)), 3 if i % 4 != 2 else 2, 0.34)
	r.push(Vector3(6.2, 0, 0.5), 20)
	for q: Array in [[0, 0.1, 0, 1.8, 0.04, 0.9, 8, 4, 0], [0.4, 0.22, 0.2, 1.6, 0.035, 0.8, 50, -6, 5], [-0.3, 0.34, 0.1, 1.9, 0.03, 0.7, -30, 7, -4]]:
		r.vary([Color(0.60, 0.58, 0.50), Color(0.50, 0.42, 0.30), Color(0.40, 0.20, 0.15)][int(float(q[1]) * 10) % 3], 0.1)
		r.bx(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), "paint", q[6], q[7], q[8])
	r.vary(Color(0.7, 0.68, 0.62), 0.05)
	r.pipe(Vector3(-1.2, 0.3, -0.4), Vector3(1.4, 0.9, 0.5), 0.05, "paint", 10)
	r.pipe(Vector3(-0.9, 0.12, 0.7), Vector3(1.0, 0.5, -0.7), 0.045, "rust", 10)
	r.solid(Vector3(0, 0.25, 0), Vector3(2.0, 0.5, 1.4))
	r.pop()
	P.weeds(r, Vector3(3.0, 0, 1.0), Vector2(6.0, 0.7), 46)
	r.pop()
