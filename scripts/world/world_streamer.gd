# WorldStreamer — "World" node in main.tscn (group "world_streamer") (D-039). Loads the generated map cells
# listed in world/generated/cells/index.json around the people that matter on this peer:
#   every peer: full cells around its own player (before there is one: the spawn hint, or what the menu's camera looks at)
#   host too:   LIGHT cells (LightFiles: ground, colliders, spawn markers; no pictures, D-221) around every other body in group "players",
#               because it checks and simulates things there. Without those files (tools/map_import/make_light_files) it falls back to full cells.
# A light cell under the local player is replaced by the full one and back; its loot boxes stay the same nodes.
# D-221 fast riders: cells, far shells and light cells are also loaded ahead along the way (CellWants, streaming.json ahead_s). Cells are read in the background, nearest
# first, at most in_flight at once, and added over several frames (CellBuild, add_ms). Only the ground under the LOCAL player is ever waited for.
# Cells beyond near_radius + unload_margin are hidden and freed a piece per frame (D-191). Low-detail shells cover every other cell out to the
# graphics tier's view distance around the local player (hidden where the full cell is loaded).
# Loot boxes in cells answer RPCs: a cell's node always has the file's name, on every peer; cells on their way out are renamed.
# Shared looks (D-115): the baked cells carry their own copies of the ground and street materials, so each near
# cell's Terrain/Mesh and Street_<surface> meshes are pointed at the shared materials in materials_dir as it is
# added - a change to data/art/streets.json (refresh_street_materials) then reaches every cell without a re-bake.
# D-143: the Water mesh is pointed at the shared water.tres the same way (data/map/water.json "shader").
# Perf: a piece of work slower than slow_ms is printed and kept in slow_events for tests.
# D-172: a near cell's geometry goes on render layer 11 (CELL_LAYER) so interior lamps and flashlights can leave the
# big merged cell meshes out of their shadow passes.
# Depends on: CellGrid, CellWants, CellBuild, LightFiles, RangeBoost, DataLoader, Graphics autoload, data/map/streaming.json, the cell index.
extends Node3D

const CELL_LAYER := 1024  # D-172 render layer 11: the streamed map cells (everything else stays on layer 1)

signal cell_loaded(cell: Vector2i)    # also when a light cell became a full one
signal cell_unloaded(cell: Vector2i)

const CONFIG_PATH := "res://data/map/streaming.json"
enum { FULL, LIGHT, FAR }

var grid: CellGrid
var near_loaded: Dictionary = {}  # Vector2i -> Node3D, full and light cells
var want_near: Dictionary = {}  # Vector2i -> true: cells within near_radius of someone (zombies spawn only here)
var spawn_hint := Vector3.ZERO
var background := false  # set before _ready: nothing is loaded in _ready itself (Main, D-221)

var _index: Dictionary = {}
var _cfg: Dictionary = {}
var _wants := CellWants.new()
var _light: Dictionary = {}  # Vector2i -> true: near_loaded holds the light version
var _far_loaded: Dictionary = {}  # Vector2i -> Node3D
var _pending: Dictionary = {}  # path -> [Vector2i, kind]
var _ready_queue: Array = []  # [Vector2i, kind, PackedScene]
var _failed: Dictionary = {}  # path -> msec when it may be tried again
var _build: CellBuild
var _aside: Array[CellBuild] = []  # D-227 half added cells that had to let the one under the player go first
var _news: Array = []  # D-227 [cell, Callable]: who has yet to hear of a new cell, one after the other within add_ms (all at once were up to 400 ms)
var _cells_root: Node3D
var _far_root: Node3D
var _timer := 0.0
var _local: Array = [Vector3.ZERO, Vector3.ZERO]  # [position, velocity]
var _others: Array = []  # the same for everybody else (host)
var _was: Dictionary = {}  # body -> position at the last update (its speed comes from there: true for riders and passengers too)
var _was_ms := 0
var slow_events := PackedStringArray()
var _ranges := RangeBoost.new()
var _shared_mats: Dictionary = {}  # mesh node name -> Material (D-115)
var _trash: Array[Node] = []  # D-191 unloaded near cells, hidden, being freed bit by bit
var _light_ok: Dictionary = {}  # Vector2i -> path of its light file, "" = none


