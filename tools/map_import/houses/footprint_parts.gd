# FootprintParts - D-224: turns a footprint into the parts a real house is made of. split(): a right-angled outline into rectangles,
# largest first. mass(): those rectangles into wings (main body, garage, front / back / side wings), each with its own roof; bodies
# too deep for one roof are cut back (a garage stands forward, a back wing leaves room for a patio), never beyond the footprint.
# A wing: {rect (x, z in the house's frame), role, roof (gable / hip / lean), ridge ("x" / "z"), storeys, eave, rise, slope, parent, side}.
# Pure. Offline only. Depends on: nothing.
extends RefCounted

const SNAP := 0.45


static func split(poly: PackedVector2Array) -> Array[Rect2]:
	var xs := _lines(poly, true)
	var zs := _lines(poly, false)
	var nx := xs.size() - 1
	var nz := zs.size() - 1
	var out: Array[Rect2] = []
	if nx < 1 or nz < 1:
		return out
	var free := {}
	for i in nx:
		for k in nz:
			if Geometry2D.is_point_in_polygon(Vector2((xs[i] + xs[i + 1]) * 0.5, (zs[k] + zs[k + 1]) * 0.5), poly):
				free[Vector2i(i, k)] = true
	while not free.is_empty():
		var best := Rect2()
		var cells := Rect2i()
		for c: Vector2i in free:
			var wide := nx
			for k in range(c.y, nz):
				var i := c.x
				while i < wide and free.has(Vector2i(i, k)):
					i += 1
				wide = i
				if wide <= c.x:
					break
				var r := Rect2(xs[c.x], zs[c.y], xs[wide] - xs[c.x], zs[k + 1] - zs[c.y])
				if r.get_area() > best.get_area():
					best = r
					cells = Rect2i(c.x, c.y, wide - c.x, k + 1 - c.y)
		if best.get_area() < 2.5:
			break
		for i in range(cells.position.x, cells.end.x):
			for k in range(cells.position.y, cells.end.y):
				free.erase(Vector2i(i, k))
		if minf(best.size.x, best.size.y) >= 0.9:
			out.append(best)
	return out


static func _lines(poly: PackedVector2Array, along_x: bool) -> Array[float]:
	var all: Array[float] = []
	for p in poly:
		all.append(p.x if along_x else p.y)
	all.sort()
	var out: Array[float] = []
	var sum := 0.0
	var n := 0
	for i in all.size():
		if n > 0 and all[i] - sum / n > SNAP:
			out.append(sum / n)
			sum = 0.0
			n = 0
		sum += all[i]
		n += 1
	out.append(sum / n)
	return out


