# KhsSchoolTest - D-218: Kearney High as built, without the rest of the game: bakes a navmesh with the map's own numbers (build_cells.gd) and walks it from the main
# doors to every room, spawn marker, NPC and quest place on both floors; checks that ids are all there, that a body fits through every doorway, that nobody
# spawns inside something, the triangle budget. Run headless: res://tests/khs_school_test.tscn -> tests/_look/khs_school.txt, last line "N failure(s)".
# Depends on: world/landmarks/kearney_high.scn, data/landmarks/kearney_high*.json, data/quests/quests.json.
extends Node3D

const PLAN := preload("res://tools/landmarks/khs/khs_plan.gd")
const IDS := ["lobby_trophy_case", "lobby_desk", "office_safe", "office_files", "locker_a1", "locker_a2", "locker_a3", "teacher_desk_n3", "teacher_desk_s2", "library_desk",
	"science_kit", "science_drawers", "cafe_fridge", "cafe_pantry", "cafe_vending", "nurse_cabinet", "locker_room_1", "storage_c5", "aud_props", "weights_lockers", "gym_footlocker", "gym_evidence"]

var _log := PackedStringArray()
var _bad := 0


func _ready() -> void:
	var s := (load("res://world/landmarks/kearney_high.scn") as PackedScene).instantiate() as Node3D
	var plan := PLAN.new(DataLoader.load_json("res://data/landmarks/kearney_high_plan.json"))
	var wanted := {}  # name -> place
	for m: Node in s.find_children("*", "Marker3D", true, false):
		if m.is_in_group("lair_spawns"):
			wanted["spawn " + str(m.name)] = (m as Node3D).position
	for id: String in IDS:
		check(s.has_node("Loot_" + id), "loot container " + id)
	for n: String in ["Wren", "HunterNpc"]:
		check(s.has_node(n), "NPC " + n)
		if s.has_node(n):
			wanted["npc " + n] = (s.get_node(n) as Node3D).position
	var tris := 0
	for m: Node in s.find_children("*", "MeshInstance3D", true, false):
		var mesh := (m as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(i)
			tris += ((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	check(tris < 800000, "triangles %d" % tris)
	add_child(s)
	for n in s.get_children():
		if n.name in ["Wren", "HunterNpc"] or str(n.name).begins_with("Loot_"):
			n.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().physics_frame
	await get_tree().physics_frame
	for q: Dictionary in DataLoader.load_json("res://data/quests/quests.json").quests.values():
		for o: Dictionary in q.objectives:
			if o.has("at") and str(o["at"].get("landmark", "")) == "kearney_high":
				wanted["quest %s" % str(o.text).left(30)] = Vector3(o["at"].offset[0], 0.15, o["at"].offset[2])
	# the same numbers as tools/map_import/build_cells.gd _bake_navigation
	var nm := NavigationMesh.new()
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.agent_height = 1.75
	nm.agent_radius = 0.5
	nm.agent_max_climb = 0.25
	nm.edge_max_error = 1.0
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nm.geometry_collision_mask = 1
	var src := NavigationMeshSourceGeometryData3D.new()
	var ground := StaticBody3D.new()  # the terrain pad
	var gs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(300, 1, 340)
	gs.shape = gb
	gs.position = Vector3(0, -0.52, 20)
	ground.add_child(gs)
	s.add_child(ground)
	s.position.y = 2.14  # as in the map: the voxel grid cuts the floors at its own heights
	NavigationServer3D.parse_source_geometry_data(nm, src, self)
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	var map := NavigationServer3D.map_create()
	NavigationServer3D.map_set_use_async_iterations(map, false)
	NavigationServer3D.map_set_active(map, true)
	NavigationServer3D.map_set_cell_size(map, 0.25)
	NavigationServer3D.map_set_cell_height(map, 0.25)
	var region := NavigationServer3D.region_create()
	NavigationServer3D.region_set_use_async_iterations(region, false)
	NavigationServer3D.region_set_transform(region, Transform3D.IDENTITY)
	NavigationServer3D.region_set_map(region, map)
	NavigationServer3D.region_set_navigation_mesh(region, nm)
	NavigationServer3D.map_force_update(map)
	for i in 3:
		await get_tree().physics_frame
	say("navmesh: %d polygons" % nm.get_polygon_count())
	var up := Vector3(0, 2.14, 0)
	var start := NavigationServer3D.map_get_closest_point(map, Vector3(8, 0, -25) + up)
	for id: String in plan.order:
		var r: Dictionary = plan.rooms[id]
		for lv: String in ["G", "U"]:
			if not plan.has(id, lv) or (r.level == "GU" and lv == "U"):
				continue
			var q: Array = r.rect
			var y := 0.12 if lv == "G" else 4.32
			var best := INF
			for f: Vector2 in [Vector2(0.5, 0.5), Vector2(0.3, 0.3), Vector2(0.7, 0.3), Vector2(0.3, 0.7), Vector2(0.7, 0.7), Vector2(0.5, 0.2), Vector2(0.5, 0.8), Vector2(0.2, 0.5), Vector2(0.85, 0.5)]:
				best = minf(best, off(map, start, Vector3(lerpf(q[0], q[2], f.x), y, lerpf(q[1], q[3], f.y)) + up))
			check(best < 1.3, "walk to %s %s (%.1f m short)" % [lv, id, best])
	check(off(map, start, Vector3(60, 4.32, -87) + up) < 1.0, "walk to the library's mezzanine")
	check(off(map, start, Vector3(-90, 1.12, 18) + up) < 1.6, "walk onto the stage")
	for k: String in wanted:
		var d := off(map, start, (wanted[k] as Vector3) + up)
		check(d < 1.2, "walk to %s (%.1f m short)" % [k, d])
	var space := get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.35
	body.height = 1.8
	for k: String in wanted:
		if not k.begins_with("quest"):
			check(clear(space, body, (wanted[k] as Vector3) + up + Vector3.UP * 0.98), "room to stand: " + k)
	for o: Array in plan.openings:
		if str(o[6]) in ["counter", "rail", "booth_window"]:
			continue
		var y := (0.12 if o[5] == "G" else 4.32) + 0.98
		for t: float in [-0.9, -0.45, 0.0, 0.45, 0.9]:
			var p := Vector3(o[2], y, o[1] + t) if o[0] == "x" else Vector3(o[1] + t, y, o[2])
			if not clear(space, body, p + up):
				check(false, "doorway %s blocked at %s" % [str(o), p])
				break
	say("%d failure(s)" % _bad)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/khs_school.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


# How far from `to` a walker coming from `from` ends up.
func off(map: RID, from: Vector3, to: Vector3) -> float:
	var p := NavigationServer3D.map_get_path(map, from, to, true)
	return 999.0 if p.is_empty() else p[p.size() - 1].distance_to(to)


func clear(space: PhysicsDirectSpaceState3D, shape: Shape3D, at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis(), at)
	q.collision_mask = 1
	return space.intersect_shape(q, 1).is_empty()


func check(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
		say("FAIL " + what)


func say(s: String) -> void:
	_log.append(s)
	print(s)
