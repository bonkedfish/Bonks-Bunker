# LadderRun - D-219 a caged steel ladder up a wall in several pieces: they change sides at grated rest platforms, so a slip ends on the platform below.
# xf = the foot on the wall's face, +z out of the wall. levels = heights of the foot, every platform and the top. Makes the Ladder nodes, the look and the
# collision (platform floors, railings, cage). Tool time only. Depends on: ElevatorParts, Ladder, data/tuning/ladder.json.
extends RefCounted

const P := preload("res://tools/landmarks/elevator/parts.gd")
const OFF := 0.22     # rungs in front of the wall
const SIDE := 0.65    # the pieces hang this far left / right
const HALF := 0.25


# m = material ids {ladder, cage, rail, grate, frame}; over_edge = m from the wall's face to where the feet land on top.
static func build(k: LandmarkKit, xf: Transform3D, levels: Array, label: String, m: Dictionary, over_edge := 0.75) -> void:
	var keep := k.frame
	k.frame = keep * xf
	var u := SIDE
	for i in levels.size() - 1:
		var last := i == levels.size() - 2
		_piece(k, u, float(levels[i]), float(levels[i + 1]), last, m)
		var l := Ladder.new()
		l.name = "%s_%d" % [label, i + 1]
		l.height = float(levels[i + 1]) - float(levels[i])
		l.top_exit = Vector3(0, 0, -OFF - over_edge) + Vector3.UP * l.height if last else Vector3(-2.0 * u, l.height, 0.42)
		l.bottom_exit = Vector3(0, 0, 0.75)
		l.transform = k.frame * Transform3D(Basis(), Vector3(u, levels[i], OFF))
		k.root.add_child(l)
		if not last:
			_platform(k, u, float(levels[i + 1]), m)
		u = -u
	k.frame = keep


# x (along the wall) of the piece that reaches the top: the railing's gap.
static func top_side(levels: Array) -> float:
	return SIDE if levels.size() % 2 == 0 else -SIDE


static func _piece(k: LandmarkKit, u: float, y0: float, y1: float, last: bool, m: Dictionary) -> void:
	var steel: String = m.ladder
	var t := Ladder.tuning()
	var over := float(t.rail_over_top)
	for s: float in [-HALF, HALF]:
		P.bar(k, Vector3(u + s, y0, OFF), Vector3(u + s, y1 + over, OFF), 0.012, 0.065, steel)
		var y := y0 + 0.6
		while y < y1 - 0.2:  # stand-offs into the concrete
			P.bar(k, Vector3(u + s, y, -0.15), Vector3(u + s, y, OFF), 0.012, 0.05, steel)
			y += 2.4
		if last:  # rails bend back to the deck
			P.bar(k, Vector3(u + s, y1 + over, OFF), Vector3(u + s, y1 + over, -0.12), 0.012, 0.065, steel)
			P.bar(k, Vector3(u + s, y1 + over, -0.12), Vector3(u + s, y1, -0.12), 0.012, 0.065, steel)
	var step := float(t.rung_step)
	var n := floori((y1 - y0) / step + 0.01)
	for i in range(1, n + (1 if last else 4)):
		P.pipe(k, Vector3(u - HALF, y0 + i * step, OFF), Vector3(u + HALF, y0 + i * step, OFF), 0.0135, steel, 6)
	var hoop := [Vector2(-0.27, 0.0), Vector2(-0.43, 0.22), Vector2(-0.42, 0.50), Vector2(-0.24, 0.78), Vector2(0.0, 0.88), Vector2(0.24, 0.78), Vector2(0.42, 0.50), Vector2(0.43, 0.22), Vector2(0.27, 0.0)]
	var c0 := y0 + 2.3
	var c1 := y1 + (over if last else -0.12)
	var hoops := maxi(2, roundi((c1 - c0) / 1.15))
	for i in hoops + 1:
		var y := lerpf(c0, c1, float(i) / hoops)
		for j in hoop.size() - 1:
			P.bar(k, Vector3(u + hoop[j].x, y, OFF + hoop[j].y), Vector3(u + hoop[j + 1].x, y, OFF + hoop[j + 1].y), 0.008, 0.055, m.cage)
	for j in range(1, hoop.size() - 1):
		var p := Vector3(u + hoop[j].x, 0, OFF + hoop[j].y)
		var flat := j in [3, 4, 5]
		P.bar(k, p + Vector3.UP * c0, p + Vector3.UP * c1, 0.045 if flat else 0.010, 0.010 if flat else 0.045, m.cage)
	for s: float in [-0.48, 0.48]:
		P.solid(k, Vector3(u + s - 0.03, c0, 0.0), Vector3(u + s + 0.03, c1, OFF + 0.92))
	P.solid(k, Vector3(u - 0.5, c0, OFF + 0.90), Vector3(u + 0.5, c1, OFF + 0.96))


# Rest platform at height y; the lower piece comes up at x = u through an opening, the next one starts at -u.
static func _platform(k: LandmarkKit, u: float, y: float, m: Dictionary) -> void:
	var s := signf(u)
	var w := 1.55
	var d := 1.62
	var a := u - s * 0.45   # opening from a to b
	var b := u + s * 0.45
	for r: Array in [[-s * w, 0.02, a, d], [b, 0.02, s * w, d], [a, 1.22, b, d]]:
		P.grating(k, [minf(r[0], r[2]), r[1], maxf(r[0], r[2]), r[3]], y, m.grate, m.frame)
	for x: float in [-w, -0.1, w]:
		P.bar(k, Vector3(x, y - 0.22, -0.3), Vector3(x, y - 0.22, d), 0.08, 0.16, m.frame)
		P.bar(k, Vector3(x, y - 1.35, -0.1), Vector3(x, y - 0.26, d - 0.15), 0.07, 0.07, m.frame)
	P.rail(k, Vector3(-w, y, 0.05), Vector3(-w, y, d), m.rail)
	P.rail(k, Vector3(-w, y, d), Vector3(w, y, d), m.rail)
	P.rail(k, Vector3(w, y, d), Vector3(w, y, 0.05), m.rail)