func _ready() -> void:
	add_to_group("world_streamer")
	_cfg = DataLoader.load_json(CONFIG_PATH)
	_index = DataLoader.load_json(str(_cfg.get("index_path", "")))
	if _index.is_empty():
		push_error("WorldStreamer: no cell index - run the map pipeline (tools/map_import)")
		set_process(false)
		return
	_ranges.setup(_cfg)
	var org: Array = _index.get("origin", [])
	grid = CellGrid.new(float(_index.cell_size), int(_index.get("cells_x", _index.get("cells_per_side", 8))),
		int(_index.get("cells_z", _index.get("cells_per_side", 8))), Vector2(org[0], org[1]) if org.size() == 2 else Vector2.INF)
	var hint: Array = _index.get("spawn_hint", [0, 0, 0])
	spawn_hint = Vector3(hint[0], hint[1], hint[2])
	_cells_root = Node3D.new()
	_cells_root.name = "Cells"
	add_child(_cells_root)
	_far_root = Node3D.new()
	_far_root.name = "FarCells"
	add_child(_far_root)
	if background:
		_update()
		return
	# Tests and tools: the cells around the spawn load now, synchronously, so the first frame has ground.
	var boot := {}
	grid.add_square(boot, grid.cell_of(spawn_hint), int(_cfg.get("near_radius", 1.0)))
	for c: Vector2i in boot:
		var path := _path(c, false)
		if path != "":
			_finish_now(c, FULL, load(path) as PackedScene)
	_update()


func _exit_tree() -> void:
	for b: CellBuild in _aside + ([_build] if _build else []):
		b.cancel()


func has_index() -> bool:
	return not _index.is_empty()


# There is ground in this cell (full or light).
func is_loaded(c: Vector2i) -> bool:
	return near_loaded.has(c)


# D-221: is there ground under `pos` on this peer yet? Host code holds a remote body still until there is. Outside the map: true.
func has_ground(pos: Vector3) -> bool:
	if grid == null:
		return true
	var c := grid.cell_of(pos)
	return near_loaded.has(c) or not grid.in_bounds(c) or _path(c, false) == "" or _failed.has(_path(c, false)) or _failed.has(_light_path(c))


# The cell is here as a full one, not only its ground.
func is_full(c: Vector2i) -> bool:
	return near_loaded.has(c) and not _light.has(c)


# Zombie spawn markers in a loaded cell (empty if not loaded).
func spawn_points(c: Vector2i) -> Array[Node]:
	var cell: Node3D = near_loaded.get(c)
	if cell == null:
		return []
	var holder := cell.get_node_or_null("ZombieSpawns")
	if holder == null:
		return []
	return holder.get_children()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = float(_cfg.get("update_seconds", 0.25))
		_update()
	_poll_pending()
	_add_some(float(_cfg.get("add_ms_wait" if _waiting_screen() else "add_ms", 2.5)))
	_ranges.work()
	if not _trash.is_empty():
		_free_some(float(_cfg.get("free_budget_ms", 2.0)))


# Works on the cells that were read, for about ms milliseconds.
func _add_some(ms: float) -> void:
	var t0 := Time.get_ticks_usec()
	while true:
		if not _news.is_empty():
			_tell_next()
		elif _build == null:
			if not _aside.is_empty():
				_build = _aside.pop_back()
				continue
			if _ready_queue.is_empty():
				return
			var item: Array = _ready_queue.pop_front()
			var t := Time.get_ticks_usec()
			if item[1] == FAR:
				_add_far(item[0], item[2])
				_note_slow("add far", item[0], t)
			elif _needed(item[0], item[1]):
				_build = _start(item[0], item[1] == LIGHT, item[2])
				_note_slow("make", item[0], t)
		else:
			var t := Time.get_ticks_usec()
			var b := _build
			if not _needed(_build.cell, LIGHT if _build.light else FULL):
				_drop_build()
			elif _build.step(maxf(ms - (t - t0) / 1000.0, 0.2), _dress):
				_place(_build)
				_build = null
			_note_slow("add %s piece (%s %.0f ms)" % ["light" if b.light else "full", b.slowest, b.slowest_ms], b.cell, t)
		if Time.get_ticks_usec() - t0 > ms * 1000.0:
			return


