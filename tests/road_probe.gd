# RoadProbe - D-221: how even are the roads? Loads every finished map cell's ground (Terrain, Paving, Buildings, landmark
# bodies), casts a ray every 0.3 m down the centre line and both lanes of every carriageway, and then RIDES them: the
# motorcycle's capsule at 40 m/s with the game's own movement code, without zombies, cars or props.
#   step    the ground jumps by more than 3 / 8 / 15 / 25 cm within 0.3 m against its own slope there
#   kink    the slope changes by more than 12 / 25 % between the 3 m before and the 3 m after a point
#   poke    a carriageway sample that rests on bare earth or on a landmark instead of the road
#   unlike  what is drawn and what is solid differ by more than 3 cm (checked every 3 m)
#   ride    crashes (what BikeRules calls "hit something" / "landed too hard") and seconds in the air per way kind
# Runs without arguments, quits by itself. Writes tests/_look/road_probe.txt (table, worst places) and road_probe.json
# (every place over 8 cm / every crash: x, z, way). Args: --cells=36_,16_16 (prefixes), --dir=res://... , --tag=after
# (or the words in tests/_look/road_probe_in.txt), --no-ride.
# Depends on: tools/map_import/{road_net,ground_tris,landmark_placer}.gd, BikeRules, scripts/vehicles/bike_ground.gd (when there).
extends Node3D

const RoadNet := preload("res://tools/map_import/road_net.gd")
const GroundTris := preload("res://tools/map_import/ground_tris.gd")
const Placer := preload("res://tools/map_import/landmark_placer.gd")
const STEP := 0.3
const LIMITS: Array[float] = [0.03, 0.08, 0.15, 0.25]
const RIDE_MPS := 40.0
const RIDE_KINDS := ["motorway", "trunk", "primary", "secondary", "tertiary", "residential", "unclassified"]

