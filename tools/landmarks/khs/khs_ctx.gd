# KhsCtx - D-218 one room being built: its own mesh collector (so that every room culls by itself), its inside box, a random generator from the room's
# name, and the pens: at() puts the frame on the floor, on() on a wall (x along the wall, y up, z into the room). Props and room files draw through it.
# Depends on: KhsPlan, CasinoRoomMesh, LandmarkKit, PropStream.
extends RefCounted

const T := 0.15

var k: LandmarkKit
var m: CasinoRoomMesh
var plan: RefCounted
var id := ""
var room: Dictionary
var x0 := 0.0
var z0 := 0.0
var x1 := 0.0
var z1 := 0.0
var w := 0.0
var l := 0.0
var fy := 0.0
var ceil_y := 3.4      # height of the visible ceiling above the floor
var rng := RandomNumberGenerator.new()
var props: PropStream
var lights: Array = []
var taken: Array[Rect2] = []   # floor (x, z in the school) under every solid thing, so that fill() finds the empty places


func _init(kit: LandmarkKit, p: RefCounted, room_id: String, ps: PropStream) -> void:
	k = kit
	plan = p
	id = room_id
	props = ps
	room = p.rooms[room_id]
	m = CasinoRoomMesh.new()
	var q: Array = room.rect
	x0 = q[0] + T
	z0 = q[1] + T
	x1 = q[2] - T
	z1 = q[3] - T
	w = x1 - x0
	l = z1 - z0
	fy = p.floor_of(room_id)
	ceil_y = p.top_of(room_id) - fy - float(room.get("drop", 0.45))
	rng.seed = hash(room_id) + 218


func rx(x: float) -> float: return x0 + x if x >= 0.0 else x1 + x
func rz(z: float) -> float: return z0 + z if z >= 0.0 else z1 + z


# The pen on the floor at (x, z) from the room's north-west corner (negative = from the other end), turned by yaw (its front = +z).
func at(x: float, z: float, yaw := 0.0, y := 0.0) -> void:
	m.frame = Transform3D(Basis(Vector3.UP, yaw), Vector3(rx(x), fy + y, rz(z)))
	m.col = Color.WHITE


func world() -> void:
	m.frame = Transform3D.IDENTITY
	m.col = Color.WHITE


func wall_len(side: String) -> float:
	return w if side in ["n", "s"] else l


func wall_xf(side: String) -> Transform3D:
	match side:
		"n": return Transform3D(Basis.IDENTITY, Vector3(x0, fy, z0))
		"s": return Transform3D(Basis(Vector3.UP, PI), Vector3(x1, fy, z1))
		"e": return Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x1, fy, z0))
	return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x0, fy, z1))


# The pen on a wall: u metres from its left end (seen from inside; negative = from the right end), v up.
func on(side: String, u: float, v := 0.0) -> void:
	m.frame = wall_xf(side) * Transform3D(Basis.IDENTITY, Vector3(u if u >= 0.0 else wall_len(side) + u, v, 0))
	m.col = Color.WHITE


# School coordinate along a wall -> u.
func to_u(side: String, c: float) -> float:
	match side:
		"n": return c - x0
		"s": return x1 - c
		"e": return c - z0
	return z1 - c


# Holes of a wall as Rect2 (u, v): doors, windows. kinds: "all" | "doors".
func holes(side: String, what := "all") -> Array[Rect2]:
	var out: Array[Rect2] = []
	var line: Array = plan.line(id, side)
	for lv: String in ["G", "U"]:
		if not plan.has(id, lv):
			continue
		var y := (0.0 if lv == "G" else 4.2) if room.level == "GU" else 0.0
		for o: Array in plan.holes(line, lv):
			var v0 := y
			if str(o[6]) in ["counter", "booth_window"]:
				v0 = y + 1.05
			out.append(Rect2(to_u(side, o[2]) - float(o[3]) * 0.5, v0, o[3], float(o[4]) + y - (v0 if v0 > y else y)))
	if what == "all":
		for a: Array in plan.windows(id, side):
			out.append(Rect2(to_u(side, a[0]) - float(a[1]) * 0.5, float(a[2]) - fy, a[1], float(a[3]) - float(a[2])))
	return out