# Is a cell of this kind still worth adding?
func _needed(c: Vector2i, kind: int) -> bool:
	if kind == LIGHT:
		return _wants.light.has(c) and (not near_loaded.has(c) or (not _light.has(c) and not _wants.keep_full.has(c)))
	return (_wants.full.has(c) or _wants.keep_full.has(c) or (_light_path(c) == "" and _wants.keep_any.has(c))) and (not near_loaded.has(c) or _light.has(c))


func _start(c: Vector2i, light: bool, scene: PackedScene) -> CellBuild:
	var b := CellBuild.new(c, light, scene, near_loaded.get(c))
	b.root.set_meta("file_name", str(b.root.name))
	b.root.name = str(b.root.name) + "_new"
	_cells_root.add_child(b.root)
	return b


func _drop_build() -> void:
	_build.cancel()
	_throw_away(_build.root)
	_build = null


# A finished cell takes its place; the version that was there (light or full) goes, but for its loot boxes and walk map.
func _place(b: CellBuild) -> void:
	var c := b.cell
	var old: Node3D = near_loaded.get(c)
	if old:
		old.name = str(old.name) + "_old"
		for n: String in b.taken_over:  # the same nodes go on: somebody may have a box open, and the host keeps in it what is left
			var was := old.get_node_or_null(n)
			if was:
				old.remove_child(was)
				b.root.add_child(was)
		_throw_away(old)
	b.root.name = str(b.root.get_meta("file_name"))
	near_loaded[c] = b.root
	if b.light:
		_light[c] = true
	else:
		_light.erase(c)
		_ranges.add_cell(b.root)
	if _far_loaded.has(c):
		_far_loaded[c].visible = b.light
	for s: Dictionary in cell_loaded.get_connections():
		_news.append([c, s.callable])


# cell_loaded for one listener: what each of them builds or looks up in a new cell is a piece of work of its own.
func _tell_next() -> void:
	var n: Array = _news.pop_front()
	var what: Callable = n[1]
	if not what.is_valid() or not near_loaded.has(n[0]):
		return
	var t := Time.get_ticks_usec()
	what.call(n[0])
	var who := what.get_object() as Node
	_note_slow("news for %s" % (who.name if who else what.get_method()), n[0], t)


func _finish_now(c: Vector2i, kind: int, scene: PackedScene) -> void:
	if scene == null:
		return
	var b := _start(c, kind == LIGHT, scene)
	b.step(1.0e9, _dress)
	_place(b)


# D-172 / D-115 for every piece of a full cell as it is added.
func _dress(piece: Node) -> void:
	if piece is GeometryInstance3D:
		(piece as GeometryInstance3D).layers = CELL_LAYER  # so interior lamps / flashlights can skip them as shadow casters
		_use_shared_material(piece)
	if piece.get_child_count() > 0:
		for g: Node in piece.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).layers = CELL_LAYER
		if piece.name == &"Terrain":
			var terrain := piece.get_node_or_null("Mesh") as MeshInstance3D
			if terrain:
				terrain.material_override = _shared("ground")


# D-191: unloaded near cells are freed in small pieces (a subtree of at most ~32 children at a time) within
# budget_ms per frame instead of a whole cell (thousands of nodes) in one frame.
func _free_some(budget_ms: float) -> void:
	var t0 := Time.get_ticks_usec()
	while not _trash.is_empty() and (Time.get_ticks_usec() - t0) < budget_ms * 1000.0:
		var cell: Node = _trash[0]
		if not is_instance_valid(cell):
			_trash.pop_front()
			continue
		if cell.get_child_count() == 0:
			_trash.pop_front()
			cell.free()
			continue
		var n: Node = cell
		while n.get_child(-1).get_child_count() > 32:
			n = n.get_child(-1)  # down to a child with few children of its own
		n.get_child(-1).free()


func _throw_away(cell: Node3D) -> void:
	if not str(cell.name).ends_with("_old"):
		cell.name = str(cell.name) + "_old"  # the name is free at once: the same cell may come back while this one is still being freed
	cell.visible = false  # D-191: freed a little each frame (_free_some), not all at once
	cell.process_mode = Node.PROCESS_MODE_DISABLED
	_trash.append(cell)