static func mass(parts: Array[Rect2], type: String, t: Dictionary, plan: Dictionary, rng: RandomNumberGenerator, data: Dictionary) -> Array:
	var body := parts[0]
	var extra := parts.slice(1)
	var wings: Array = []
	var widest := float(t.max_width)
	var garage := rng.randf() < float(t.garage)
	var left := rng.randf() < 0.5
	plan.porch_room = {}
	var full: bool = float((t.porch as Dictionary).get("full", 0.0)) > 0.0 and rng.randf() < float((t.porch as Dictionary).get("full", 0.0))
	if type == "trailer" or type == "flats":
		extra.clear() if type == "trailer" else null
		wings.append(_wing(body, "main"))
	else:
		# a front part of the footprint that is as wide as a garage is one
		var has_front := false
		for i in extra.size():
			var p: Rect2 = extra[i]
			if p.end.y > body.end.y + 1.0 and p.size.x > 3.0:
				has_front = true
		if type == "duplex":
			garage = true
		elif not has_front and body.size.y > 9.4 and (garage or body.size.y > widest) and body.size.x > 9.5:
			# cut the front back beside a garage or a front room
			var gw := clampf(body.size.x * rng.randf_range(0.4, 0.5), 3.9, 7.0)
			if garage and gw < 5.0:
				gw = 3.9
			var ahead := clampf(body.size.y - rng.randf_range(8.2, 9.6), 1.2, 6.0)
			var x0 := body.position.x if left else body.end.x - gw
			extra.push_front(Rect2(x0, body.end.y - ahead, gw, ahead))
			body.size.y -= ahead
		elif not has_front and garage and body.size.x > 13.5 and body.size.y <= 9.4:
			# a garage at one end of a long house, set back a little
			var gw := 6.4 if body.size.x > 16.5 else 3.9
			var back := rng.randf_range(0.5, 1.4)
			extra.push_front(Rect2(body.position.x if left else body.end.x - gw, body.position.y, gw, body.size.y - back))
			body = Rect2(body.position.x + (gw if left else 0.0), body.position.y, body.size.x - gw, body.size.y)
		elif full and not has_front and body.size.y > 9.0:
			body.size.y -= 2.3  # the front porch stands on the footprint
		var along_x := _ridge_x(body, type, widest, rng)
		var span := body.size.y if along_x else body.size.x
		if span > widest and along_x:  # cut the back
			var cut := minf(span - widest, 6.0)
			var bw := body.size.x * rng.randf_range(0.42, 0.62)
			if cut > 1.4:
				var x0 := body.position.x if rng.randf() < 0.5 else body.end.x - bw
				extra.append(Rect2(x0, body.position.y, bw, cut))
			body.position.y += cut
			body.size.y -= cut
		var main := _wing(body, "main")
		main.ridge = "x" if along_x else "z"
		wings.append(main)
	var main: Dictionary = wings[0]
	var hip := rng.randf() < float(t.hip)
	if hip and type != "trailer":
		main.roof = "hip"
		main.ridge = "x" if body.size.x >= body.size.y else "z"
	if type == "trailer" or type == "flats" or type == "duplex":
		main.ridge = "x" if body.size.x >= body.size.y else "z"
	main.storeys = int(plan.storeys)
	var pitch := deg_to_rad(float(t.pitch) + rng.randf_range(-3.0, 3.0))
	for p: Rect2 in extra:
		_add_part(wings, p, type, t, garage, rng)
	for w: Dictionary in wings:
		_roof(w, wings, plan, t, tan(pitch), type)
	_porch_room(wings, plan, full, type)
	return wings


static func _wing(r: Rect2, role: String) -> Dictionary:
	return {"rect": r, "role": role, "roof": "gable", "ridge": "x", "storeys": 1, "parent": -1, "side": ""}


static func _ridge_x(b: Rect2, type: String, widest: float, rng: RandomNumberGenerator) -> bool:
	if type in ["folk", "bungalow"]:
		if b.size.x <= widest and b.size.x < b.size.y * 1.15 and rng.randf() < 0.75:
			return false
	elif b.size.x < b.size.y * 0.72 and b.size.x <= widest:
		return false
	return true


# Puts one more rectangle of the footprint on the wing it shares the longest wall with.
static func _add_part(wings: Array, p: Rect2, type: String, _t: Dictionary, garage: bool, rng: RandomNumberGenerator) -> void:
	var best := 0.5
	var parent := -1
	var side := ""
	for i in wings.size():
		var m: Rect2 = wings[i].rect
		var over_x := minf(m.end.x, p.end.x) - maxf(m.position.x, p.position.x)
		var over_z := minf(m.end.y, p.end.y) - maxf(m.position.y, p.position.y)
		for c: Array in [["f", absf(p.position.y - m.end.y), over_x], ["b", absf(p.end.y - m.position.y), over_x],
				["r", absf(p.position.x - m.end.x), over_z], ["l", absf(p.end.x - m.position.x), over_z]]:
			if float(c[1]) < 0.3 and float(c[2]) > best:
				best = c[2]
				parent = i
				side = c[0]
	if parent < 0:
		return
	var w := _wing(p, "back" if side == "b" else ("front" if side == "f" else "side"))
	w.parent = parent
	w.side = side
	var m: Dictionary = wings[parent]
	var small := minf(p.size.x, p.size.y) < 2.3 or p.get_area() < 9.0
	if small:
		w.roof = "lean"
		if side == "f" and p.size.x > 1.6 and parent == 0:
			w.role = "porch"  # a small thing standing forward is an open porch
	else:
		var ahead: bool = p.end.y > (m.rect as Rect2).end.y + 0.5
		w.ridge = "z" if side in ["f", "b"] or (ahead and p.size.x < p.size.y * 1.3) else "x"
		if side in ["f", "b"] and p.size.x > 11.5:
			w.ridge = "x"
			w.roof = "lean" if p.size.y < 4.0 else "gable"
	var taken := wings.any(func(o: Dictionary) -> bool: return o.role == "garage")
	var deep: float = p.size.y + ((m.rect as Rect2).size.y if side == "f" else 0.0)
	if garage and (not taken or type == "duplex") and not small and p.size.x > 3.0 and p.size.x < 9.8 and deep > 5.4 \
			and p.end.y > (wings[0].rect as Rect2).end.y - 2.5 and side != "b":
		w.role = "garage"
	if type in ["folk", "modern"] and int(m.storeys) > 1 and w.role in ["front", "side"] and not small and p.get_area() > 16.0 and rng.randf() < 0.45:
		w.storeys = 2
	wings.append(w)


