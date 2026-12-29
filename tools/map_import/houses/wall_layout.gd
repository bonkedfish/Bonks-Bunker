# WallLayout - D-224: the walls of one planned house (house_plan.gd) and what is in them: front door, garage doors, patio door, windows by
# room size and age of the house, basement windows; and the porch, dormers and chimney that go with them. Writes into the plan:
#   levels    [{y: floor, h: floor to ceiling}]
#   walls     [{wing, side f / b / l / r, a: start (x, z), right, out, len, y0, y1, low: stands on the ground, holes: [opening ...]}]
#             opening: {t: middle along the wall, w, y: middle above ground, h, kind: window / picture / bath / basement / door / back_door / patio / garage, level}
#   door      {wall, t, at (x, z)}, porch {kind, x0, x1, z, depth}, dormers [{x}], chimney {}, attic_windows
# Pure. Offline only. Depends on: nothing.
extends RefCounted

const SIDES := {"f": [Vector2(0, 1), Vector2(1, 0)], "r": [Vector2(1, 0), Vector2(0, -1)], "b": [Vector2(0, -1), Vector2(-1, 0)], "l": [Vector2(-1, 0), Vector2(0, 1)]}
const DOOR_W := 0.95
const DOOR_H := 2.08


static func lay_out(plan: Dictionary, t: Dictionary, data: Dictionary, rng: RandomNumberGenerator) -> void:
	_levels(plan)
	_walls(plan)
	_front_door(plan, rng)
	_garages(plan, rng)
	_chimney(plan, t, rng)
	_porch(plan, t, rng)
	_back_door(plan, rng)
	_windows(plan, t, data, rng)
	_dormers(plan, rng)


static func _levels(plan: Dictionary) -> void:
	plan.levels = []
	if plan.type == "split":
		plan.levels = [{"y": -0.9, "h": 2.3}, {"y": 1.62, "h": 2.5}]
		return
	for i in int(plan.wings[0].storeys):
		plan.levels.append({"y": float(plan.floor) + i * (float(plan.storey) + 0.3), "h": float(plan.storey)})


# Start of a wing's side, seen from outside with the wall running to the right.
static func start(r: Rect2, side: String) -> Vector2:
	match side:
		"f": return Vector2(r.position.x, r.end.y)
		"r": return r.end
		"b": return Vector2(r.end.x, r.position.y)
	return r.position


static func _walls(plan: Dictionary) -> void:
	plan.walls = []
	for i in plan.wings.size():
		var w: Dictionary = plan.wings[i]
		if w.role == "porch":
			continue
		for side: String in SIDES:
			var a := start(w.rect, side)
			var right: Vector2 = SIDES[side][1]
			var out: Vector2 = SIDES[side][0]
			var long: float = w.rect.size.x if side in ["f", "b"] else w.rect.size.y
			var free := [Vector2(0.0, long)]
			for k in plan.wings.size():
				var o: Dictionary = plan.wings[k]
				if k == i or o.role == "porch":
					continue
				var probe: Rect2 = (o.rect as Rect2).grow(0.06)
				var mid := a + right * long * 0.5 + out * 0.02
				var line_in: bool = (mid.y > probe.position.y and mid.y < probe.end.y) if side in ["f", "b"] else (mid.x > probe.position.x and mid.x < probe.end.x)
				if not line_in:
					continue
				var c0 := ((o.rect as Rect2).position - a).dot(right)
				var c1 := ((o.rect as Rect2).end - a).dot(right)
				var s0 := maxf(minf(c0, c1), 0.0)
				var s1 := minf(maxf(c0, c1), long)
				if s1 - s0 < 0.05:
					continue
				var next: Array = []
				for f: Vector2 in free:
					if s0 > f.x + 0.05:
						next.append(Vector2(f.x, minf(f.y, s0)))
					if s1 < f.y - 0.05:
						next.append(Vector2(maxf(f.x, s1), f.y))
				free = next
				if float(w.eave) > float(o.eave) + 0.3:
					plan.walls.append({"wing": i, "side": side, "a": a + right * s0, "right": right, "out": out, "len": s1 - s0, "y0": float(o.eave) - 0.3,
						"y1": float(w.eave), "low": false, "holes": []})
			for f: Vector2 in free:
				if f.y - f.x > 0.1:
					plan.walls.append({"wing": i, "side": side, "a": a + right * f.x, "right": right, "out": out, "len": f.y - f.x, "y0": -0.6,
						"y1": float(w.eave), "low": true, "holes": []})


