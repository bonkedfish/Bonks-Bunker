# ClubWays - D-227: do zombies and members find their way over the Kearney Country Club? Loads the walk maps of the built map cells (14_1, 14_2; --dir=<folder>, default the
# real ones) and asks for a path from the street south of the bridge to the gate, the car park, the courts, the front door, the terrace, the pool, the kitchen door, the sheds and to
# every place where somebody stands in the clubhouse. "N failure(s)", tests/_look/club_ways.txt. Depends on: map cells, data/landmarks/places/club.json.
extends Node3D

const AT := Vector3(-153, 28.6, -2394)
const SPOTS := {"gate": [2.3, -7.0, 97], "car park": [-20, -3.4, 54], "courts": [70, -7.5, 56], "turning circle": [-15, 0, 31], "front door": [-15, 0.1, 5.2], "terrace": [4, 0.1, 4], "pool": [40, 0.1, -8.5],
	"snack bar": [23.4, 0.1, -33.4], "kitchen yard": [5.8, 0.1, -26.5], "first tee": [46, -2.5, 17], "cart barn": [28.5, -3.2, 29.5], "greenkeeper": [-44.5, -7.2, 96]}


func _ready() -> void:
	var dir := "res://world/generated/cells"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			dir = a.trim_prefix("--dir=")
	ResourceLoader.set_abort_on_missing_resources(false)
	var map := get_world_3d().navigation_map
	var n := 0
	for c in ["14_1", "14_2"]:
		var cell: Node = (load("%s/cell_%s.scn" % [dir, c]) as PackedScene).instantiate()
		for r in cell.find_children("*", "NavigationRegion3D", true, false):
			r.owner = null
			r.reparent(self, false) if r.get_parent() == null else r.get_parent().remove_child(r)
			if r.get_parent() == null:
				add_child(r)
			n += 1
		cell.free()
	NavigationServer3D.map_set_use_async_iterations(map, false)
	for i in 90:
		await get_tree().physics_frame
	var from := NavigationServer3D.map_get_closest_point(map, AT + Vector3(4, -8.4, 112))
	var lines := PackedStringArray(["%d walk map(s), from %s" % [n, from - AT]])
	var fails := 0
	var ask := {}
	for k: String in SPOTS:
		ask[k] = [Vector3(SPOTS[k][0], SPOTS[k][1], SPOTS[k][2]), 2.5]
	var plan: Dictionary = DataLoader.load_json("res://data/landmarks/places/club.json").places.kcc_clubhouse
	for s: Array in plan.spawns:
		var y := 3.65 if int(s[5]) == 1 else 0.15
		if s.size() > 6:
			y = float(s[6].y)
		ask["spawn " + str(s[0])] = [Vector3(s[2], y, s[3]), 1.6]
	for k: String in ask:
		var to: Vector3 = AT + ask[k][0]
		var path := NavigationServer3D.map_get_path(map, from, to, true)
		var gap := path[-1].distance_to(to) if not path.is_empty() else 999.0
		if gap > float(ask[k][1]):
			fails += 1
			lines.append("FAIL no way to %s: ends %.1f m off at %s" % [k, gap, (path[-1] - AT).snapped(Vector3.ONE * 0.1) if not path.is_empty() else "nowhere"])
	lines.append("%d places asked for" % ask.size())
	lines.append("%d failure(s)" % fails)
	print("\n".join(lines))
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	FileAccess.open("res://tests/_look/club_ways.txt", FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	get_tree().quit(1 if fails else 0)