# Is the wall free of doors and windows here?
func bare(side: String, u0: float, u1: float, v0 := 0.0, v1 := 2.4) -> bool:
	if u0 < 0.05 or u1 > wall_len(side) - 0.05:
		return false
	for h: Rect2 in holes(side):
		if h.position.x < u1 + 0.12 and h.end.x > u0 - 0.12 and h.position.y < v1 and h.end.y > v0:
			return false
	return true


# Is a floor spot clear of every doorway (so nothing ever stands in one)?
func clear(x: float, z: float, rad := 0.6) -> bool:
	for s: String in ["n", "s", "w", "e"]:
		for h: Rect2 in holes(s, "doors"):
			if h.position.y > 1.0:
				continue
			var p := wall_xf(s) * Vector3(h.get_center().x, 0, 0)
			var d := Vector2(rx(x) - p.x, rz(z) - p.z)
			if absf(d.x) < (h.size.x * 0.5 if s in ["n", "s"] else 1.5) + rad and absf(d.y) < (1.5 if s in ["n", "s"] else h.size.x * 0.5) + rad:
				return false
	return true


func color(r: float, g: float, b: float) -> void:
	m.col = Color(r, g, b)


# An invisible solid box in the pen's frame.
func solid(lo: Vector3, hi: Vector3) -> void:
	var keep := k.frame
	k.frame = m.frame
	_take(m.frame, lo, hi)
	k.block(lo, hi, "", true)
	k.frame = keep


# A ready model (data/art/prop_catalog.json) at the pen + p.
func model(mid: String, p := Vector3.ZERO, yaw := 0.0, sc := 1.0, hard := true, vis := 30.0) -> void:
	var c: Dictionary = DataLoader.load_json("res://data/art/prop_catalog.json").models.get(mid, {})
	if c.is_empty():
		push_warning("khs: no prop " + mid)
		return
	var b := m.frame.basis * Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc)
	var o: Array = c.centre
	props.add(str(c.path), Transform3D(b.scaled(Vector3.ONE * float(c.get("base", 1.0))), m.frame * p - b * Vector3(o[0], o[1], o[2])), false, vis)
	if hard:
		var keep := k.frame
		k.frame = m.frame * Transform3D(Basis(Vector3.UP, yaw), p)
		var s: Array = c.size
		_take(k.frame, Vector3(-s[0], 0, -s[2]) * 0.5 * sc, Vector3(s[0], 0, s[2]) * 0.5 * sc)
		k.block(Vector3(-s[0], 0, -s[2]) * 0.5 * sc, Vector3(s[0] * 0.5, s[1], s[2] * 0.5) * sc, "", true)
		k.frame = keep


func _take(f: Transform3D, lo: Vector3, hi: Vector3) -> void:
	var r := Rect2()
	for i in 4:
		var p := f * Vector3(lo.x if i & 1 else hi.x, 0, lo.z if i & 2 else hi.z)
		r = Rect2(p.x, p.z, 0, 0) if i == 0 else r.expand(Vector2(p.x, p.z))
	taken.append(r)


# An empty spot on the floor, r metres from everything solid and every door; near = only within that distance of a wall. Vector2.INF if there is none.
func spot(r: float, near := 99.0) -> Vector2:
	for t in 40:
		var x := rf(0.35, w - 0.35)
		var z := rf(0.35, l - 0.35)
		if minf(minf(x, w - x), minf(z, l - z)) > near or not clear(x, z, r * 0.6):
			continue
		var p := Rect2(x0 + x - r, z0 + z - r, r * 2.0, r * 2.0)
		if taken.all(func(q: Rect2) -> bool: return not q.intersects(p)):
			return Vector2(x, z)
	return Vector2.INF


# A lamp at the pen + p. shadow lamps are picked by the game (InteriorLook), not here.
func light(p: Vector3, c: Color, energy: float, reach: float) -> void:
	lights.append([m.frame * p, c, energy, reach])


func pick(a: Array) -> Variant: return a[rng.randi_range(0, a.size() - 1)]
func rf(a: float, b: float) -> float: return rng.randf_range(a, b)
func chance(p: float) -> bool: return rng.randf() < p


# Cell i of an atlas with cols x rows cells.
static func cell(i: int, cols: int, rows: int) -> Rect2:
	return Rect2(float(i % cols) / cols + 0.001, float(i / cols) / rows + 0.001, 1.0 / cols - 0.002, 1.0 / rows - 0.002)