func _update() -> void:
	_gather_positions()
	_wants.update(grid, _local, _others, _cfg, Graphics.get_view_distance())
	want_near = _wants.near
	_ranges.update((_local[1] as Vector3).length(), near_loaded)
	var here := grid.cell_of(_local[0])
	if grid.in_bounds(here) and not near_loaded.has(here) and not (_build != null and _build.cell == here and _build.has_ground()) \
			and get_tree().get_first_node_in_group("local_player"):
		_load_now(here)  # the player of this PC stands here: no waiting
	for c: Vector2i in near_loaded.keys():
		if not _wants.keep_any.has(c):
			var gone: Node3D = near_loaded[c]
			near_loaded.erase(c)
			_light.erase(c)
			_news = _news.filter(func(n: Array) -> bool: return n[0] != c)
			_throw_away(gone)
			cell_unloaded.emit(c)
	for c: Vector2i in _far_loaded.keys():
		if not _wants.far.has(c):
			_far_loaded[c].queue_free()
			_far_loaded.erase(c)
		else:
			_far_loaded[c].visible = not is_full(c)
	_request_next()


# Asks for the most urgent missing files, up to in_flight at a time (they can't be called back once asked for).
func _request_next() -> void:
	var free := int(_cfg.get("in_flight", 4.0)) - _pending.size()
	if free <= 0:
		return
	var list: Array = []  # [metres, cell, kind]
	for c: Vector2i in _wants.full:
		if not is_full(c):
			list.append([float(_wants.full[c]), c, FULL])
	for c: Vector2i in _wants.light:
		if not near_loaded.has(c) or (not _light.has(c) and not _wants.keep_full.has(c) and _light_path(c) != ""):
			list.append([float(_wants.light[c]) + (0.0 if not near_loaded.has(c) else 2000.0), c, LIGHT])
	for c: Vector2i in _wants.far:
		if not _far_loaded.has(c):
			list.append([float(_wants.far[c]) + grid.cell_size * 1.5, c, FAR])  # a shell is small, but the ground under you comes first
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for item: Array in list:
		if free <= 0:
			return
		if _request(item[1], item[2]):
			free -= 1


# D-195: true once everything round `at` that this tier shows is in (menu cinematic and loading screen wait on this).
func settled_at(at: Vector3) -> bool:
	if grid == null:
		return true
	return progress_at(at) >= 1.0


# D-221: how much of the map round `at` is there, 0..1 (loading screen).
func progress_at(at: Vector3) -> float:
	var sq := {}
	grid.add_square(sq, grid.cell_of(at), int(_cfg.get("near_radius", 1.0)))
	var all := 0
	var got := 0
	for c: Vector2i in sq:
		if _path(c, false) != "" and not _failed.has(_path(c, false)):
			all += 3
			got += 3 if is_full(c) else 0
	for c: Vector2i in _wants.far:
		if _path(c, true) != "" and not _failed.has(_path(c, true)):
			all += 1
			got += 1 if _far_loaded.has(c) else 0
	return float(got) / maxi(all, 1) if all > 0 else 1.0


func _gather_positions() -> void:
	var now := Time.get_ticks_msec()
	var dt := maxf((now - _was_ms) / 1000.0, 0.05)
	_was_ms = now
	_others.clear()
	var seen := {}
	var me := get_tree().get_first_node_in_group("local_player") as Node3D
	_local = [spawn_hint, Vector3.ZERO] if me == null else _moving(me, dt, seen)
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		for p: Node3D in get_tree().get_nodes_in_group("players"):
			if p != me:
				_others.append(_moving(p, dt, seen))
	_was = seen


func _moving(who: Node3D, dt: float, seen: Dictionary) -> Array:
	var at := who.global_position
	seen[who] = at
	var v := (at - (_was[who] as Vector3)) / dt if _was.has(who) else Vector3.ZERO
	return [at, v if v.length() < 90.0 else Vector3.ZERO]  # faster than any bike = set down somewhere else


func _request(c: Vector2i, kind: int) -> bool:
	var path := _path(c, true) if kind == FAR else (_light_path(c) if kind == LIGHT else _path(c, false))
	if path == "" and kind == LIGHT:
		path = _path(c, false)  # no light file: the full cell, as before D-221
		kind = FULL
	if path == "" or _pending.has(path) or _queued(c, kind) or (_build != null and _build.cell == c and _build.light == (kind == LIGHT)) \
			or _aside.any(func(b: CellBuild) -> bool: return b.cell == c and b.light == (kind == LIGHT)):
		return false
	if _failed.has(path):
		if Time.get_ticks_msec() < int(_failed[path]):
			return false
		_failed.erase(path)
	if ResourceLoader.load_threaded_request(path, "PackedScene") != OK:
		_failed[path] = Time.get_ticks_msec() + int(float(_cfg.get("retry_s", 20.0)) * 1000.0)
		return false
	_pending[path] = [c, kind]
	return true