static func _front_door(plan: Dictionary, rng: RandomNumberGenerator) -> void:
	var best := -1
	var score := -1.0
	for i in plan.walls.size():
		var w: Dictionary = plan.walls[i]
		if not w.low or float(w.len) < 1.7 or plan.wings[w.wing].role == "garage":
			continue
		var s: float = {"f": 100.0, "l": 20.0, "r": 20.0, "b": 0.0}[w.side] + minf(float(w.len), 8.0) + (30.0 if w.wing == 0 else 0.0)
		if s > score:
			score = s
			best = i
	plan.door = {"look": plan.door, "wall": best}
	if best < 0:
		return
	var w: Dictionary = plan.walls[best]
	var long := float(w.len)
	var t := long * 0.5
	if plan.type in ["foursquare", "bungalow", "folk"]:
		t = long * (0.5 if rng.randf() < 0.3 else (0.27 if rng.randf() < 0.5 else 0.73))
	elif plan.type == "cape":
		t = long * 0.5
	elif plan.type == "trailer":
		t = long * (0.36 if rng.randf() < 0.5 else 0.62)
	else:  # beside the part that stands forward
		var x0 := (w.a as Vector2).x
		var near := 1.35
		t = long * rng.randf_range(0.35, 0.65)
		for o: Dictionary in plan.wings:
			if o.side == "f" and w.side == "f":
				if absf((o.rect as Rect2).end.x - x0) < 0.3:
					t = near
				elif absf((o.rect as Rect2).position.x - x0 - long) < 0.3:
					t = long - near
	t = clampf(t, minf(1.0, long * 0.5), maxf(long - 1.0, long * 0.5))
	plan.door.t = t
	plan.door.at = (w.a as Vector2) + (w.right as Vector2) * t
	var fl := float(plan.floor)
	w.holes.append({"t": t, "w": DOOR_W, "y": fl + DOOR_H * 0.5, "h": DOOR_H, "kind": "door", "level": 0})
	if plan.type == "duplex":
		var t2 := long - t if absf(long - 2.0 * t) > 3.0 else (t + 3.0 if t + 4.0 < long else t - 3.0)
		if t2 > 0.8 and t2 < long - 0.8:
			w.holes.append({"t": t2, "w": DOOR_W, "y": fl + DOOR_H * 0.5, "h": DOOR_H, "kind": "door", "level": 0, "second": true})


static func _garages(plan: Dictionary, rng: RandomNumberGenerator) -> void:
	for w: Dictionary in plan.walls:
		if plan.wings[w.wing].role != "garage" or w.side != "f" or not w.low:
			continue
		var long := float(w.len)
		if long < 3.0:
			continue
		if long > 5.7 and rng.randf() < 0.6:
			w.holes.append({"t": long * 0.5, "w": 4.88, "y": 1.12, "h": 2.14, "kind": "garage", "level": 0})
		elif long > 5.7:
			for k: float in [0.28, 0.72]:
				w.holes.append({"t": long * k, "w": 2.44, "y": 1.12, "h": 2.14, "kind": "garage", "level": 0})
		else:
			w.holes.append({"t": long * 0.5, "w": 2.6, "y": 1.12, "h": 2.14, "kind": "garage", "level": 0})


static func _chimney(plan: Dictionary, t: Dictionary, rng: RandomNumberGenerator) -> void:
	plan.chimney = {}
	if rng.randf() > float(t.chimney):
		return
	var m: Dictionary = plan.wings[0]
	var ends: Array = []
	for i in plan.walls.size():
		var w: Dictionary = plan.walls[i]
		if w.wing == 0 and w.low and float(w.len) > 4.0 and w.side in (["l", "r"] if m.ridge == "x" else ["b"]):
			ends.append(i)
	if m.roof != "hip" and not ends.is_empty() and rng.randf() < 0.6:
		var i: int = ends[rng.randi() % ends.size()]
		var w: Dictionary = plan.walls[i]
		plan.chimney = {"kind": "outside", "wall": i, "t": float(w.len) * rng.randf_range(0.36, 0.64), "w": rng.randf_range(0.95, 1.5), "stone": rng.randf() < 0.2}
		w["blocked"] = Vector2(float(plan.chimney.t), float(plan.chimney.w) * 0.5 + 0.15)
	else:
		plan.chimney = {"kind": "roof", "along": rng.randf_range(-0.6, 0.6), "across": rng.randf_range(-0.35, 0.05), "w": 0.62, "stone": false}


