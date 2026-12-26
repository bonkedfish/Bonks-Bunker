# NightlifeLook - D-216 a walk through the casino and the club in the real game at 9 pm: pictures from eye height and what each view
# costs. Results: tests/_look/nightlife.txt, shots night_<name>.png. Options, a line each in tests/_look/nightlife_in.txt: casino, club.
# Depends on: tests/look_bench.gd, the casino and sweet_sensations landmarks.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const CASINO := Vector3(-214.7, 0.0, -1830.3)
const CLUB := Vector3(1874.0, 0.0, -1433.0)
# name, player stands, camera, looks at (the place's own coordinates; heights over its floor)
const IN_CASINO := [
	["c_front", Vector3(4, 0, -30), Vector3(6, 1.7, -36), Vector3(0, 3.5, -20)],
	["c_door", Vector3(0, 0, -18.5), Vector3(0, 1.7, -18.6), Vector3(0, 1.9, 0)],
	["c_slots", Vector3(-6.5, 0, -9), Vector3(-5.6, 1.7, -9.5), Vector3(-10.5, 1.2, -4.5)],
	["c_pit", Vector3(2.5, 0, 0.5), Vector3(2.6, 1.7, 0.2), Vector3(-1, 1.0, 9)],
	["c_blackjack", Vector3(-7, 0, 8), Vector3(-7.2, 1.7, 7.4), Vector3(-3.8, 1.0, 9.6)],
	["c_bar", Vector3(8, 0, -9), Vector3(7.6, 1.7, -10), Vector3(13, 1.2, 0)],
	["c_saltlick", Vector3(8.2, 0, 13.6), Vector3(8.0, 1.7, 12.6), Vector3(11.5, 0.9, 15)],
	["c_cage", Vector3(-6, 0, 12.6), Vector3(-5.4, 1.7, 12.2), Vector3(-9.5, 1.3, 16.5)],
	["c_stage", Vector3(-7, 0, 5), Vector3(-6.6, 1.7, 5), Vector3(-12.8, 1.1, 8.4)],
]
const IN_CLUB := [
	["l_front", Vector3(3, 0, -26), Vector3(5.5, 1.7, -25), Vector3(0, 3.6, -15)],
	["l_entry", Vector3(0.8, 0, -10.6), Vector3(0.8, 1.72, -10.0), Vector3(0, 1.9, 3)],
	["l_floor", Vector3(2.5, 0, -6), Vector3(2.6, 1.7, -6.2), Vector3(-1.5, 1.4, 0)],
	["l_stage", Vector3(-1.7, 0, -3), Vector3(-1.7, 1.7, -3.0), Vector3(0.6, 1.7, 5)],
	["l_bar", Vector3(-5, 0, -9.4), Vector3(-5.0, 1.7, -9.4), Vector3(-9, 1.2, -3)],
	["l_booths", Vector3(6.6, 0, -1), Vector3(6.6, 1.7, -1.0), Vector3(10, 0.9, -6.5)],
	["l_balcony", Vector3(-4.6, 4.3, -8.8), Vector3(-4.6, 6.0, -8.8), Vector3(1.0, 1.2, 2.5)],
]

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz nightlife", "night")
	b.hour(21.0)
	var want := FileAccess.get_file_as_string("res://tests/_look/nightlife_in.txt")
	if want.strip_edges() == "" or want.contains("casino"):
		await _tour("casino", CASINO, 0.12, IN_CASINO)
	if want.strip_edges() == "" or want.contains("club"):
		await _tour("club", CLUB, 0.12, IN_CLUB)
	b.finish("nightlife.txt")


func _tour(label: String, at: Vector3, floor_y: float, views: Array) -> void:
	await b.go(at + Vector3(0, 150, -30))
	var gy: float = b.ground_y(at + Vector3(0, 0, -30))
	await b.go(at + Vector3(0, gy + 1.0, -30))
	await get_tree().create_timer(6.0).timeout
	var place := Transform3D(Basis.IDENTITY, at + Vector3.UP * gy)
	if label == "club":
		var club := get_tree().get_first_node_in_group("club_floors") as Node3D
		b.check(club != null, "the club is in the world")
		if club:
			place = club.global_transform
			floor_y = 0.0
	for v: Array in views:
		await b.go(place * ((v[1] as Vector3) + Vector3.UP * (floor_y + 0.1)))
		await b.shot(v[0], place * ((v[2] as Vector3) + Vector3.UP * floor_y), place * ((v[3] as Vector3) + Vector3.UP * floor_y), 5.0 if v == views[1] else 2.5)
		await b.perf(v[0])
	var doing := {}
	var near := 0
	for p: Node in get_tree().root.find_children("*", "CrowdPerson", true, false):
		if p.global_position.distance_to(place.origin) < 45.0 and p.is_visible_in_tree():
			near += 1
			doing[p.activity] = int(doing.get(p.activity, 0)) + 1
	b.check(near >= 25, "%s: %d visible people: %s" % [label, near, doing])