var _dir := "res://world/generated/cells"
var _only := PackedStringArray()
var _tag := ""
var _ride := true
var _grid: CellGrid
var _placer: Placer
var _ways: Array = []
var _by_cell := {}        # Vector2i -> [[way index, segment index, metres along at its start]]
var _cells := {}          # Vector2i -> {body, tris (drawn paving + ground), deck}
var _marks := {}          # landmark key -> its node (colliders only)
var _mark_cells := {}     # Vector2i -> [keys]
var _stat := {}           # kind -> {km, n, step: [4], kink: [2], poke, unlike, crash, hard, air, ride_s}
var _seen := {}
var _spots: Array = []    # [size, text, {json}]
var _rider: CharacterBody3D
var _ground: RefCounted   # BikeGround, null in versions before D-221


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var args := OS.get_cmdline_user_args()
	if FileAccess.file_exists("res://tests/_look/road_probe_in.txt"):
		args.append_array(FileAccess.get_file_as_string("res://tests/_look/road_probe_in.txt").strip_edges().split(" ", false))
	for a in args:
		if a.begins_with("--cells="):
			_only = a.trim_prefix("--cells=").split(",")
		elif a.begins_with("--dir="):
			_dir = a.trim_prefix("--dir=")
		elif a.begins_with("--tag="):
			_tag = "_" + a.trim_prefix("--tag=")
		elif a == "--no-ride":
			_ride = false
	var cfg: Dictionary = DataLoader.load_json("res://data/map/import_config.json")
	_grid = CellGrid.from_config(cfg)
	_ways = RoadNet.read(DataLoader.load_json(str(cfg.source_path)), MapProjection.new(float(cfg.center_lat), float(cfg.center_lon)))
	_index_ways()
	_placer = Placer.new(self)
	for key: String in _placer.keys():
		var at: Vector3 = _placer._proj.to_world(float(_placer.all[key].lat), float(_placer.all[key].lon))
		var c := _grid.cell_of(at)
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				_mark_cells.get_or_add(c + Vector2i(dx, dz), []).append(key)
	_make_rider()
	var todo: Array[Vector2i] = []
	for f in DirAccess.get_files_at(_dir):
		if f.begins_with("cell_") and f.ends_with(".scn") and not f.ends_with("_far.scn"):
			var p := f.trim_prefix("cell_").trim_suffix(".scn").split("_")
			var c := Vector2i(int(p[0]), int(p[1]))
			if _by_cell.has(c) and _wanted(_grid.key(c)):
				todo.append(c)
	todo.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var t0 := Time.get_ticks_msec()
	for i in todo.size():
		await _cell(todo[i])
		if i % 20 == 19:
			_report("working: %d of %d cells, %.0f s" % [i + 1, todo.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	_report("DONE %d cells in %.0f s" % [todo.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	get_tree().quit()


func _wanted(key: String) -> bool:
	return _only.is_empty() or Array(_only).any(func(p: String) -> bool: return key.begins_with(p))


func _index_ways() -> void:
	for w in _ways.size():
		var pts: PackedVector2Array = _ways[w].pts
		var along := 0.0
		for s in pts.size() - 1:
			var len := pts[s].distance_to(pts[s + 1])
			var seen := {}
			for k in ceili(len / 8.0) + 1:
				var p := pts[s].lerp(pts[s + 1], minf(k * 8.0 / len, 1.0))
				seen[_grid.cell_of(Vector3(p.x, 0, p.y))] = true
			for c: Vector2i in seen:
				_by_cell.get_or_add(c, []).append([w, s, along])
			along += len


# --- the ground ----------------------------------------------------------------------------------------------------

func _load(c: Vector2i) -> void:
	for key: String in _mark_cells.get(c, []):
		if not _marks.has(key):
			_marks[key] = _placer.place(key, true)
			_placer.add_floors(_marks[key], key)
			_strip(_marks[key])
	var path := "%s/cell_%d_%d.scn" % [_dir, c.x, c.y]
	if _cells.has(c) or not ResourceLoader.exists(path):
		return
	var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if ps == null:
		return
	var cell := ps.instantiate()
	var look := GroundTris.new()
	var pav := GroundTris.paving(cell)
	var over := GroundTris.new()  # bridge decks: only for the ways that are bridges
	var decks := cell.get_node_or_null("Bridges")
	if decks:
		for mi in decks.get_children():
			if mi is MeshInstance3D and str(mi.name) != "Bridge_sidewalk":
				var top := {}
				GroundTris._split(top, GroundTris._corners(mi.mesh), "deck")
				over.add(top.get("deck", PackedVector3Array()), "deck")
	pav["terrain"] = GroundTris.terrain(cell)
	for k: String in pav:
		look.add(pav[k], k)
	for n in cell.get_children():
		if not str(n.name) in ["Terrain", "Paving", "Buildings", "Bridges"]:
			n.free()
	_strip(cell)
	add_child(cell)
	_cells[c] = {"body": cell, "tris": look, "deck": over}


func _strip(root: Node) -> void:
	for n in root.find_children("*", "", true, false):
		if n is VisualInstance3D and is_instance_valid(n) and n.find_children("*", "CollisionObject3D", true, false).is_empty():
			n.free()


func _cell(c: Vector2i) -> void:
	for k: Vector2i in _cells.keys():
		if absi(k.y - c.y) > 1 or (_only.size() > 0 and absi(k.x - c.x) > 1):
			_cells[k].body.free()
			_cells.erase(k)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			_load(c + Vector2i(dx, dz))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var rect := _grid.rect_of(c)
	for e: Array in _by_cell[c]:
		_rays(_ways[e[0]], e[1], e[2], rect)
	if _ride:
		var done := {}
		for e: Array in _by_cell[c]:
			if not done.has(e[0]):
				done[e[0]] = true
				_ride_way(_ways[e[0]], rect)


func _stats(kind: String) -> Dictionary:
	if not _stat.has(kind):
		_stat[kind] = {"km": 0.0, "n": 0, "step": [0, 0, 0, 0], "kink": [0, 0], "poke": 0, "unlike": 0, "crash": 0, "hard": 0,
			"air": 0.0, "ride_s": 0.0}
	return _stat[kind]


# --- rays ----------------------------------------------------------------------------------------------------------

# One straight piece of a way (between two of its points), 3 m of the pieces before and after included by going on straight.
func _rays(way: Dictionary, s: int, _along: float, rect: Rect2) -> void:
	var a: Vector2 = way.pts[s]
	var b: Vector2 = way.pts[s + 1]
	var len := a.distance_to(b)
	var dir := (b - a) / len
	var side := dir.orthogonal()
	var st := _stats(way.kind)
	var half: float = way.half
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	var n := floori(len / STEP) + 1
	for off: float in ([0.0, half * 0.5, -half * 0.5] if half > 2.5 else [0.0]):
		var h := PackedFloat32Array()
		var at := PackedInt32Array()
		var from := NAN
		for i in n:
			var p := a + dir * (i * STEP) + side * off
			if not rect.has_point(p):
				if h.is_empty():
					continue
				if not rect.grow(3.0).has_point(p):
					break
			if is_nan(from):
				from = _drawn(p, INF, way.bridge)
				if from == -INF:
					from = NAN
					continue
			q.from = Vector3(p.x, from + 1.2, p.y)
			q.to = Vector3(p.x, from - 4.0, p.y)
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				from = NAN
				if h.size() > 0:
					break
				continue
			from = hit.position.y
			h.append(from)
			at.append(i)
			st.n += 1
			var body: Node = hit.collider
			var what := str(body.name)
			if not what in ["Paving", "Bridges"] and rect.has_point(p):
				st.poke += 1
				_spot(0.05, "poke", way, p, from, "rests on %s" % (what if what == "Terrain" else str(body.get_path()).trim_prefix(str(get_path())).left(60)))
			if i % 10 == 0:
				var d := _drawn(p, from + 0.6, way.bridge)
				if absf(d - from) > 0.03 and what != "Buildings":
					st.unlike += 1
					_spot(minf(absf(d - from), 1.0), "unlike", way, p, from, "drawn %.2f m, solid %.2f m (%s)" % [d, from, str(body.get_path()).trim_prefix(str(get_path())).left(60)])
		_judge(way, st, h, at, a + side * off, dir, rect)
		if off == 0.0:
			st.km += maxi(0, h.size() - 1) * STEP / 1000.0


func _judge(way: Dictionary, st: Dictionary, h: PackedFloat32Array, at: PackedInt32Array, a: Vector2, dir: Vector2, rect: Rect2) -> void:
	for i in range(0, h.size() - 1):
		var p := a + dir * (at[i] * STEP)
		if not rect.has_point(p):
			continue
		var near := PackedFloat32Array()  # the slope here = the middle one of the 9 differences round it
		for k in range(maxi(0, i - 4), mini(h.size() - 1, i + 5)):
			near.append(h[k + 1] - h[k])
		near.sort()
		var jump := absf(h[i + 1] - h[i] - near[near.size() / 2])
		for l in 4:
			if jump > LIMITS[l]:
				st.step[l] += 1
		if jump > LIMITS[0]:
			_spot(jump, "step", way, p, h[i], "%.0f cm within 0.3 m" % (jump * 100.0))
		if i >= 10 and i + 10 < h.size():
			var bend := absf((h[i + 10] - h[i]) - (h[i] - h[i - 10])) / 3.0
			if bend > 0.12:
				st.kink[0] += 1
			if bend > 0.25:
				st.kink[1] += 1
				_spot(bend * 0.4, "kink", way, p, h[i], "slope changes by %.0f %%" % (bend * 100.0))


func _drawn(p: Vector2, below: float, bridge := false) -> float:
	var best := -INF
	for k: Vector2i in _cells:
		if _grid.rect_of(k).grow(16.0).has_point(p):
			best = maxf(best, _cells[k].tris.top(p.x, p.y, below)[0])
			if bridge:
				best = maxf(best, _cells[k].deck.top(p.x, p.y, below)[0])
	return best


func _spot(size: float, what: String, way: Dictionary, p: Vector2, y: float, text: String) -> void:
	var at := [what, Vector2i(roundi(p.x / 2.0), roundi(p.y / 2.0))]  # the worst one per 2 m is enough
	if float(_seen.get(at, 0.0)) >= size:
		return
	_seen[at] = size
	_spots.append([size, "%s  %s %s (way %d) at x %.1f y %.1f z %.1f cell %s: %s" % [what, way.kind, way.name, way.id, p.x, y, p.y,
		_grid.key(_grid.cell_of(Vector3(p.x, 0, p.y))), text],
		{"what": what, "size": snappedf(size, 0.001), "x": snappedf(p.x, 0.1), "y": snappedf(y, 0.01), "z": snappedf(p.y, 0.1), "way": way.id, "kind": way.kind}])


# --- the ride ------------------------------------------------------------------------------------------------------

func _make_rider() -> void:
	_rider = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	_rider.add_child(cs)
	_rider.floor_snap_length = 0.35
	add_child(_rider)
	if ResourceLoader.exists("res://scripts/vehicles/bike_ground.gd"):
		_ground = (load("res://scripts/vehicles/bike_ground.gd") as GDScript).new()


# Rides the way's part inside the cell (and 15 m out of it) in the right-hand lane, both directions.
func _ride_way(way: Dictionary, rect: Rect2) -> void:
	if not way.kind in RIDE_KINDS:
		return
	for back: bool in [false, true]:
		var pts: PackedVector2Array = way.pts.duplicate()
		if back:
			pts.reverse()
		var run := PackedVector2Array()  # every 2 m of the lane
		for s in pts.size() - 1:
			var side := (pts[s + 1] - pts[s]).normalized().orthogonal() * -1.0
			var m := maxi(1, floori(pts[s].distance_to(pts[s + 1]) / 2.0))
			for k in m:
				var p := pts[s].lerp(pts[s + 1], float(k) / m) + side * float(way.half) * 0.5
				if rect.grow(15.0).has_point(p):
					run.append(p)
				elif run.size() > 8:
					_ride_run(way, run, rect)
					run = PackedVector2Array()
				else:
					run.clear()
		if run.size() > 8:
			_ride_run(way, run, rect)


func _ride_run(way: Dictionary, run: PackedVector2Array, rect: Rect2) -> void:
	var st := _stats(way.kind)
	var t := BikeRules.tuning()
	var dt := 1.0 / 60.0
	var i := 0
	var climb := 0.0
	var crashes := 0
	_put(run, 0, way.bridge)
	while i < run.size() - 2 and crashes < 6:
		var here := Vector2(_rider.position.x, _rider.position.z)
		while i < run.size() - 2 and here.distance_to(run[i]) < 4.0:
			i += 1
		var to := (run[i] - here).normalized()
		if here.distance_to(run[i]) > 25.0:
			break
		var fwd := Vector3(to.x, 0, to.y)
		_rider.rotation.y = atan2(-to.x, -to.y)
		var on_floor := _rider.is_on_floor()
		var vy := _rider.velocity.y
		var y0 := _rider.position.y
		var after := 0.0
		if _ground:
			after = _ground.move(_rider, fwd, RIDE_MPS, 9.8, dt)
		else:
			vy = BikeRules.ride_vy(vy, on_floor, climb, 9.8, dt)
			_rider.velocity = fwd * RIDE_MPS + Vector3.UP * vy
			_rider.move_and_slide()
			after = Vector3(_rider.velocity.x, 0, _rider.velocity.z).dot(fwd)
			climb = BikeRules.climb_after(climb, _rider.position.y - y0, _rider.is_on_floor())
		var inside := rect.has_point(Vector2(_rider.position.x, _rider.position.z))
		if inside:
			st.ride_s += dt
			if not _rider.is_on_floor():
				st.air += dt
		var hit := BikeRules.impact_crash(RIDE_MPS, after, t) != ""
		var hard := not on_floor and _rider.is_on_floor() and vy < -float(t.land_vy)
		if hit or hard or _rider.position.y < y0 - 3.0:
			if inside:
				st["crash" if hit else "hard"] += 1
				var what := ""
				if _rider.get_slide_collision_count() > 0:
					var k := _rider.get_slide_collision(_rider.get_slide_collision_count() - 1)
					what = "%s, normal.y %.2f, %.2f m over the wheels" % [(k.get_collider() as Node).name, k.get_normal().y, k.get_position().y - _rider.position.y]
				_spot(0.5, "crash", way, here, y0, ("hit something: " if hit else "landed at %.0f m/s: " % vy) + what)
			crashes += 1
			i = mini(i + 8, run.size() - 1)
			climb = 0.0
			_put(run, i, way.bridge)


func _put(run: PackedVector2Array, i: int, bridge: bool) -> void:
	var y := _drawn(run[i], INF, bridge)
	_rider.position = Vector3(run[i].x, (y if y > -INF else 0.0) + 0.05, run[i].y)
	_rider.velocity = Vector3.DOWN
	_rider.move_and_slide()
	if _ground:
		_ground.reset()


# --- report --------------------------------------------------------------------------------------------------------

func _report(last: String) -> void:
	var out := PackedStringArray(["steps against the road's own slope within 0.3 m, over 3 / 8 / 15 / 25 cm; kink = slope change over 12 / 25 %; per km in ()"])
	var sum := _stats("ALL")
	for k: String in ["km", "n", "poke", "unlike", "crash", "hard", "air", "ride_s"]:
		sum[k] = 0
	sum.step = [0, 0, 0, 0]
	sum.kink = [0, 0]
	for kind: String in _stat:
		if kind == "ALL":
			continue
		var s: Dictionary = _stat[kind]
		for k: String in ["km", "n", "poke", "unlike", "crash", "hard", "air", "ride_s"]:
			sum[k] += s[k]
		for l in 4:
			sum.step[l] += s.step[l]
		for l in 2:
			sum.kink[l] += s.kink[l]
	for kind: String in _stat:
		var s: Dictionary = _stat[kind]
		var km := maxf(s.km, 0.001)
		out.append("%-13s %6.1f km  step %d / %d / %d / %d (%.1f)  kink %d / %d  poke %d  unlike %d  ride %.0f s: %d crashes, %d hard landings, %.1f %% in the air" % [
			kind, s.km, s.step[0], s.step[1], s.step[2], s.step[3], s.step[1] / km, s.kink[0], s.kink[1], s.poke, s.unlike, s.ride_s, s.crash, s.hard,
			100.0 * s.air / maxf(s.ride_s, 0.01)])
	_spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for what: String in ["crash", "step", "kink", "poke", "unlike"]:
		var seen := {}
		out.append("--- worst (one per 20 m): " + what)
		for s: Array in _spots:
			var at := Vector2i(roundi(s[2].x / 20.0), roundi(s[2].z / 20.0))
			if s[2].what == what and seen.size() < 40 and not seen.has(at):
				seen[at] = true
				out.append(s[1])
	out.append(last)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/road_probe%s.txt" % _tag, FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	if last.begins_with("DONE"):
		print("\n".join(out))
		var j := FileAccess.open("res://tests/_look/road_probe%s.json" % _tag, FileAccess.WRITE)
		j.store_string(JSON.stringify(_spots.filter(func(s: Array) -> bool: return s[2].what != "step" or s[0] > 0.08).slice(0, 5000).map(func(s: Array) -> Dictionary: return s[2])))