static func _porch(plan: Dictionary, t: Dictionary, rng: RandomNumberGenerator) -> void:
	plan.porch = {"kind": "none"}
	if int(plan.door.wall) < 0:
		return
	var w: Dictionary = plan.walls[plan.door.wall]
	var x := float(plan.door.t)
	var long := float(w.len)
	var room: Dictionary = plan.porch_room
	var kind := ""
	var pick := rng.randf()
	for k: String in t.porch:
		pick -= float(t.porch[k])
		if pick <= 0.0 and kind == "":
			kind = k
	if kind == "":
		kind = "stoop"
	if room.full:
		kind = "full"
	elif kind == "full" and long < 3.6:
		kind = "door"
	var p := {"kind": kind, "t0": x - 0.85, "t1": x + 0.85, "depth": 1.15}
	match kind:
		"full":
			p.t0 = 0.05
			p.t1 = long - 0.05
			p.depth = 2.2
			if not room.full and rng.randf() < 0.4 and long > 7.0:  # over a part of the front only
				p.t0 = 0.05 if x < long * 0.5 else long * 0.4
				p.t1 = long * 0.6 if x < long * 0.5 else long - 0.05
			p.t0 = minf(p.t0, x - 0.8)
			p.t1 = maxf(p.t1, x + 0.8)
		"door":
			var half := rng.randf_range(1.25, 1.75)
			p.t0 = maxf(x - half, 0.02)
			p.t1 = minf(x + half, long - 0.02)
			p.depth = rng.randf_range(1.6, 2.0)
		"recess":
			if w.side == "f" and w.wing == 0 and float(room.depth) > 1.1:
				var wide := minf(long, rng.randf_range(2.8, 6.0))
				p.t0 = 0.0 if x < long * 0.5 else long - wide
				p.t1 = wide if x < long * 0.5 else long
				p.t0 = minf(p.t0, maxf(x - 0.9, 0.0))
				p.t1 = maxf(p.t1, minf(x + 0.9, long))
				p.depth = clampf(float(room.depth) - 0.15, 1.2, 2.1)
			else:
				p.kind = "hood"
	plan.porch = p


static func _back_door(plan: Dictionary, rng: RandomNumberGenerator) -> void:
	var best := -1
	var long := 0.0
	for i in plan.walls.size():
		var w: Dictionary = plan.walls[i]
		if w.low and w.side == "b" and plan.wings[w.wing].role != "garage" and float(w.len) > long and i != int(plan.door.wall):
			long = float(w.len)
			best = i
	plan.back = {"wall": best}
	if best < 0 or long < 2.2 or plan.type == "flats":
		plan.back.wall = -1
		return
	var patio: bool = plan.year > 1958 and plan.type != "trailer" and long > 4.0 and rng.randf() < 0.55
	var ww := 1.8 if patio else 0.9
	var t := clampf(long * rng.randf_range(0.2, 0.8), ww * 0.5 + 0.5, long - ww * 0.5 - 0.5)
	plan.back.t = t
	var fl := float(plan.floor)
	plan.walls[best].holes.append({"t": t, "w": ww, "y": fl + DOOR_H * 0.5, "h": DOOR_H, "kind": "patio" if patio else "back_door", "level": 0})


# Is [t - half, t + half] clear of the wall's other openings, its chimney and its ends?
static func fits(w: Dictionary, t: float, half: float, level: int, gap := 0.3, y := 0.0, h := 0.0) -> bool:
	if t - half < 0.35 or t + half > float(w.len) - 0.35:
		return false
	if w.has("blocked") and absf(t - (w.blocked as Vector2).x) < half + (w.blocked as Vector2).y:
		return false
	for o: Dictionary in w.holes:
		var over: bool = int(o.level) == level if h == 0.0 else absf(float(o.y) - y) < (float(o.h) + h) * 0.5 + 0.15
		if over and absf(float(o.t) - t) < half + float(o.w) * 0.5 + gap:
			return false
	return true


