# GroundGapTest - D-214: "what you see is what you stand on". For every map cell it takes points on everything drawn as
# walkable ground (roads, sidewalks, curbs, paint, curb ramps, doorsteps, open ground), and compares the highest visible
# surface with what a physics ray (what feet, wheels and dropped things rest on) hits there. gap > 0 = feet sink into
# the picture, gap < 0 = feet hang over it. Prints and writes tests/_look/ground_gap.txt: per kind the median, 99 % and
# worst gap, the worst spots (map x, z: go look), and "N failure(s)" (kinds whose 99 % gap is over the limits below).
# Optional tests/_look/ground_gap_in.txt: a prefix of the cells to do ("cell_16_"), or "every 10" (each 10th cell).
# Works without the game running: only the cells' meshes and colliders are used. Depends on: tools/map_import/ground_tris.gd.
extends Node3D

const GroundTris := preload("res://tools/map_import/ground_tris.gd")
const PorchSteps := preload("res://tools/map_import/porch_steps.gd")
const PER_KIND := 220        # points per kind and cell
const SINK_LIMIT := 0.02     # m, 99 % of the points of a kind must sink less than this
const FLOAT_LIMIT := 0.05    # m, ... and hang less than this (curbs and ground right beside paving: ramps, see EDGE_LIMIT)
const EDGE_LIMIT := 0.17
const STEP_LIMIT := 0.18     # m, a ramp lies over the back of each front step

var _dir := "res://world/generated/cells"  # --dir=res://... for a try on copies

var _stat := {}    # kind -> PackedFloat32Array of gaps
var _worst: Array = []  # [abs gap, text]
var _grid: CellGrid
var _cells := {}   # Vector2i -> {"tris": GroundTris, "body": Node3D, "pav": Dictionary} of the 3 x 3 around the current one


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var arg := FileAccess.get_file_as_string("res://tests/_look/ground_gap_in.txt").strip_edges() \
		if FileAccess.file_exists("res://tests/_look/ground_gap_in.txt") else ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cells="):
			arg = a.trim_prefix("--cells=")
		if a.begins_with("--dir="):
			_dir = a.trim_prefix("--dir=")
	var every := maxi(1, arg.trim_prefix("every ").to_int()) if arg.begins_with("every ") else 1
	_grid = CellGrid.from_config(DataLoader.load_json("res://data/map/import_config.json"))
	var t0 := Time.get_ticks_msec()
	var n := 0
	var done := 0
	for f in DirAccess.get_files_at(_dir):
		if not f.ends_with(".scn") or f.ends_with("_far.scn") or not f.begins_with("cell_"):
			continue
		if every == 1 and arg != "" and not f.begins_with(arg):
			continue
		n += 1
		if (n - 1) % every != 0:
			continue
		var p := f.trim_prefix("cell_").trim_suffix(".scn").split("_")
		await _check(Vector2i(int(p[0]), int(p[1])))
		done += 1
		if done % 20 == 0:
			_report("working: %d cells, %.0f s" % [done, (Time.get_ticks_msec() - t0) / 1000.0], false)
	_report("%d cells in %.0f s" % [done, (Time.get_ticks_msec() - t0) / 1000.0], true)
	get_tree().quit()


func _load_cell(c: Vector2i) -> void:
	var path := "%s/cell_%d_%d.scn" % [_dir, c.x, c.y]
	if _cells.has(c) or not ResourceLoader.exists(path):
		return
	var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if ps == null:
		return
	var cell := ps.instantiate()
	var look := GroundTris.new()
	var pav := GroundTris.paving(cell)
	pav["terrain"] = GroundTris.terrain(cell)
	var steps := PorchSteps.boxes(cell)  # only what you can stand on: no window units, mats, sills or fallen roofs
	pav["doorstep"] = PackedVector3Array()
	for s: Dictionary in steps.step + steps.deck:
		pav.doorstep.append_array(s.tris)
	for k: String in pav:
		look.add(pav[k], k)
	var holder := Node3D.new()
	add_child(holder)
	for b in ["Terrain", "Paving", "Buildings", "WaterBed"]:
		var body := cell.get_node_or_null(b)
		if body:
			for m in body.get_children():
				if not m is CollisionShape3D:
					m.free()
			cell.remove_child(body)
			body.owner = null
			holder.add_child(body)
	cell.free()
	_cells[c] = {"tris": look, "body": holder, "pav": pav}


