# ArchwayLobby - D-218: the north tower's ground floor (tickets, a relief map of the trail, benches, the staff corner) and the landing room above with its lookout.
# Depends on: LandmarkKit, WornTrim, WornFurniture, smooth_kit.gd, museum_figures.gd.
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")
const Fig := preload("res://tools/landmarks/archway/museum_figures.gd")


static func build(k: LandmarkKit, tz: float, deck: float) -> void:
	var f := 0.05
	# posts and a timber gallery ceiling under the upper floor (x -6..10)
	WornTrim.beams(k, [-6.0, tz - 5.5, 10.0, tz + 5.5], deck - 0.4, 2.2, Vector2(0.24, 0.34), "timber")
	for x: float in [-5.8, 2.0]:
		for z: float in [-5.2, 5.2]:
			WornTrim.bx(k, Transform3D(Basis(), Vector3(x, (deck - 0.4) * 0.5, tz + z)), Vector3(0.32, deck - 0.4, 0.32), "timber", true)
			WornTrim.bx(k, Transform3D(Basis(), Vector3(x, 0.35, tz + z)), Vector3(0.46, 0.7, 0.46), "stone")
	WornTrim.room_trim(k, [-10.0, tz - 5.5, 10.0, tz + 5.5], f, deck - 0.4, {"skirt": "timber", "rail": "timber", "rail_y": 1.1, "gaps": {"e": [[tz - 1.6, tz + 1.6]], "s": [], "n": []}})
	WornTrim.door_frame(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(10.25, f, tz)), 3.0, 2.95, 0.5, "timber", 0.2)
	for s: float in [-1.0, 1.0]:
		WornTrim.door_leaf(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(9.93, f, tz + s * 1.55)), 1.42, 2.9, 6.0 if s < 0.0 else 174.0, "timber", "iron", "half_glass")
	# plaster above the rail, boards below, on every wall but the door's; the landing room the same
	for q: Array in [[f, deck - 0.4, 1.1, true], [deck, deck + 6.2, 1.25, false]]:
		var y0: float = q[0]
		for w: Array in [[Vector3(-9.98, 0, tz - 5.48), Vector3(9.98, 0, tz - 5.468)], [Vector3(-9.98, 0, tz - 5.48), Vector3(-9.968, 0, tz + 5.48)], [Vector3(-9.98, 0, tz + 5.468), Vector3(9.98, 0, tz + 5.48)],
				[Vector3(9.968, 0, tz - 5.48), Vector3(9.98, 0, tz - 1.75)], [Vector3(9.968, 0, tz + 1.75), Vector3(9.98, 0, tz + 5.48)]]:
			if not bool(q[3]) and (w[0] as Vector3).z > tz + 5.0:
				continue
			k.block((w[0] as Vector3) + Vector3(0, y0 + float(q[2]), 0), (w[1] as Vector3) + Vector3(0, q[1], 0), "skin_tower", false)
			k.block((w[0] as Vector3) + Vector3(0, y0, 0), (w[1] as Vector3) + Vector3(0, y0 + float(q[2]), 0), "skin_dado_b", false)
	# ticket counter with grille and a board of prices
	WornFurniture.counter(k, Transform3D(Basis(), Vector3(2.3, f, tz - 3.6)), 3.4, 1.08, 0.75, "wagon_wood", "timber", "timber", 0.9)
	for x: float in [0.7, 3.9]:
		WornTrim.bx(k, Transform3D(Basis(), Vector3(x, 1.7, tz - 3.6)), Vector3(0.10, 1.3, 0.10), "timber")
	WornTrim.bx(k, Transform3D(Basis(), Vector3(2.3, 2.38, tz - 3.6)), Vector3(3.5, 0.34, 0.12), "timber")
	for i in 15:
		Smooth.tube(k, Vector3(0.85 + i * 0.2, 1.12, tz - 3.6), Vector3(0.85 + i * 0.2, 2.2, tz - 3.6), 0.008, "bronze", 5)
	# relief map of the trail on the north wall, in a big frame: hills, the river, brass pins
	WornFurniture.frame(k, Transform3D(Basis(), Vector3(-2.0, 2.5, tz - 5.48)), 5.2, 2.4, "timber", "mural_map")
	for i in 16:
		var a := i / 15.0
		var p := Vector3(-4.4 + 4.8 * a, 2.35 + 0.35 * sin(a * 7.0), tz - 5.44)
		Fig.egg(k, Transform3D(Basis(), p), Vector3.ZERO, Vector3(0.03, 0.03, 0.02), "bronze")
		if i > 0:
			var b := (i - 1) / 15.0
			Smooth.tube(k, Vector3(-4.4 + 4.8 * b, 2.35 + 0.35 * sin(b * 7.0), tz - 5.45), p, 0.012, "felt_blue", 5)
	# benches, a brochure rack, the stanchions, a wheel on the wall
	for i in 2:
		var b := Transform3D(Basis(Vector3.UP, 0.05 - 0.4 * i), Vector3(1.4 + i * 3.4, f, tz + 4.4))
		for q in 4:
			WornTrim.bx(k, b * Transform3D(Basis(), Vector3(0, 0.44, -0.18 + q * 0.12)), Vector3(1.9, 0.045, 0.10), "wagon_wood")
		for s: float in [-0.75, 0.75]:
			WornTrim.bx(k, b * Transform3D(Basis(), Vector3(s, 0.21, 0)), Vector3(0.08, 0.42, 0.42), "iron")
		k.box_xf(b * Transform3D(Basis(), Vector3(0, 0.23, 0)), Vector3(1.9, 0.46, 0.5), "", true)
	WornTrim.ropes(k, PackedVector3Array([Vector3(4.6, f, tz - 1.9), Vector3(6.0, f, tz - 2.6), Vector3(7.4, f, tz - 2.6)]), "bronze", "rope")
	Fig.wheel(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(6.8, 3.4, tz + 5.40)), 0.95, "wagon_wood", "iron")
	WornFurniture.shelves(k, Transform3D(Basis(Vector3.UP, PI), Vector3(7.4, f, tz + 5.22)), Vector3(1.2, 1.7, 0.30), 5, "wagon_wood", "wood", {"books": ["paper", "mustard", "felt_blue"]}, 0.7, 77)
	WornFurniture.papers(k, Vector3(5, f, tz), 3.0, 26, "paper", 71)
	WornFurniture.rubble(k, Vector3(-8.9, f, tz - 5.0), 0.7, 18, 0.22, ["brick", "stone"], 72)
	WornFurniture.radiator(k, Transform3D(Basis(), Vector3(8.4, f, tz - 5.35)), 14, "iron")
	for q: Array in [[1.0, -1.4], [6.5, 2.0]]:
		_wheel_lamp(k, Vector3(q[0], deck - 0.74, tz + float(q[1])), 1.9)
	# the landing room: rafters, a window seat, coin telescope, cases of lost gloves
	WornTrim.beams(k, [-10.0, tz - 5.5, 10.0, tz + 5.5], deck + 6.2, 2.7, Vector2(0.24, 0.30), "timber")
	WornTrim.room_trim(k, [-10.0, tz - 5.5, 10.0, tz + 5.5], deck, deck + 6.2, {"skirt": "timber", "gaps": {"s": [[-6.1, 6.1]], "w": [], "n": []}})
	_wheel_lamp(k, Vector3(1.0, deck + 5.9, tz), 2.4)
	WornFurniture.sofa(k, Transform3D(Basis(), Vector3(0.0, deck, tz - 4.7)), 2.2, "canvas", "timber", 1.0)
	WornFurniture.crate(k, Transform3D(Basis(Vector3.UP, 0.2), Vector3(5.6, deck, tz - 4.6)), Vector3(1.0, 0.7, 0.8), "wagon_wood")
	for i in 3:
		WornFurniture.frame(k, Transform3D(Basis(), Vector3(-2.4 + i * 2.6, deck + 2.6, tz - 5.48)), 1.5, 1.1, "timber", "photo_%d" % (i % 2))


# A wagon wheel hung flat from three chains with lanterns on its rim.
static func _wheel_lamp(k: LandmarkKit, p: Vector3, drop: float) -> void:
	var c := p - Vector3(0, drop, 0)
	Fig.wheel(k, Transform3D(Basis(Vector3.BACK, PI * 0.5 + 0.04), c), 0.8, "wagon_wood", "iron")
	for i in 3:
		var a := TAU * i / 3.0
		Smooth.tube(k, p, c + Vector3(cos(a) * 0.76, 0, sin(a) * 0.76), 0.008, "iron", 4)
	for i in 6:
		var a := TAU * i / 6.0
		var q := Transform3D(Basis(), c + Vector3(cos(a) * 0.78, 0.04, sin(a) * 0.78))
		Smooth.lathe(k, q, [[0.05, 0.0], [0.055, 0.02], [0.02, 0.03]], "iron", 8)
		Smooth.lathe(k, q, [[0.03, 0.03], [0.045, 0.08], [0.03, 0.15], [0.0, 0.17]], "lamp_glow" if i != 2 else "glass_clear", 8)
