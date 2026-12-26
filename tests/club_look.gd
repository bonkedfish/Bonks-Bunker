# ClubLook - D-201 / D-216 Sweet Sensations in the real game: front, room, stage, bar, booths, balcony; that every part of the house has
# people seconds after you come in; GPU, CPU and draw calls. Positions are the club's own space (it is turned on the map).
# Results: tests/_look/club_look_result.txt, shots club_look_<name>.png. Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const ORIGIN := Vector3(1874.0, 0.0, -1433.0)

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz club look", "club_look")
	b.hour(21.0)
	await b.go(ORIGIN + Vector3(-25, 150, 0))
	var gy: float = b.ground_y(ORIGIN + Vector3(-25, 0, 0))
	await b.go(ORIGIN + Vector3(-25, gy + 1.0, 0))
	var club := get_tree().get_first_node_in_group("club_floors") as Node3D
	b.check(club != null, "the club's ClubFloor is in the world")
	if club == null:
		b.finish("club_look_result.txt")
		return
	var L := func(x: float, y: float, z: float) -> Vector3: return club.to_global(Vector3(x, y, z))
	await b.go(L.call(1.0, 0.6, -24.0))
	await get_tree().create_timer(4.0).timeout
	await b.shot("front", L.call(5.0, 1.8, -25.0), L.call(0.0, 3.6, -15.0), 3.0)
	await b.go(L.call(0.8, 0.6, -9.9))
	await get_tree().create_timer(5.0).timeout
	var parts: Dictionary = club.crowd.by_part()
	b.lines.append("people 5 s after the door: %s" % str(parts))
	b.check(club.crowd.built() >= 28, "%d guests and staff are there" % club.crowd.built())
	for part: String in ["dance", "bar", "stage", "booths"]:
		b.check(int(parts[part]) >= 6, "%s: %d people" % [part, int(parts[part])])
	b.check(club.dance_count() == 4, "4 dancers")
	await b.shot("room", L.call(0.8, 1.72, -10.4), L.call(0.0, 1.7, 3.0), 1.0)
	await b.perf("club, from the entrance")
	await b.shot("stage", L.call(-1.7, 1.7, -3.0), L.call(0.6, 1.7, 5.0), 1.0)
	await b.shot("bar", L.call(-4.6, 1.7, -9.4), L.call(-9.0, 1.2, -2.0), 1.0)
	await b.shot("booths", L.call(6.4, 1.7, -0.6), L.call(10.0, 0.9, -6.5), 1.0)
	await b.go(L.call(6.4, 4.6, -7.6))
	await get_tree().create_timer(3.0).timeout
	await b.shot("upstairs", L.call(-2.6, 6.0, -8.7), L.call(1.0, 1.2, 2.5), 1.0)
	await b.perf("club, from the balcony")
	b.finish("club_look_result.txt")