func _poll_pending() -> void:
	var before := _pending.size()
	for path: String in _pending.keys():
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var info: Array = _pending[path]
		_pending.erase(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_ready_queue.append([info[0], info[1], ResourceLoader.load_threaded_get(path)])
		else:
			push_warning("WorldStreamer: failed to load %s" % path)
			_failed[path] = Time.get_ticks_msec() + int(float(_cfg.get("retry_s", 20.0)) * 1000.0)
	if _pending.size() < before:
		_request_next()  # a place is free: don't wait for the next update


# The local player stands on a cell that is not here (set down somewhere else). D-227: only its ground is waited for, best from its light file (reading and
# adding the whole cell stopped the game for up to 230 ms); what is drawn follows within the next frames as for any other cell, and the far shell stays until then.
func _load_now(c: Vector2i) -> void:
	var t0 := Time.get_ticks_usec()
	var path := _path(c, false)
	if path == "":
		return
	if _build != null and _build.cell == c:
		_build.add_ground(_dress)
		return
	var scene: PackedScene = null
	for i in _ready_queue.size():
		if _ready_queue[i][0] == c and _ready_queue[i][1] == FULL:
			scene = _ready_queue[i][2]
			_ready_queue.remove_at(i)
			break
	if scene == null and _light_path(c) != "":
		var light := _read_now(_light_path(c))
		if light:
			_finish_now(c, LIGHT, light)
			_note_slow("waiting for the ground of", c, t0)
			return
	if scene == null:
		scene = _read_now(path)
	if scene == null:
		return
	if _build != null:
		_aside.append(_build)
	_build = _start(c, false, scene)
	_build.add_ground(_dress)
	_note_slow("waiting for", c, t0)


# Blocks until the file is read.
func _read_now(path: String) -> PackedScene:
	if _pending.has(path):
		_pending.erase(path)
		return ResourceLoader.load_threaded_get(path)
	return load(path) as PackedScene


func _add_far(c: Vector2i, scene: PackedScene) -> void:
	if scene == null or _far_loaded.has(c) or not _wants.far.has(c):
		return
	var node := scene.instantiate() as Node3D
	node.visible = not is_full(c)
	_far_root.add_child(node)
	_far_loaded[c] = node


func _use_shared_material(m: Node) -> void:
	var g := m as GeometryInstance3D
	if m.name == &"Water":  # D-143: the water look too
		var wm := _shared("water")
		if wm:
			g.material_override = wm
	elif str(m.name).begins_with("Street_"):
		var sm := _shared(str(m.name).trim_prefix("Street_").to_lower().insert(0, "street_"))
		if sm:
			g.material_override = sm


func _shared(mat_name: String) -> Material:
	var dir := str(_cfg.get("materials_dir", ""))
	if dir == "":
		return null
	if not _shared_mats.has(mat_name):
		var path := "%s/%s.tres" % [dir, mat_name]
		_shared_mats[mat_name] = load(path) if ResourceLoader.exists(path) else null
	return _shared_mats[mat_name]


func _waiting_screen() -> bool:
	return get_tree().get_first_node_in_group("loading_screen") != null


func _note_slow(what: String, c: Vector2i, t0: int) -> void:
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	if ms < float(_cfg.get("slow_ms", 12.0)):
		return
	var line := "%.1f s: %s cell %s took %.1f ms" % [Time.get_ticks_msec() / 1000.0, what, c, ms]
	print("WorldStreamer: " + line)
	if slow_events.size() < 100:
		slow_events.append(line)


func _queued(c: Vector2i, kind: int) -> bool:
	for item in _ready_queue:
		if item[0] == c and item[1] == kind:
			return true
	return false


func _path(c: Vector2i, far: bool) -> String:
	var entry: Dictionary = _index.cells.get(grid.key(c), {})
	return str(entry.get("far" if far else "near", ""))


# The cell's light file, or "" if there is none.
func _light_path(c: Vector2i) -> String:
	if not _light_ok.has(c):
		_light_ok[c] = LightFiles.path_for(_path(c, false), LightFiles.CELLS)
	return _light_ok[c]
