# PlaceFootprint - D-226 a building whose plan is not one box: "rects" [[x0, z0, x1, z1, storeys], ...] that touch (a yard left free in the middle is a courtyard). Gives the outer
# walls of each storey as long straight pieces, the slabs per rect with their holes, and the lines round a hole. Openings come as "openings": [[axis, at, [hole, ...]], ...]
# (hole as in openings.gd; heights from the ground) and go to the wall they lie in. Used by place_shell.gd; the frame, thickness and level heights are the shell's.
# Depends on: LandmarkKit (solid slabs).
extends RefCounted


# [{side, axis, at, from, to, lo, hi, holes, storey}]: side n / s / w / e = where the wall looks to. up = floor of the second storey, low_top / top = upper edges of the walls.
static func walls(d: Dictionary, up: float, low_top: float, top: float) -> Array:
	var out: Array = []
	for lv in 2:
		var on: Array = d.rects.filter(func(q: Array) -> bool: return int(q[4]) > lv)
		for axis: String in ["x", "z"]:
			out.append_array(_edges(on, axis, lv, d.rects, up, low_top, top))
	for o: Array in d.get("openings", []):
		for h: Array in o[2]:
			var hit := false
			for w: Dictionary in out:
				if str(w.axis) == str(o[0]) and absf(float(w.at) - float(o[1])) < 0.05 and float(h[0]) >= float(w.from) - 0.01 and float(h[1]) <= float(w.to) + 0.01 and float(h[2]) >= float(w.lo) - 0.01 and float(h[2]) < float(w.hi):
					w.holes.append(h)
					hit = true
					break
			if not hit:
				push_error("places: opening %s at %s %s lies in no wall" % [h.slice(0, 5), o[0], o[1]])
	return out


static func _edges(on: Array, axis: String, lv: int, all: Array, up: float, low_top: float, top: float) -> Array:
	var i := 1 if axis == "x" else 0        # walls along x lie at a z
	var j := 1 - i
	var ats := {}
	var cuts := {}
	for q: Array in all:
		ats[float(q[i])] = true; ats[float(q[i + 2])] = true
		cuts[float(q[j])] = true; cuts[float(q[j + 2])] = true
	var line: Array = cuts.keys()
	line.sort()
	var inside := func(a: float, s: float, list: Array) -> int:   # storeys of the rect at this spot, 0 = open air
		for q: Array in list:
			if a > float(q[i]) and a < float(q[i + 2]) and s > float(q[j]) and s < float(q[j + 2]):
				return int(q[4])
		return 0
	var out: Array = []
	for at: float in ats:
		var run := {}
		for c in range(line.size() - 1):
			var m := (float(line[c]) + float(line[c + 1])) * 0.5
			var before: int = inside.call(at - 0.05, m, on)
			var after: int = inside.call(at + 0.05, m, on)
			var dir := 0 if (before > 0) == (after > 0) else (1 if before > 0 else -1)
			var hi := up if maxi(before, after) == 2 and lv == 0 else (top if lv == 1 else low_top)
			if not run.is_empty() and int(run.dir) == dir and is_equal_approx(float(run.hi), hi) and dir != 0:
				run.to = float(line[c + 1])
				continue
			if not run.is_empty() and int(run.dir) != 0:
				out.append(run)
			run = {"dir": dir, "axis": axis, "at": at, "from": float(line[c]), "to": float(line[c + 1]), "lo": -0.6 if lv == 0 else up, "hi": hi, "holes": [], "storey": lv,
				"side": ("s" if dir > 0 else "n") if axis == "x" else ("e" if dir > 0 else "w")}
		if not run.is_empty() and int(run.dir) != 0:
			out.append(run)
	return out


# A solid plate over rect q from y0 to y1 with the holes cut out.
static func slab(k: LandmarkKit, q: Array, y0: float, y1: float, holes: Array) -> void:
	var mine: Array = holes.filter(func(h: Rect2) -> bool: return h.intersects(Rect2(q[0], q[1], float(q[2]) - float(q[0]), float(q[3]) - float(q[1]))))
	var zs := [float(q[1]), float(q[3])]
	for h: Rect2 in mine:
		zs.append_array([clampf(h.position.y, q[1], q[3]), clampf(h.end.y, q[1], q[3])])
	zs.sort()
	for i in zs.size() - 1:
		var a := float(zs[i])
		var b := float(zs[i + 1])
		if b - a < 0.01:
			continue
		var cut: Array = mine.filter(func(h: Rect2) -> bool: return h.position.y < b - 0.01 and h.end.y > a + 0.01)
		cut.sort_custom(func(p: Rect2, o: Rect2) -> bool: return p.position.x < o.position.x)
		var x := float(q[0])
		for h: Rect2 in cut:
			if h.position.x > x + 0.01:
				k.block(Vector3(x, y0, a), Vector3(minf(h.position.x, q[2]), y1, b), "")
			x = maxf(x, h.end.x)
		if x < float(q[2]) - 0.01:
			k.block(Vector3(x, y0, a), Vector3(q[2], y1, b), "")


# The cut faces of a hole in a floor, from the ceiling under it (y0) to the floor above (y1).
static func hole_lining(r: PlaceMesh, h: Rect2, y0: float, y1: float) -> void:
	for f: Array in [[["x", h.position.y, 1.0], h.position.x, h.end.x], [["x", h.end.y, -1.0], h.position.x, h.end.x], [["z", h.position.x, 1.0], h.position.y, h.end.y], [["z", h.end.x, -1.0], h.position.y, h.end.y]]:
		r.wquad(f[0], f[1], f[2], y0, y1, 0.0, "plaster")