# Heights of one wing's walls and roof, and how far its roof runs on into its parent's.
static func _roof(w: Dictionary, wings: Array, plan: Dictionary, t: Dictionary, slope: float, type: String) -> void:
	var r: Rect2 = w.rect
	var n := int(w.storeys)
	w.eave = float(plan.floor) + float(plan.storey) * n + 0.3 * (n - 1) + 0.12
	if type == "split":
		w.eave = 4.25 if w.role != "garage" and w.role != "porch" else 2.95
	w.slope = slope
	var span := r.size.x if w.ridge == "z" else r.size.y
	if w.roof == "hip":
		span = minf(r.size.x, r.size.y)
	w.rise = span * 0.5 * slope
	if w.role == "main" and w.rise > 5.2:
		w.rise = 5.2
		w.slope = 5.2 / (span * 0.5)
	w.into = 0.0
	if int(w.parent) < 0:
		return
	var p: Dictionary = wings[w.parent]
	var pr: Rect2 = p.rect
	if w.roof == "lean":
		var out := r.size.y if w.side in ["f", "b"] else r.size.x
		w.slope = tan(deg_to_rad(12.0))
		w.rise = out * float(w.slope)
		w.eave = maxf(minf(float(p.eave), float(plan.floor) + float(plan.storey) + 0.1) - w.rise, 2.35)
		return
	if float(w.eave) + float(w.rise) > float(p.eave) + float(p.rise) - 0.25:  # never higher than what it stands against
		w.rise = maxf(float(p.eave) + float(p.rise) - 0.25 - float(w.eave), 0.5)
		w.slope = float(w.rise) / (span * 0.5)
	var under_eave: bool = p.roof == "hip" or (p.ridge == "x") == (w.side in ["f", "b"])
	var toward: bool = (w.ridge == "z") == (w.side in ["f", "b"])
	if toward and under_eave and float(w.eave) >= float(p.eave) - 0.05:
		w.into = minf((float(w.rise) + float(w.eave) - float(p.eave)) / float(p.slope) + 0.15, (pr.size.y if w.side in ["f", "b"] else pr.size.x) * 0.5)


# Where a deep front porch could stand: the open ground beside a wing that stands forward, or the strip cut off the front.
static func _porch_room(wings: Array, plan: Dictionary, full: bool, type: String) -> void:
	var m: Rect2 = wings[0].rect
	var x0 := m.position.x
	var x1 := m.end.x
	var depth := 0.0
	for w: Dictionary in wings:
		if w.role == "porch" or int(w.parent) != 0 or w.side != "f":
			continue
		var r: Rect2 = w.rect
		depth = maxf(depth, r.size.y)
		if r.get_center().x < m.get_center().x:
			x0 = maxf(x0, r.end.x)
		else:
			x1 = minf(x1, r.position.x)
	plan.porch_room = {"x0": x0, "x1": x1, "depth": depth, "full": full and x1 - x0 > 3.5 and type != "trailer"}
