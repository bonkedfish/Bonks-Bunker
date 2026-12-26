# YanneyTest - D-219: walks a player-sized body (0.35 m, 1.8 m) through the built Yanney landmarks on their own ground (data/landmarks/yanney_ground.json): up the
# tower's stair to the deck and to RelaySpot, onto the amphitheater's stage, over the bridge, through the pavilion, onto the lodge's terrace and dock, over the
# splash pad and the pirate ship; checks the markers, that nothing of ours floats or sinks, mesh and triangle budgets, the park's data and, when the map cells
# are there, that their ground is the one the builder used. Headless or in the full game. Writes tests/_look/yanney_test.txt, last line "N failure(s)".
# Depends on: world/landmarks/yanney_*.scn, data/map/landmarks.json, tools/landmarks/yanney/park_ground.gd (tests may use tools).
extends Node3D

const KEYS := ["yanney_tower", "yanney_gardens", "yanney_amphitheater", "yanney_erc", "yanney_splashground", "yanney_park"]
const BUDGET := {"meshes": 260, "tris": 350000}

var _out := PackedStringArray()
var _fails := 0
var _lm := {}
var _body := CharacterBody3D.new()


func _ready() -> void:
	var d: Dictionary = DataLoader.load_json("res://data/landmarks/yanney_ground.json")
	var all: Dictionary = DataLoader.load_json("res://data/map/landmarks.json")
	var cfg: Dictionary = DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var meshes := 0
	var tris := 0
	for key: String in KEYS:
		_check("%s is on the map" % key, all.has(key) and ResourceLoader.exists(str(all.get(key, {}).get("scene", ""))))
		var n := (load(str(all[key].scene)) as PackedScene).instantiate() as Node3D
		n.name = key
		n.position = proj.to_world(float(all[key].lat), float(all[key].lon), float(d.zero[key]))
		add_child(n)
		_lm[key] = n
		for m: MeshInstance3D in n.find_children("Mesh_*", "MeshInstance3D", true, false):
			meshes += 1
			for s in m.mesh.get_surface_count():
				var a := m.mesh.surface_get_arrays(s)
				tris += ((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	_check("%d meshes, %d triangles in all six" % [meshes, tris], meshes <= int(BUDGET.meshes) and tris <= int(BUDGET.tris))
	_ground(d)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	_body.add_child(cs)
	_body.floor_max_angle = deg_to_rad(46.0)
	_body.floor_snap_length = 0.3
	add_child(_body)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var t: Node3D = _lm.yanney_tower
	var spot := t.get_node_or_null("RelaySpot") as Node3D
	_check("RelaySpot, DeckMiddle, TowerFoot exist", spot != null and t.has_node("DeckMiddle") and t.has_node("TowerFoot"))
	_check("RelaySpot is where PLAN.md says (%.2f %.2f %.2f)" % [spot.position.x, spot.position.y, spot.position.z], spot.position.distance_to(Vector3(4.93, 18.3, -3.74)) < 0.05)
	_check("RelaySpot has 1 m of room", _free(spot.global_position + Vector3.UP * 1.3, Vector3(1.4, 2.2, 1.4)))
	var td: Dictionary = DataLoader.load_json("res://data/landmarks/yanney_park.json").tower
	var f := Transform3D(Basis(Vector3.UP, deg_to_rad(float(td.yaw_deg))), t.position)
	var way := [f * Vector3(0.2, 0.1, -7.6), f * Vector3(1.0, 0.9, -3.9)]
	for i in 8:
		var y := 0.9 + 17.4 / 8.0 * i
		var x := 1.09 if i % 2 == 0 else -0.09
		var z := -2.6 if i % 2 == 0 else 2.6
		way.append(f * Vector3(x, y, z))
		way.append(f * Vector3(x, y + 17.4 / 8.0, -z if i < 7 else -2.6))
	way.append(f * Vector3(0.0, 18.3, -4.6))
	way.append(spot.global_position)
	await _walk("the tower's stair to RelaySpot", way)
	await _walk("round the deck and into the cabin", [f * Vector3(-3.9, 18.3, -4.0), f * Vector3(-4.2, 18.3, 1.5), f * Vector3(-3.9, 18.3, -4.0), f * Vector3(-1.4, 18.3, -2.8), f * Vector3(-1.4, 18.3, 1.0)])
	var am: Node3D = _lm.yanney_amphitheater
	var ad: Dictionary = DataLoader.load_json("res://data/landmarks/yanney_park.json").amphitheater
	var face := (Vector2(ad.faces_map_xz[0], ad.faces_map_xz[1]) - Vector2(ad.map_xz[0], ad.map_xz[1])).normalized()
	f = Transform3D(Basis(Vector3.UP, atan2(-face.x, -face.y)), am.position)
	await _walk("the lawn, the seat walls' gap and the stage", [f * Vector3(0, 0.15, -11.5), f * Vector3(5.2, 0.1, -9.4), f * Vector3(5.2, 0.9, -5.6), f * Vector3(0, 0.9, -2.2)])
	var g := _lm.yanney_gardens as Node3D
	var pd: Dictionary = DataLoader.load_json("res://data/landmarks/yanney_park.json").gardens.pavilion
	var lie := func(p: Vector2) -> Vector3: return Vector3(p.x, _y(p.x, p.y) + 0.12, p.y)
	var o := Vector2(g.position.x + float(pd.at[0]), g.position.z + float(pd.at[1]))
	var at := func(x: float, z: float) -> Vector2: return o + Vector2(x, z).rotated(-deg_to_rad(float(pd.yaw_deg)))
	await _walk("from the promenade into the pavilion", [lie.call(at.call(1.1, 19)), lie.call(at.call(1.1, 13)), lie.call(at.call(1.1, 7.0)), lie.call(at.call(0.4, 0.5))])
	var plan: Dictionary = DataLoader.load_json("res://data/landmarks/yanney_garden_plan.json")
	var rose := []
	for i: int in [0, 1, 2, 3, 4, 5]:
		var q: Array = plan.paths[1].pts[i]
		rose.append(lie.call(Vector2(g.position.x + float(q[0]), g.position.z + float(q[1]))))
	await _walk("the garden's round path", rose)
	var b: Dictionary = DataLoader.load_json("res://data/landmarks/yanney_park.json").park.bridge
	var ba := Vector2(b.from[0], b.from[1])
	var bb := Vector2(b.to[0], b.to[1])
	await _walk("over the bridge", [lie.call(ba - (bb - ba).normalized() * 2.0), lie.call(ba.lerp(bb, 0.02)), Vector3((ba.x + bb.x) * 0.5, 0.6, (ba.y + bb.y) * 0.5), lie.call(bb), lie.call(bb + (bb - ba).normalized() * 2.0)])
	var s := (_lm.yanney_splashground as Node3D).position
	await _walk("onto the splash pad", [s + Vector3(-14.5, 0.1, 3.0), s + Vector3(-3.0, 0.1, 3.0), s + Vector3(3.6, 0.1, -5.0)])
	var sd: Dictionary = DataLoader.load_json("res://data/landmarks/yanney_park.json").park.ship
	f = Transform3D(Basis(Vector3.UP, deg_to_rad(float(sd.yaw_deg))), Vector3(sd.at[0], _y(sd.at[0], sd.at[1]) + 0.06, sd.at[1]))
	await _walk("up the gangway onto the ship", [f * Vector3(-11.2, 0.1, 0), f * Vector3(-6.0, 1.55, 0.0), f * Vector3(-2.6, 1.55, 0.9), f * Vector3(0.0, 0.95, 0.9)])
	var ed: Dictionary = DataLoader.load_json("res://data/landmarks/yanney_park.json").erc
	var e0 := Vector2(ed.dock_from_map[0], ed.dock_from_map[1])
	var e1 := Vector2(ed.dock_to_map[0], ed.dock_to_map[1])
	await _walk("the marina's dock", [Vector3(e0.x, (_lm.yanney_erc as Node3D).position.y + 0.1, e0.y) - Vector3((e1 - e0).normalized().x, 0, (e1 - e0).normalized().y) * 0.5, Vector3(e0.x + (e1 - e0).normalized().x * 7.0, -1.8, e0.y + (e1 - e0).normalized().y * 7.0), Vector3(e1.x, -1.8, e1.y)])
	_cells(d)
	_say("%d failure(s)" % _fails)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var file := FileAccess.open("res://tests/_look/yanney_test.txt", FileAccess.WRITE)
	file.store_string("\n".join(_out))
	file.close()
	get_tree().quit()


var _d: Dictionary

func _ground(d: Dictionary) -> void:
	_d = d
	var faces := PackedVector3Array()
	var nx := int(d.nx)
	for j in int(d.nz) - 1:
		for i in nx - 1:
			for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				faces.append(Vector3(float(d.x0) + (i + int(q[0])) * 4.0, float(d.y[(j + int(q[1])) * nx + i + int(q[0])]), float(d.z0) + (j + int(q[1])) * 4.0))
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(faces)
	c.shape = s
	b.add_child(c)
	add_child(b)


func _y(x: float, z: float) -> float:
	var fx := (x - float(_d.x0)) / 4.0
	var fz := (z - float(_d.z0)) / 4.0
	var i := floori(fx)
	var j := floori(fz)
	var h := func(a: int, b: int) -> float: return float(_d.y[(j + b) * int(_d.nx) + i + a])
	var u := fx - i
	var v := fz - j
	return h.call(0, 0) + ((h.call(1, 0) - h.call(0, 0)) * u + (h.call(1, 1) - h.call(1, 0)) * v if u > v else (h.call(1, 1) - h.call(0, 1)) * u + (h.call(0, 1) - h.call(0, 0)) * v)


func _walk(what: String, way: Array) -> void:
	_body.global_position = (way[0] as Vector3) + Vector3.UP * 0.25
	_body.velocity = Vector3.ZERO
	for i in 20:
		_body.velocity.y -= 0.3
		_body.move_and_slide()
		await get_tree().physics_frame
	for i in range(1, way.size()):
		var to: Vector3 = way[i]
		var ok := false
		for step in 900:
			var d := Vector2(to.x - _body.global_position.x, to.z - _body.global_position.z)
			if d.length() < 0.25:
				ok = true
				break
			d = d.normalized() * 3.5
			_body.velocity = Vector3(d.x, _body.velocity.y - 0.35 if not _body.is_on_floor() else -0.5, d.y)
			_body.move_and_slide()
			if step % 4 == 3:
				await get_tree().physics_frame
		var p := _body.global_position
		if not ok or absf(p.y - to.y) > 0.6:
			_check("%s: point %d of %d, wanted %.1f %.1f %.1f, got to %.1f %.1f %.1f" % [what, i, way.size() - 1, to.x, to.y, to.z, p.x, p.y, p.z], false)
			return
	_check("walk: %s" % what, true)


func _free(c: Vector3, size: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var b := BoxShape3D.new()
	b.size = size
	q.shape = b
	q.transform = Transform3D(Basis(), c)
	q.exclude = [_body.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 4).is_empty()


# The cells' own ground against the one the builder used (only once the cells have been built again after a change of the pads).
func _cells(d: Dictionary) -> void:
	var idx: Dictionary = DataLoader.load_json("res://world/generated/cells/index.json")
	if not (idx.get("landmarks", {}) as Dictionary).has("yanney_park"):
		_say("note the map cells are older than this layout: rebuild_yanney has not run here")
		return
	var worst := 0.0
	for key: String in KEYS:
		worst = maxf(worst, absf(float(idx.landmarks[key]) - float(d.zero[key])))
	_check("landmark heights in the cell index match (worst %.3f m)" % worst, worst < 0.02)


func _check(what: String, ok: bool) -> void:
	_fails += int(not ok)
	_say(("ok   " if ok else "FAIL ") + what)


func _say(t: String) -> void:
	_out.append(t)
	print("YTEST: " + t)
