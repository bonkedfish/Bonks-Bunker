# LightCellsTest - D-221: WorldStreamer with stand-in bodies (no Main): a host holds only light cells under a far player; when the local player comes there
# they become full ones and back again without the loot boxes, their node paths or the ground under them changing; everything goes when nobody is near, also when
# a cell is wanted again while its old copy is still being freed; a fast rider gets cells ahead of him. Headless or on the PC (needs make_light_files).
# Log: tests/_look/light_cells_test.txt ("N failure(s)"). Depends on: WorldStreamer, LightFiles, the cells round (15, 9) and (15, 3).
extends Node3D

const HERE := Vector2i(15, 9)
const AWAY := Vector2i(15, 3)
var _log := PackedStringArray()
var _bad := 0
var _w: Node
var _me := Node3D.new()
var _friend := Node3D.new()
var _loaded := 0
var _unloaded: Array = []
var _worst := 0.0
var _last := 0


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)  # the cloud copy lacks pictures
	_me.add_to_group("players")
	_me.add_to_group("local_player")
	_friend.add_to_group("players")
	add_child(_me)
	add_child(_friend)
	_w = Node3D.new()
	_w.set_script(load("res://scripts/world/world_streamer.gd"))
	_w.name = "World"
	_w.background = true
	var idx: Dictionary = DataLoader.load_json("res://world/generated/cells/index.json")
	_me.global_position = _mid(idx, AWAY)
	_friend.global_position = _mid(idx, HERE)
	add_child(_w)
	_w.cell_loaded.connect(func(_c: Vector2i) -> void: _loaded += 1)
	_w.cell_unloaded.connect(func(c: Vector2i) -> void: _unloaded.append(c))
	_check(await _until(func() -> bool: return _w.is_loaded(HERE) and _w.is_full(AWAY) and _quiet(), 40.0), "both places are loaded")
	var light: Node3D = _w.near_loaded.get(HERE)
	_check(light != null and not _w.is_full(HERE), "the friend's cell is a light one")
	_check(_drawn(light) == 0, "nothing in it is drawn (%d)" % _drawn(light))
	_check(_w.spawn_points(HERE).size() > 0, "it has spawn markers")
	_check(_w.want_near.has(HERE) and _w.want_near.has(AWAY), "enemies may spawn round both")
	var loot := light.get_node("LootSpots")
	var path := str(loot.get_child(0).get_path())
	for c: Node in light.get_node("Terrain").get_children():
		if c is CollisionShape3D and c.shape is ConcavePolygonShape3D:
			_log.append("terrain collider: %d triangles" % (c.shape.get_faces().size() / 3))
	var height := await _ground()
	_check(height != INF, "there is ground under the friend")
	var nodes := light.find_children("*", "", true, false).size()
	_unloaded.clear()
	_loaded = 0
	_me.global_position = _friend.global_position + Vector3(3, 0, 0)
	_check(await _until(func() -> bool: return _w.is_full(HERE) and _quiet(), 40.0), "the local player gets the full cell")
	var full: Node3D = _w.near_loaded[HERE]
	_check(_drawn(full) > 20, "it is drawn (%d)" % _drawn(full))
	_check(full.get_node("LootSpots") == loot and str(loot.get_child(0).get_path()) == path, "the same loot boxes at the same path %s" % path)
	_check(full.has_node("Navigation"), "it has its walk map")
	_check(not _unloaded.has(HERE), "nobody was told the cell went away")
	_check(absf(await _ground() - height) < 0.02, "the ground is where it was")
	_log.append("nodes: light %d, full %d" % [nodes, full.find_children("*", "", true, false).size()])
	_me.global_position = _mid(idx, AWAY)
	_check(await _until(func() -> bool: return _w.is_loaded(HERE) and not _w.is_full(HERE) and _w.is_full(AWAY) and _quiet(), 40.0), "back to a light cell when he leaves")
	_check((_w.near_loaded[HERE] as Node).get_node("LootSpots") == loot and str(loot.get_child(0).get_path()) == path, "still the same loot boxes")
	_friend.global_position = _mid(idx, AWAY)  # gone, and back before the old copy is freed
	await _frames(20)
	_friend.global_position = _mid(idx, HERE)
	_check(await _until(func() -> bool: return _w.is_loaded(HERE) and _quiet(), 40.0), "loaded again")
	_check(str((_w.near_loaded[HERE] as Node).get_node("LootSpots").get_child(0).get_path()) == path, "the path is the same again")
	await _until(func() -> bool: return _w._trash.is_empty() and _quiet(), 20.0)
	await _frames(90)
	var before := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_log.append("before: %s" % [_state()])
	for i in 3:  # away and back: nothing is left behind
		_friend.global_position = _mid(idx, AWAY)
		await _until(func() -> bool: return not _w.is_loaded(HERE) and _w._trash.is_empty(), 20.0)
		_friend.global_position = _mid(idx, HERE)
		await _until(func() -> bool: return _w.is_loaded(HERE) and _quiet() and _w._trash.is_empty(), 40.0)
	var after := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_log.append("after: %s" % [_state()])
	_check(absi(after - before) < 5, "nodes after three rounds: %d, before %d" % [after, before])
	_friend.global_position = _mid(idx, AWAY)
	await _until(func() -> bool: return not _w.is_loaded(HERE) and _w._trash.is_empty(), 20.0)
	_worst = 0.0
	_me.global_position = _friend_spot(idx)  # D-227 set down on a cell nobody has: its ground at once, the pictures a moment later
	var ticks := 0
	while not _under_me() and ticks < 120:
		await get_tree().physics_frame
		ticks += 1
	_check(ticks <= 25, "set down somewhere new: ground under him after %d ticks (the streamer looks every 15)" % ticks)
	_check(not _w.is_full(HERE), "nobody waited for its pictures")
	_log.append("longest frame of it: %.0f ms" % _worst)
	_check(await _until(func() -> bool: return _w.is_full(HERE) and _quiet(), 40.0), "they come by themselves")
	_me.global_position = _mid(idx, AWAY)
	await _until(func() -> bool: return _w.is_full(AWAY) and _quiet() and _w._trash.is_empty(), 40.0)
	for t in 60:  # 50 m/s east
		await get_tree().physics_frame
		_me.global_position += Vector3(50.0 / Engine.physics_ticks_per_second, 0, 0)
	_check(_w._wants.full.has(_w.grid.cell_of(_me.global_position + Vector3(430, 0, 0))), "a rider's cell 430 m ahead is wanted")
	_check(_w._wants.far.has(_w.grid.cell_of(_me.global_position + Vector3(900, 0, 0))), "the far shell 900 m ahead is wanted")
	_check(not _w._wants.full.has(_w.grid.cell_of(_me.global_position + Vector3(-560, 0, 0))), "nothing is wanted far behind him")
	if Graphics.tier != "low":
		var seen := func() -> float:
			var most := 0.0
			for g: Node in _w.near_loaded[_w.grid.cell_of(_me.global_position)].find_children("*", "GeometryInstance3D", true, false):
				if g.has_meta("range_m"):
					most = maxf(most, (g as GeometryInstance3D).visibility_range_end / float(g.get_meta("range_m")))
			return most
		_me.global_position = _mid(idx, AWAY)
		await _until(func() -> bool: return _w.is_full(AWAY), 30.0)
		var ok := false
		for t in 400:  # to and fro, fast
			await get_tree().physics_frame
			_me.global_position.x += (40.0 if t % 200 < 100 else -40.0) / Engine.physics_ticks_per_second
			ok = ok or seen.call() > 1.3
		_check(ok, "roadside things are drawn from farther while riding")
		_check(await _until(func() -> bool: return seen.call() < 1.01, 20.0), "and as before on foot")
	_log.append("worst frame while cells came in: %.0f ms" % _worst)
	_log.append("%d failure(s)" % _bad)
	print("\n".join(_log))
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	var f := FileAccess.open("res://tests/_look/light_cells_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	if _loaded > 0:
		_worst = maxf(_worst, (now - _last) / 1000.0)
	_last = now


func _state() -> String:
	var out := PackedStringArray()
	for c: Vector2i in _w.near_loaded:
		out.append("%s%s %d" % [c, "" if _w.is_full(c) else "L", (_w.near_loaded[c] as Node).find_children("*", "", true, false).size()])
	return ", ".join(out)


func _mid(idx: Dictionary, c: Vector2i) -> Vector3:
	return Vector3(float(idx.origin[0]) + (c.x + 0.5) * 256.0, 2.0, float(idx.origin[1]) + (c.y + 0.5) * 256.0)


func _friend_spot(idx: Dictionary) -> Vector3:
	return _mid(idx, HERE) + Vector3(20, 0, 20)


func _under_me() -> bool:
	var at := _me.global_position
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 80, at + Vector3.DOWN * 80, 17)).is_empty()


