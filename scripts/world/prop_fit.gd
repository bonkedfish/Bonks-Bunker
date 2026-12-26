# PropFit — 12-12: picks real models (data/art/prop_catalog.json) for a furniture box and fits them to it. Pure: no
# nodes. Used at tool time by LandmarkKit (furniture boxes in built landmarks) and at run time by InteriorLook (named
# box furniture in hand-made scenes). plan() returns [[model path, Transform3D, shadows, visible_m], ...]: one model
# turned so its long side follows the box's, scaled (within scale_range) to fit, standing on the box's bottom, or a
# row of them along a long box. The choice (among the pick_from_best closest in shape) is seeded by the position, so
# a rebuild picks the same. Depends on: DataLoader; data/art/interior_props.json, data/art/prop_catalog.json.
class_name PropFit
extends RefCounted

static var _cfg: Dictionary = {}
static var _catalog: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = DataLoader.load_json("res://data/art/interior_props.json")
		if FileAccess.file_exists("res://data/art/prop_catalog.json"):
			_catalog = DataLoader.load_json("res://data/art/prop_catalog.json").get("models", {})
	return _cfg


static func catalog() -> Dictionary:
	cfg()
	return _catalog


# o = the box frame's origin, ax / az = its horizontal axes (unit), lo / hi = the box (or group of boxes) in that frame.
# only = model ids to choose from (empty: any model of the role). tile false = always one model.
static func plan(role: String, o: Vector3, ax: Vector3, az: Vector3, lo: Vector3, hi: Vector3, only: Array = [], tile := true) -> Array:
	var c := cfg()
	var size := hi - lo
	var long_x := size.x >= size.z
	var g_long := maxf(size.x, size.z)
	var g_short := maxf(minf(size.x, size.z), 0.05)
	var cands: Array = []
	for id: String in _catalog:
		var m: Dictionary = _catalog[id]
		if (only.is_empty() and str(m.role) != role) or (not only.is_empty() and not only.has(id)):
			continue
		var ms: Array = m.size
		var m_long := maxf(float(ms[0]), float(ms[2]))
		var m_short := maxf(minf(float(ms[0]), float(ms[2])), 0.05)
		var score := absf(log((m_long / m_short) / (g_long / g_short))) + absf(log(maxf(float(ms[1]), 0.05) / maxf(size.y, 0.05))) * 0.7
		var tris := float(m.get("tris", 0))
		if g_long / g_short > float(c.get("row_ratio", 3.0)) and tris > float(c.get("row_max_tris", 2500)):
			continue  # D-189: a row (theatre seats, bleachers, desks) repeats the model many times: cheap ones only
		score += tris / 1000.0 * float(c.get("tri_weight", 0.06))
		cands.append([score, id])
	if cands.is_empty():
		return []
	cands.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var pick_n := mini(int(c.get("pick_from_best", 4)), cands.size())
	var hsh := absi(hash(Vector3i((o * 10.0).round())))
	var id: String = cands[hsh % pick_n][1]
	var m: Dictionary = _catalog[id]
	var ms: Array = m.size
	var mc: Array = m.centre
	var model_x_long := float(ms[0]) >= float(ms[2])
	var m_long := maxf(float(ms[0]), float(ms[2]))
	var m_short := maxf(minf(float(ms[0]), float(ms[2])), 0.05)
	var m_h := maxf(float(ms[1]), 0.05)
	var lim: Array = c.get("scale_range", [0.7, 1.35])
	var sc := clampf(minf(minf(g_short / m_short, size.y / m_h), g_long / m_long), float(lim[0]), float(lim[1]))
	var n := maxi(1, int(round(g_long / (m_long * sc)))) if tile else 1  # D-193: one TV, not a row of them
	if n > 1:
		sc = clampf(minf(g_long / n / m_long, minf(g_short / m_short, size.y / m_h)), float(lim[0]), float(lim[1]))
	var long_dir := ax if long_x else az
	var bx := long_dir if model_x_long else long_dir.cross(Vector3.UP)
	var bz := bx.cross(Vector3.UP)
	var flip := 1.0 if (hsh >> 3) % 2 == 0 else -1.0
	var jitter := deg_to_rad(float(c.get("yaw_jitter_deg", {}).get(role, 3.0))) * ((((hsh >> 5) % 200) / 100.0) - 1.0)
	var rot_sc := Basis(bx * flip, Vector3.UP, bz * flip).rotated(Vector3.UP, jitter).scaled(Vector3.ONE * sc)
	var off := rot_sc * Vector3(float(mc[0]), float(mc[1]), float(mc[2]))  # centre is real-world (after base)
	var basis := rot_sc.scaled(Vector3.ONE * float(m.get("base", 1.0)))  # D-192: Kenney models are scaled to size
	var shadows := maxf(m_long, m_h) * sc > float(c.get("shadow_min_m", 0.9))
	var vis := float(c.get("visible_m", {}).get(role, 40.0))
	var mid := (lo + hi) * 0.5
	var out: Array = []
	for t in n:
		var along := ((float(t) + 0.5) / float(n) * 2.0 - 1.0) * g_long * 0.5 if n > 1 else 0.0
		var local := Vector3(mid.x, lo.y, mid.z) + (Vector3(along, 0, 0) if long_x else Vector3(0, 0, along))
		var world := o + ax * local.x + Vector3.UP * local.y + az * local.z
		out.append([str(m.path), Transform3D(basis, world - off), shadows, vis])
	return out


# A box (xf, size) in the frame (o, ax, az): [min, max] of its corners.
static func local_box(o: Vector3, ax: Vector3, az: Vector3, xf: Transform3D, size: Vector3) -> Array:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var h := size * 0.5
	for k in 8:
		var w := xf * Vector3(h.x if k & 1 else -h.x, h.y if k & 2 else -h.y, h.z if k & 4 else -h.z) - o
		var p := Vector3(w.dot(ax), w.y, w.dot(az))
		lo = lo.min(p)
		hi = hi.max(p)
	return [lo, hi]