static func _windows(plan: Dictionary, t: Dictionary, data: Dictionary, rng: RandomNumberGenerator) -> void:
	var sizes: Dictionary = data.window_sizes
	var usual: Dictionary = sizes[t.windows]
	var top := float(data.window_top_m)
	var picture: bool = plan.type in ["ranch", "minimal", "split", "duplex"] or (plan.type in ["modern", "bungalow"] and rng.randf() < 0.5)
	var paired: bool = rng.randf() < float(usual.pair)
	for w: Dictionary in plan.walls:
		var wing: Dictionary = plan.wings[w.wing]
		var long := float(w.len)
		if long < 1.6:
			continue
		if wing.role == "garage":
			if w.low and w.side in ["l", "r"] and long > 3.5 and rng.randf() < 0.5:
				_put(plan, w, long * rng.randf_range(0.35, 0.65), 0.8, 0.8, 0.05 + 1.95 - 0.4, "window", 0)
			if int(wing.storeys) < 2:
				continue
		var spots: Array[float] = []
		var step := rng.randf_range(2.9, 3.9) if w.side == "f" else rng.randf_range(3.4, 5.0)
		if plan.type == "flats":
			step = 3.0
		var n := maxi(1, roundi(long / step))
		for k in n:
			spots.append(long * (k + 0.5) / n + (rng.randf_range(-0.25, 0.25) if plan.type != "flats" and w.side != "f" else 0.0))
		for lv in plan.levels.size():
			var level: Dictionary = plan.levels[lv]
			if lv >= int(wing.storeys) and plan.type != "split":
				break
			if float(level.y) + top > float(w.y1) + 0.1 or float(level.y) + 0.6 < float(w.y0) and lv > 0:
				continue
			if not w.low and float(level.y) + 0.5 < float(w.y0):
				continue
			var wtop := float(level.y) + top
			if plan.type == "split" and lv == 0:
				for x: float in spots:
					_put(plan, w, x, float(usual.w), 0.6, 0.62, "window", 0)
				continue
			if w.side == "f" and lv == 0 and wing.role != "garage" and picture:  # the living room's big window
				var free := _gap(w, 0)
				if free.y - free.x > 3.0:
					var pw := minf(float(sizes.picture.w), free.y - free.x - 0.9)
					_put(plan, w, (free.x + free.y) * 0.5, pw, float(sizes.picture.h), wtop - float(sizes.picture.h) * 0.5, "picture", lv)
			for x: float in spots:
				var r := rng.randf()
				if w.side != "f" and r < (0.16 if n > 1 else 0.05) and plan.type != "flats":
					continue
				if w.side != "f" and r > 0.84 and plan.type != "flats":
					_put(plan, w, x, float(sizes.bath.w), float(sizes.bath.h), wtop - float(sizes.bath.h) * 0.5, "bath", lv)
					continue
				var ww := float(usual.w) * (2.05 if paired and w.side == "f" else 1.0)
				if not _put(plan, w, x, ww, float(usual.h), wtop - float(usual.h) * 0.5, "window", lv):
					for off: float in [0.7, -0.7, 1.3, -1.3]:
						if _put(plan, w, x + off, float(usual.w), float(usual.h), wtop - float(usual.h) * 0.5, "window", lv):
							break
		if w.low and float(plan.floor) > 0.45 and w.side != "f" and plan.type != "trailer":
			for x: float in spots:
				if rng.randf() < 0.6:
					_put(plan, w, x + 0.4, float(sizes.basement.w), float(sizes.basement.h), float(plan.floor) - 0.28, "basement", -1)


static func _put(_plan: Dictionary, w: Dictionary, t: float, ww: float, h: float, y: float, kind: String, level: int) -> bool:
	if not fits(w, t, ww * 0.5, level, 0.45, y, h) or y - h * 0.5 < float(w.y0) + 0.1 or y + h * 0.5 > float(w.y1) - 0.12:
		return false
	w.holes.append({"t": t, "w": ww, "y": y, "h": h, "kind": kind, "level": level})
	return true


# The longest stretch of a wall without an opening on this level.
static func _gap(w: Dictionary, level: int) -> Vector2:
	var cuts: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(float(w.len), float(w.len))]
	for o: Dictionary in w.holes:
		if int(o.level) == level:
			cuts.append(Vector2(float(o.t) - float(o.w) * 0.5 - 0.3, float(o.t) + float(o.w) * 0.5 + 0.3))
	cuts.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
	var best := Vector2.ZERO
	for i in cuts.size() - 1:
		if cuts[i + 1].x - cuts[i].y > best.y - best.x:
			best = Vector2(cuts[i].y, cuts[i + 1].x)
	return best


static func _dormers(plan: Dictionary, rng: RandomNumberGenerator) -> void:
	plan.dormers = []
	var m: Dictionary = plan.wings[0]
	if not plan.get("attic", false) and not (plan.type in ["cape", "foursquare"] and rng.randf() < 0.5):
		return
	if (m.ridge != "x" and m.roof != "hip") or float(m.rise) < 2.1:
		return
	var r: Rect2 = m.rect
	var x0 := r.position.x + 1.2
	var x1 := r.end.x - 1.2
	for w: Dictionary in plan.wings:  # not where another roof runs in
		if w.side == "f" and float(w.into) > 0.0:
			if (w.rect as Rect2).get_center().x < r.get_center().x:
				x0 = maxf(x0, (w.rect as Rect2).end.x + 0.6)
			else:
				x1 = minf(x1, (w.rect as Rect2).position.x - 0.6)
	if m.roof == "hip":
		x0 = r.get_center().x - 0.1
		x1 = r.get_center().x + 0.1
	if x1 - x0 < 0.1:
		return
	if x1 - x0 > 5.0:
		plan.dormers = [{"x": lerpf(x0, x1, 0.22)}, {"x": lerpf(x0, x1, 0.78)}]
	else:
		plan.dormers = [{"x": (x0 + x1) * 0.5}]