func _quiet() -> bool:
	if not (_w._pending.is_empty() and _w._ready_queue.is_empty() and _w._build == null and _w._aside.is_empty() and _w._news.is_empty()):
		return false
	for c: Vector2i in _w._wants.full:  # (files are read four at a time: an empty queue alone doesn't mean everything is in)
		if not _w.is_full(c) and ResourceLoader.exists(_w._path(c, false)):
			return false
	for c: Vector2i in _w._wants.light:
		if not _w.is_loaded(c) and ResourceLoader.exists(_w._path(c, false)):
			return false
	return true


func _drawn(cell: Node) -> int:
	var n := 0
	for g: Node3D in cell.find_children("*", "VisualInstance3D", true, false):
		n += 1 if g.visible else 0
	return n


func _ground() -> float:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var at := _friend.global_position
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 80, at + Vector3.DOWN * 80, 17))
	return (hit.position as Vector3).y if not hit.is_empty() else INF


func _until(done: Callable, s: float) -> bool:
	var t := Time.get_ticks_msec()
	await _frames(20)
	while not done.call():
		if Time.get_ticks_msec() - t > s * 1000.0:
			return false
		await get_tree().process_frame
	return true


func _frames(n: int) -> void:
	var t := Time.get_ticks_msec()
	for i in n:
		await get_tree().process_frame
	while Time.get_ticks_msec() - t < 300:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	_bad += 0 if ok else 1
	_log.append(("ok   " if ok else "FAIL ") + what)