func _check(c: Vector2i) -> void:
	for k: Vector2i in _cells.keys():
		if maxi(absi(k.x - c.x), absi(k.y - c.y)) > 1:
			_cells[k].body.free()
			_cells.erase(k)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			_load_cell(c + Vector2i(dx, dz))
	if not _cells.has(c):
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = 17
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c)
	var pav: Dictionary = _cells[c].pav
	for kind: String in pav:
		var v: PackedVector3Array = pav[kind]
		var n := v.size() / 3
		if n == 0:
			continue
		for i in PER_KIND:
			var t := rng.randi_range(0, n - 1) * 3
			var r1 := sqrt(rng.randf())
			var r2 := rng.randf()
			var p := v[t] * (1.0 - r1) + v[t + 1] * r1 * (1.0 - r2) + v[t + 2] * r1 * r2
			if not _cells.has(_grid.cell_of(p)):
				continue  # hangs over a cell that isn't here
			var best := [-INF, -1]
			var what := kind
			var ground := -INF
			for k: Vector2i in _cells:
				var g: GroundTris = _cells[k].tris
				var h := g.top(p.x, p.z, p.y + 0.6)
				if h[0] > best[0]:
					best = h
					what = g.kinds[h[1]]
				ground = maxf(ground, g.top(p.x, p.z, p.y + 0.02)[0] if kind != "doorstep" else _ground_under(g, p))
			if what == "doorstep" and p.y < ground:
				continue  # the ground covers the step
			q.from = Vector3(p.x, best[0] + 0.45, p.z)
			q.to = Vector3(p.x, best[0] - 1.5, p.z)
			var hit := space.intersect_ray(q)
			if hit.is_empty() and kind == "terrain":
				continue  # cut out on purpose (landmark holes) is checked with the landmarks
			if not hit.is_empty() and (hit.collider as Node).name == "Buildings" and what != "doorstep":
				continue  # inside or under a building
			var gap: float = best[0] - hit.position.y if not hit.is_empty() else 9.0
			if what == "terrain" and _near_paving(p):
				what = "ground by paving"
			if not _stat.has(what):
				_stat[what] = PackedFloat32Array()
			_stat[what].append(gap)
			if absf(gap) > 0.03:
				_worst.append([absf(gap), "%s cell %d_%d at x %.2f z %.2f: %.3f m" % [what, c.x, c.y, p.x, p.z, gap]])
	_worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	_worst.resize(mini(_worst.size(), 400))


func _ground_under(g: GroundTris, p: Vector3) -> float:
	var y := -INF
	for t in g.near(p.x, p.z):
		if g.kinds[t] != "doorstep":
			var h := g.height_in(t, p.x, p.z)
			if h > y:
				y = h
	return y


func _near_paving(p: Vector3) -> bool:
	for k: Vector2i in _cells:
		var g: GroundTris = _cells[k].tris
		for o: Vector3 in [Vector3(0.7, 0, 0), Vector3(-0.7, 0, 0), Vector3(0, 0, 0.7), Vector3(0, 0, -0.7), Vector3(1.6, 0, 1.6), Vector3(-1.6, 0, -1.6)]:
			for t in g.near(p.x + o.x, p.z + o.z):
				if g.kinds[t] != "terrain" and g.kinds[t] != "doorstep" and not is_nan(g.height_in(t, p.x + o.x, p.z + o.z)):
					return true
	return false


func _report(head: String, final: bool) -> void:
	var out := PackedStringArray(["GROUND GAP: " + head, "gap = visible - solid, cm (+ feet sink, - feet hang)"])
	var fails := 0
	var keys := _stat.keys()
	keys.sort()
	for k: String in keys:
		var g: PackedFloat32Array = _stat[k].duplicate()
		g.sort()
		var n := g.size()
		var lo := g[int(n * 0.01)]
		var hi := g[int((n - 1) * 0.99)]
		var sunk := 0
		for x in g:
			if x > SINK_LIMIT:
				sunk += 1
		var float_limit := EDGE_LIMIT if k in ["curb", "curb_ramp", "ground by paving"] or k in ["asphalt", "concrete", "gravel", "lot", "lot_concrete"] else FLOAT_LIMIT
		if k == "doorstep":
			float_limit = STEP_LIMIT
		var bad := hi > SINK_LIMIT or lo < -float_limit
		if bad:
			fails += 1
		out.append("%s %-17s %6d points: min %6.1f, 1%% %6.1f, median %5.1f, high %5.1f, max %5.1f; sinking > %.0f cm: %.1f %%" % [
			"FAIL" if bad else "ok  ", k, n, g[0] * 100, lo * 100, g[n / 2] * 100, hi * 100, g[n - 1] * 100, SINK_LIMIT * 100, 100.0 * sunk / n])
	out.append("worst spots:")
	for i in mini(30, _worst.size()):
		out.append("  " + _worst[i][1])
	out.append("%d failure(s)" % fails)
	var text := "\n".join(out)
	if final:
		print(text)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/ground_gap.txt", FileAccess.WRITE)
	f.store_string(text)
	f.close()
