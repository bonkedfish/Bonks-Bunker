# KhsPlan - D-218 the floor plan of Kearney High as questions the builders ask: rooms by id, the openings, windows and neighbours of a wall, what lies
# outside. Data: data/landmarks/kearney_high_plan.json. Sides: n, s, w, e. Levels: "G" (floor 0.12) and "U" (4.32); a "GU" room is both. Depends on: nothing.
extends RefCounted

const T := 0.15        # half a wall
const G := 0.12
const U := 4.32
const WIN := {  # bay, width, sill, head (above the room's floor)
	"std": [4.0, 2.6, 1.0, 2.9], "high": [3.6, 2.2, 2.25, 3.05], "tall": [4.0, 2.6, 0.9, 6.6], "wall": [3.4, 2.9, 0.45, 6.9],
	"clear": [5.0, 3.2, 5.3, 7.2], "stair": [5.0, 2.4, 1.6, 6.9], "lots": [3.0, 2.4, 0.8, 3.1]}

var rooms := {}
var order: Array = []
var openings: Array = []


func _init(d: Dictionary) -> void:
	for r: Dictionary in d.rooms:
		rooms[r.id] = r
		order.append(r.id)
	openings = d.openings


func has(id: String, lv: String) -> bool:
	return str(rooms[id].level).contains(lv)


func floor_of(id: String) -> float:
	return G if has(id, "G") else U


# Top of the structure over a room (underside of its slab), and the slab's top.
func top_of(id: String) -> float:
	return float(rooms[id].get("top", 3.9 if rooms[id].level == "G" else 8.0))


# [axis the wall runs along, at, from, to]
func line(id: String, side: String) -> Array:
	var q: Array = rooms[id].rect
	match side:
		"n": return ["x", float(q[1]), float(q[0]), float(q[2])]
		"s": return ["x", float(q[3]), float(q[0]), float(q[2])]
		"w": return ["z", float(q[0]), float(q[1]), float(q[3])]
	return ["z", float(q[2]), float(q[1]), float(q[3])]


func holes(l: Array, lv: String) -> Array:
	return openings.filter(func(o: Array) -> bool: return o[0] == l[0] and is_equal_approx(o[1], l[1]) and str(o[5]) == lv and o[2] > l[2] and o[2] < l[3])


func covered(x: float, z: float, lv: String, but := "") -> String:
	for id: String in order:
		var q: Array = rooms[id].rect
		if id != but and has(id, lv) and x > q[0] and x < q[2] and z > q[1] and z < q[3]:
			return id
	return ""


# Parts [from, to] of a room's side with no room on the other side at this level.
func outside(id: String, side: String, lv: String) -> Array:
	var l := line(id, side)
	var off := 0.5 if side in ["s", "e"] else -0.5
	var out: Array = []
	for p: Array in pieces(l, lv):
		var m := (float(p[0]) + float(p[1])) * 0.5
		var c := covered(m, l[1] + off, lv) if l[0] == "x" else covered(l[1] + off, m, lv)
		if c != "":
			continue
		if not out.is_empty() and is_equal_approx(out[-1][1], p[0]):
			out[-1][1] = p[1]
		else:
			out.append([p[0], p[1]])
	return out


# The line cut at every room corner on it.
func pieces(l: Array, lv: String) -> Array:
	var cuts := [l[2], l[3]]
	for id: String in order:
		var q: Array = rooms[id].rect
		if not has(id, lv):
			continue
		for v: float in ([q[0], q[2]] if l[0] == "x" else [q[1], q[3]]):
			if v > l[2] + 0.01 and v < l[3] - 0.01 and not cuts.has(v):
				cuts.append(v)
	cuts.sort()
	var out: Array = []
	for i in cuts.size() - 1:
		out.append([cuts[i], cuts[i + 1]])
	return out


# Windows of a room's side: [centre, width, y0, y1] in the school's frame.
func windows(id: String, side: String) -> Array:
	var kind: Variant = rooms[id].get("win", "std")
	if kind is Dictionary:
		kind = kind.get(side, "none")
	if kind is Array:
		return kind
	if not WIN.has(str(kind)):
		return []
	var w: Array = WIN[str(kind)]
	var fy := floor_of(id)
	var lv := "U" if fy + float(w[2]) > U else "G"
	var out: Array = []
	for p: Array in outside(id, side, lv):
		var len := float(p[1]) - float(p[0])
		var n := floori((len - 0.6) / float(w[0]))
		if n < 1 and len > float(w[1]) + 0.8:
			n = 1
		for i in n:
			var c := float(p[0]) + len * (i + 0.5) / n
			var bad := false
			for o: Array in holes(line(id, side), "G" if fy < 1.0 else "U"):
				bad = bad or absf(float(o[2]) - c) < (float(o[3]) + float(w[1])) * 0.5 + 0.3
			if not bad:
				out.append([c, float(w[1]), fy + float(w[2]), fy + float(w[3])])
	return out


# Rect a (x0, z0, x1, z1) without the rects in `cut`.
static func minus(a: Array, cut: Array) -> Array:
	var out: Array = [a]
	for b: Array in cut:
		var next: Array = []
		for q: Array in out:
			var x0 := maxf(q[0], b[0])
			var x1 := minf(q[2], b[2])
			var z0 := maxf(q[1], b[1])
			var z1 := minf(q[3], b[3])
			if x1 - x0 < 0.01 or z1 - z0 < 0.01:
				next.append(q)
				continue
			for p: Array in [[q[0], q[1], x0, q[3]], [x1, q[1], q[2], q[3]], [x0, q[1], x1, z0], [x0, z1, x1, q[3]]]:
				if p[2] - p[0] > 0.01 and p[3] - p[1] > 0.01:
					next.append(p)
		out = next
	return out
