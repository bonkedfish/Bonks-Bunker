# KhsGym - the gym of Kearney High = Hunter Conner's arena (D-218): build(kit, school data, rng) is called by kearney_high.gd and fills the
# box x -97..-51, z 40..122 (the school builds slab, outer walls, roof and doors). Here: the shell seen from inside (maple floor with a worn
# court, block walls, blacked-out windows, trusses, lamps) and the things that take part in the fight (GymCover_*, GymBoard, GymBreaker,
# GymLight_*, GymLamps - scripts/ai/bosses finds them by name). Stand: khs_gym/stand.gd, everything of Hunter's: khs_gym/hunter_things.gd.
# One idea: he runs detention for the whole county in here - twenty-five desks, twenty-two of them taken.
# Data: data/landmarks/khs_gym.json (also read by the fight). Tool only. Depends on: LandmarkKit, SignMaker, scenes/gym_*.tscn.
class_name KhsGym
extends RefCounted

const DATA := "res://data/landmarks/khs_gym.json"
const Stand := preload("res://tools/landmarks/khs_gym/stand.gd")
const Things := preload("res://tools/landmarks/khs_gym/hunter_things.gd")
const EPS := 0.012


static func build(k: LandmarkKit, _d: Dictionary, rng: RandomNumberGenerator) -> void:
	var g := DataLoader.load_json(DATA)
	k._defs.merge(g.materials, true)
	_floor(k, g)
	_walls(k, g)
	_roof(k, g)
	_lamps(k, g)
	_hoops(k, g)
	_east_stacks(k, g)
	Stand.build(k, g, rng)
	Things.build(k, g, rng)
	_fight_nodes(k, g)
	_signs(k, g)


# --- floor ------------------------------------------------------------------------------------------------------------

static func _floor(k: LandmarkKit, g: Dictionary) -> void:
	var r: Array = g.room
	var y := float(g.floor_y)
	k.block(Vector3(r[0], y - 0.05, r[1]), Vector3(r[2], y + EPS, r[3]), "gym_maple", false)
	var c: Array = g.court
	var x0 := float(c[0])
	var z0 := float(c[1])
	var x1 := float(c[2])
	var z1 := float(c[3])
	var mid := Vector2(g.centre[0], g.centre[1])
	var a := y + EPS + 0.004  # paint
	var b := a + 0.004        # paint on paint
	_frame(k, x0 - 1.3, z0 - 1.3, x1 + 1.3, z1 + 1.3, 1.3, a, "gym_blue_floor")
	_frame(k, x0, z0, x1, z1, 0.07, b, "gym_line")
	_flat(k, x0, mid.y - 0.035, x1, mid.y + 0.035, b, "gym_line")
	_ring(k, mid, 0.0, 3.2, a, "gym_blue_floor")
	_ring(k, mid, 3.2, 3.7, b, "gym_gold")
	_ring(k, mid, 3.55, 3.62, b + 0.003, "gym_line")
	for s: float in [-1.0, 1.0]:  # both ends: key, free throw circle, three-point arc
		var end := z0 if s < 0.0 else z1
		var line := end - s * 5.8
		_flat(k, mid.x - 1.9, minf(end, line), mid.x + 1.9, maxf(end, line), a, "gym_blue_floor")
		for x: float in [-1.9, 1.9]:
			_flat(k, mid.x + x - 0.035, minf(end, line), mid.x + x + 0.035, maxf(end, line), b, "gym_line")
		_flat(k, mid.x - 1.9, line - 0.035, mid.x + 1.9, line + 0.035, b, "gym_line")
		_ring(k, Vector2(mid.x, line), 1.77, 1.84, b, "gym_line")
		_ring(k, Vector2(mid.x, end - s * 1.6), 6.7, 6.77, b, "gym_line", 0.0 if s > 0.0 else PI, PI)
		for i in 4:
			for x: float in [-2.15, 2.15]:
				_flat(k, mid.x + x - 0.12, end - s * (2.0 + i * 0.9) - 0.04, mid.x + x + 0.12, end - s * (2.0 + i * 0.9) + 0.04, b, "gym_line")
	for x: float in [x0 + 5.0, x1 - 5.0]:  # volleyball court across, in gold
		_flat(k, x - 0.025, mid.y - 9.0, x + 0.025, mid.y + 9.0, b + 0.001, "gym_gold")


static func _flat(k: LandmarkKit, x0: float, z0: float, x1: float, z1: float, y: float, mat: String) -> void:
	k.quad(Vector3(x0, y, z0), Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), mat)


static func _frame(k: LandmarkKit, x0: float, z0: float, x1: float, z1: float, w: float, y: float, mat: String) -> void:
	_flat(k, x0, z0, x1, z0 + w, y, mat)
	_flat(k, x0, z1 - w, x1, z1, y, mat)
	_flat(k, x0, z0 + w, x0 + w, z1 - w, y, mat)
	_flat(k, x1 - w, z0 + w, x1, z1 - w, y, mat)


# r0 > 0: a ring; half turn: from a0 over `sweep` radians (angle 0 = +x, grows toward -z).
static func _ring(k: LandmarkKit, c: Vector2, r0: float, r1: float, y: float, mat: String, a0 := 0.0, sweep := TAU) -> void:
	var n := maxi(int(r1 * 10.0 * sweep / TAU), 20)
	for i in n:
		var p := Vector2.from_angle(-(a0 + sweep * i / n))
		var q := Vector2.from_angle(-(a0 + sweep * (i + 1) / n))
		var o := Vector3(c.x, y, c.y)
		k.quad(o + Vector3(p.x, 0, p.y) * r0, o + Vector3(p.x, 0, p.y) * r1, o + Vector3(q.x, 0, q.y) * r1, o + Vector3(q.x, 0, q.y) * r0, mat)


# --- walls ------------------------------------------------------------------------------------------------------------

# holes: [along0, y0, along1, y1]
static func _walls(k: LandmarkKit, g: Dictionary) -> void:
	var r: Array = g.room
	var d: Dictionary = g.doors
	var w: Dictionary = g.windows
	var east: Array = []
	for z: float in d.hall_z:
		east.append([z - float(d.hall_w) * 0.5, 0.0, z + float(d.hall_w) * 0.5, float(d.hall_h) + float(g.floor_y)])
	var west: Array = [[float(d.out_z) - float(d.out_w) * 0.5, 0.0, float(d.out_z) + float(d.out_w) * 0.5, float(d.out_h) + float(g.floor_y)]]
	for z: float in w.z:
		west.append([z - float(w.w) * 0.5, float(w.y0), z + float(w.w) * 0.5, float(w.y1)])
	_wall(k, g, float(r[2]), true, -1.0, float(r[1]), float(r[3]), east)
	_wall(k, g, float(r[0]), true, 1.0, float(r[1]), float(r[3]), west)
	_wall(k, g, float(r[1]), false, 1.0, float(r[0]), float(r[2]), [])
	_wall(k, g, float(r[3]), false, -1.0, float(r[0]), float(r[2]), [])
	for h: Array in east + [west[0]]:  # door frames
		var x := float(r[2]) - 0.05 if h in east else float(r[0]) + 0.05
		for z: float in [float(h[0]) - 0.06, float(h[2]) + 0.06]:
			k.block(Vector3(x - 0.07, 0.12, z - 0.06), Vector3(x + 0.07, float(h[3]) + 0.12, z + 0.06), "gym_steel_blue", false)
		k.block(Vector3(x - 0.07, float(h[3]), float(h[0])), Vector3(x + 0.07, float(h[3]) + 0.12, float(h[2])), "gym_steel_blue", false)
	for i in (w.z as Array).size():
		_window(k, g, float(r[0]), float(w.z[i]), int(w.z[i]) in (w.scraped as Array).map(func(v: float) -> int: return int(v)))
	# wall pads behind both baskets, buttoned to the wall, one gone
	var mid := float(g.centre[0])
	for s: float in [-1.0, 1.0]:
		var z := float(r[1]) + 0.05 if s < 0.0 else float(r[3]) - 0.05
		for i in 14:
			if (s > 0.0 and i == 9) or (s < 0.0 and (i < 9)):
				continue
			var x := mid - 9.1 + i * 1.3
			k.block(Vector3(x + 0.03, 0.2, z - 0.05), Vector3(x + 1.27, 2.1, z + 0.05), "gym_pad" if i % 4 else "gym_pad_gold", false)


# One inside face: blue below 2.3 m, a gold stripe, cream above, a pilaster every 8 m, a rubber skirting.
static func _wall(k: LandmarkKit, g: Dictionary, at: float, along_z: bool, into: float, a0: float, a1: float, holes: Array) -> void:
	for band: Array in [[0.0, 0.24, "gym_rubber", 0.03], [0.24, 2.3, "gym_block_blue", 0.02], [2.3, 2.45, "gym_stripe", 0.028], [2.45, float(g.roof_y), "gym_block", 0.02]]:
		for q: Array in _cut([a0, band[0], a1, band[1]], holes):
			var lo := Vector3(at, q[1], q[0]) if along_z else Vector3(q[0], q[1], at)
			var hi := Vector3(at + into * float(band[3]), q[3], q[2]) if along_z else Vector3(q[2], q[3], at + into * float(band[3]))
			k.block(lo.min(hi), lo.max(hi), band[2], false)
	var p := a0 + 5.0
	while p < a1 - 2.0:
		var free := along_z and not (into < 0.0 and p > 70.0 and p < 95.0)  # not through the lettering
		for h: Array in holes:
			free = free and (p < float(h[0]) - 0.4 or p > float(h[2]) + 0.4)
		if free:
			var c := Vector3(at + into * 0.1, 0.0, p) if along_z else Vector3(p, 0.0, at + into * 0.1)
			var half := Vector3(0.1, 0.0, 0.22) if along_z else Vector3(0.22, 0.0, 0.1)
			k.block(c - half + Vector3(0, 0.12, 0), c + half + Vector3(0, 2.3, 0), "gym_block_blue", false)
			k.block(c - half + Vector3(0, 2.3, 0), c + half + Vector3(0, float(g.roof_y), 0), "gym_block", false)
		p += 8.0


static func _cut(rect: Array, holes: Array) -> Array:
	var out: Array = [rect]
	for h: Array in holes:
		var next: Array = []
		for q: Array in out:
			if h[0] >= q[2] or h[2] <= q[0] or h[1] >= q[3] or h[3] <= q[1]:
				next.append(q)
				continue
			if h[0] > q[0]:
				next.append([q[0], q[1], h[0], q[3]])
			if h[2] < q[2]:
				next.append([h[2], q[1], q[2], q[3]])
			var x0: float = maxf(q[0], h[0])
			var x1: float = minf(q[2], h[2])
			if h[1] > q[1]:
				next.append([x0, q[1], x1, h[1]])
			if h[3] < q[3]:
				next.append([x0, h[3], x1, q[3]])
		out = next
	return out


# Hunter painted the windows black. On some the paint has been scratched off again, from inside.
static func _window(k: LandmarkKit, g: Dictionary, x: float, z: float, scraped: bool) -> void:
	var w: Dictionary = g.windows
	var half := float(w.w) * 0.5
	var y0 := float(w.y0)
	var y1 := float(w.y1)
	for i in 4:
		var zz := z - half + i * float(w.w) / 3.0
		k.block(Vector3(x - 0.1, y0, zz - 0.03), Vector3(x + 0.05, y1, zz + 0.03), "gym_steel", false)
	for y: float in [y0, (y0 + y1) * 0.5, y1]:
		k.block(Vector3(x - 0.1, y - 0.035, z - half), Vector3(x + 0.07, y + 0.035, z + half), "gym_steel", false)
	for i in 3:
		for j in 2:
			var a := z - half + i * float(w.w) / 3.0
			var b := a + float(w.w) / 3.0
			var c := y0 + j * (y1 - y0) * 0.5
			var e := c + (y1 - y0) * 0.5
			if not scraped or (i + j) % 2 == 0:
				k.block(Vector3(x - 0.05, c, a), Vector3(x - 0.035, e, b), "gym_blackout", false)
			else:  # slits where somebody's fingernails were
				for s in 5:
					var t := c + (e - c) * s / 5.0
					k.block(Vector3(x - 0.05, t + (0.05 if s % 2 else 0.12), a), Vector3(x - 0.035, t + (e - c) / 5.0, b), "gym_blackout", false)


# --- roof -------------------------------------------------------------------------------------------------------------

static func _roof(k: LandmarkKit, g: Dictionary) -> void:
	var r: Array = g.room
	var top := float(g.roof_y)
	var x0 := float(r[0])
	var x1 := float(r[2])
	k.block(Vector3(x0, top - 0.03, r[1]), Vector3(x1, top - 0.01, r[3]), "gym_deck", false)
	var rib := x0 + 0.6
	while rib < x1:  # the deck's ribs run along the hall
		k.block(Vector3(rib - 0.06, top - 0.1, r[1]), Vector3(rib + 0.06, top - 0.03, r[3]), "gym_deck", false)
		rib += 1.55
	var z := float(r[1]) + 5.0
	while z < float(r[3]) - 2.0:  # trusses across, on the pilasters
		for y: float in [8.75, 9.95]:
			k.block(Vector3(x0, y - 0.07, z - 0.09), Vector3(x1, y + 0.07, z + 0.09), "gym_steel", false)
		var n := 18
		for i in n:
			var a := x0 + (x1 - x0) * i / n
			var b := x0 + (x1 - x0) * (i + 1) / n
			_bar(k, Vector3(a, 8.8 if i % 2 else 9.9, z), Vector3(b, 9.9 if i % 2 else 8.8, z), 0.07, "gym_steel")
		z += 8.0
	# a round duct down the east side, hung on straps, one length down at the end
	k_tube(k, Vector3(-56.5, 9.0, float(r[1])), Vector3(-56.5, 9.0, 104.0), 0.42, "gym_galv", 14)
	k_tube(k, Vector3(-56.5, 9.0, 104.3), Vector3(-56.1, 7.6, 108.8), 0.42, "gym_galv", 14)
	for i in 8:
		k.block(Vector3(-56.95, 8.54, 44.0 + i * 8.0), Vector3(-56.05, 8.6, 44.06 + i * 8.0), "gym_steel", false)


static func _bar(k: LandmarkKit, a: Vector3, b: Vector3, w: float, mat: String) -> void:
	k.box_xf(Transform3D(Basis.looking_at(b - a, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT), (a + b) * 0.5),
		Vector3(w, w, a.distance_to(b)), mat, false)


static func k_tube(k: LandmarkKit, a: Vector3, b: Vector3, rad: float, mat: String, sides := 8) -> void:
	var up := (b - a).normalized()
	var side := up.cross(Vector3.UP if absf(up.y) < 0.9 else Vector3.RIGHT).normalized()
	var other := side.cross(up)
	for i in sides:
		var p := (side * cos(TAU * i / sides) + other * sin(TAU * i / sides)) * rad
		var q := (side * cos(TAU * (i + 1) / sides) + other * sin(TAU * (i + 1) / sides)) * rad
		k.quad(a + p, b + p, b + q, a + q, mat)


static func _lamps(k: LandmarkKit, g: Dictionary) -> void:
	var l: Dictionary = g.lamps
	var glass := GymLook.Parts.new()
	var hot := GymLook.glow(Color(1.0, 0.86, 0.62), 2.4)
	var i := 0
	for z: float in l.z:
		for x: float in l.x:
			var y := float(l.y)
			var dead := i in (l.dead as Array).map(func(v: float) -> int: return int(v))
			var tilt := Vector3(0.35, -0.5, 0.1) if i == 9 else Vector3.ZERO  # hangs by one hook
			var c := Vector3(x, y, z) + tilt
			k_tube(k, c + Vector3(0, 0.55, 0), Vector3(x, 8.75, z), 0.012, "gym_steel", 4)
			k.cylinder(c + Vector3(0, 0.28, 0), 0.15, 0.3, "gym_galv", 10)
			for s in 16:  # the shade: a bell
				var a := TAU * s / 16
				var b := TAU * (s + 1) / 16
				var pa := Vector3(cos(a), 0, sin(a))
				var pb := Vector3(cos(b), 0, sin(b))
				k.quad(c + pa * 0.16 + Vector3(0, 0.3, 0), c + pa * 0.42, c + pb * 0.42, c + pb * 0.16 + Vector3(0, 0.3, 0), "gym_galv")
			if not dead:
				glass.tube(c + Vector3(0, 0.02, 0), c + Vector3(0, 0.05, 0), 0.37, hot, 16)
			i += 1
	var mi := MeshInstance3D.new()
	mi.name = "GymLamps"
	mi.mesh = glass.mesh()
	mi.material_override = hot
	mi.set_meta("energy", 2.4)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.root.add_child(mi)
	i = 0
	for d: Dictionary in l.lights:
		var o := OmniLight3D.new()
		o.name = "GymLight_%d" % i
		o.position = Vector3(d.at[0], d.at[1], d.at[2])
		o.light_color = Color(d.color[0], d.color[1], d.color[2])
		o.light_energy = float(d.energy)
		o.omni_range = float(d.range)
		o.omni_attenuation = 0.9
		o.shadow_enabled = false
		o.set_meta("role", str(d.get("role", "main")))
		o.set_meta("own_light", true)
		o.visible = str(d.get("role", "main")) == "main"
		o.distance_fade_enabled = true
		o.distance_fade_begin = 70.0
		o.distance_fade_length = 15.0
		k.root.add_child(o)
		i += 1


# --- baskets and folded stands ----------------------------------------------------------------------------------------

static func _hoops(k: LandmarkKit, g: Dictionary) -> void:
	var x := float(g.centre[0])
	for s: float in [-1.0, 1.0]:
		var z: float = float(g.court[1]) + 1.2 if s < 0.0 else float(g.court[3]) - 1.2
		var y := float(g.floor_y)
		for dx: float in [-0.55, 0.55]:  # folding frame from the truss
			_bar(k, Vector3(x + dx, y + 3.6, z + s * 0.1), Vector3(x + dx * 1.6, 8.75, z + s * 3.6), 0.09, "gym_steel_blue")
			_bar(k, Vector3(x + dx, y + 3.9, z + s * 0.1), Vector3(x + dx * 1.6, 8.75, z + s * 0.6), 0.07, "gym_steel_blue")
		_bar(k, Vector3(x - 0.7, y + 5.6, z + s * 1.35), Vector3(x + 0.7, y + 5.6, z + s * 1.35), 0.06, "gym_steel_blue")
		if s < 0.0:
			k.block(Vector3(x - 0.9, y + 2.9, z - 0.02), Vector3(x + 0.9, y + 3.95, z + 0.02), "gym_glass", false)
		else:  # shattered: teeth of glass left in the frame
			for i in 9:
				var a := x - 0.88 + i * 0.196
				k.tri(Vector3(a, y + 2.92, z), Vector3(a + 0.196, y + 2.92, z), Vector3(a + 0.07, y + 3.05 + 0.3 * absf(sin(i * 2.3)), z), "gym_glass")
		for e: Array in [[-0.93, 2.87, 0.93, 2.93], [-0.93, 3.93, 0.93, 3.99], [-0.93, 2.87, -0.87, 3.99], [0.87, 2.87, 0.93, 3.99]]:
			k.block(Vector3(x + e[0], y + e[1], z - 0.035), Vector3(x + e[2], y + e[3], z + 0.035), "gym_galv", false)
		_frame_up(k, Vector3(x, y + 3.28, z - s * 0.03), 0.6, 0.45, "gym_line")
		var rim := Vector3(x, y + 3.05, z - s * 0.42)
		for i in 18:
			var a := TAU * i / 18
			var b := TAU * (i + 1) / 18
			k_tube(k, rim + Vector3(cos(a), 0, sin(a)) * 0.23, rim + Vector3(cos(b), 0, sin(b)) * 0.23, 0.012, "gym_rim", 5)
			if i % 2 == 0 and (s < 0.0 or i > 8):  # the net, half of it gone at the south end
				for step in 3:
					var r0 := 0.23 - step * 0.03
					k_tube(k, rim + Vector3(cos(a + step * 0.17) * r0, -step * 0.14, sin(a + step * 0.17) * r0),
						rim + Vector3(cos(a + (step + 1) * 0.17) * (r0 - 0.03), -(step + 1) * 0.14, sin(a + (step + 1) * 0.17) * (r0 - 0.03)), 0.006, "gym_cloth_white", 4)
		k.block(rim + Vector3(-0.06, -0.05, 0.2 if s > 0.0 else -0.4), rim + Vector3(0.06, 0.03, 0.4 if s > 0.0 else -0.2), "gym_rim", false)


static func _frame_up(k: LandmarkKit, c: Vector3, w: float, h: float, mat: String) -> void:
	for e: Array in [[-0.5, -0.5, 0.5, -0.5], [-0.5, 0.5, 0.5, 0.5], [-0.5, -0.5, -0.5, 0.5], [0.5, -0.5, 0.5, 0.5]]:
		var a := c + Vector3(float(e[0]) * w, float(e[1]) * h, 0)
		var b := c + Vector3(float(e[2]) * w, float(e[3]) * h, 0)
		k.block(a.min(b) - Vector3(0.025, 0.025, 0.004), a.max(b) + Vector3(0.025, 0.025, 0.004), mat, false)


# The other stand, pushed together against the east wall: a cliff of bench fronts, either side of the breaker.
static func _east_stacks(k: LandmarkKit, g: Dictionary) -> void:
	for s: Array in g.solids.slice(0, 2):
		var x0 := float(s[0])
		var x1 := float(s[2])
		var z0 := float(s[1])
		var z1 := float(s[3])
		k.block(Vector3(x0, 0.12, z0), Vector3(x1, 3.3, z1), "", true)
		for i in 8:
			var y := 0.18 + i * 0.385
			var x := x0 + i * 0.045
			k.block(Vector3(x, y, z0), Vector3(x + 0.05, y + 0.3, z1), "gym_bench", false)
			k.block(Vector3(x + 0.05, y - 0.05, z0 + 0.03), Vector3(x1, y + 0.36, z1 - 0.03), "gym_rubber", false)
			k.block(Vector3(x - 0.03, y + 0.29, z0), Vector3(x + 0.3, y + 0.33, z1), "gym_bench", false)
		for z: float in [z0 - 0.02, z1 - 0.02]:
			k.block(Vector3(x0 + 0.02, 0.12, z), Vector3(x1, 3.25, z + 0.04), "gym_steel_blue", false)


# --- the fight's own things and signs ---------------------------------------------------------------------------------

static func _fight_nodes(k: LandmarkKit, g: Dictionary) -> void:
	var y := float(g.floor_y)
	var i := 0
	for c: Dictionary in g.covers:
		k.place(preload("res://scenes/gym_cover.tscn"), Transform3D(Basis(Vector3.UP, deg_to_rad(float(c.yaw))), Vector3(c.at[0], y, c.at[1])),
			{"index": i, "kind": str(c.kind)}, "GymCover_%d" % i)
		i += 1
	k.place(preload("res://scenes/gym_board.tscn"), Transform3D(Basis(), Vector3(g.centre[0], y, g.centre[1])), {}, "GymBoard")
	var b: Dictionary = g.breaker
	k.place(preload("res://scenes/gym_breaker.tscn"), Transform3D(Basis(Vector3.UP, deg_to_rad(float(b.yaw_deg))), Vector3(b.at[0] - 0.02, b.at[1], b.at[2])), {}, "GymBreaker")
	for s: Array in g.speakers:
		var c := Vector3(s[0], s[1], s[2])
		k.box(c, Vector3(0.34, 0.5, 0.42), "gym_steel", 0.0, false)
		k.box(c + Vector3(0.18 if c.x < -70.0 else -0.18, 0, 0), Vector3(0.02, 0.4, 0.34), "gym_rubber", 0.0, false)


static func _signs(k: LandmarkKit, g: Dictionary) -> void:
	var e := float(g.room[2]) - 0.1
	var w := float(g.room[0]) + 0.12
	var n := float(g.room[1]) + 0.12
	var s := float(g.room[3]) - 0.12
	# lit exit signs: on their own battery, the only light that never goes out
	var glow := GymLook.Parts.new()
	var red := GymLook.glow(Color(1.0, 0.05, 0.03), 1.3)
	var n_exit := 0
	for p: Array in [[e - 0.05, 60.0, -90.0], [e - 0.05, 105.0, -90.0], [w + 0.05, 116.0, 90.0]]:
		glow.box(Vector3(p[0], 3.75, p[1]), Vector3(0.06, 0.34, 0.95), red)
		var l := Label3D.new()
		l.name = "GymExit_%d" % n_exit
		l.text = "EXIT"
		l.font = SignMaker.font("overpass")
		l.font_size = 60
		l.pixel_size = 0.005
		l.outline_size = 0
		l.double_sided = false
		l.modulate = Color(1.0, 0.86, 0.78)
		l.position = Vector3(float(p[0]) + signf(float(p[2])) * 0.036, 3.74, p[1])
		l.rotation.y = deg_to_rad(p[2])
		k.root.add_child(l)
		n_exit += 1
	var mi := MeshInstance3D.new()
	mi.name = "GymExitSigns"
	mi.mesh = glow.mesh()
	k.root.add_child(mi)
	var list := [
		{"text": "HOME OF THE BEARCATS", "pos": [e, 5.4, 82.5], "yaw_deg": -90, "size": 190, "color": [0.09, 0.14, 0.34], "style": "field_paint"},
		{"text": "DETENTION", "sub": "SIT.  STAY.  BE COUNTED.", "pos": [-74.5, 5.3, s], "yaw_deg": 180, "size": 230, "color": [0.62, 0.07, 0.05], "style": "field_paint"},
		{"text": "QUOTA", "pos": [-84.5, 6.6, n], "yaw_deg": 0, "size": 210, "color": [0.72, 0.09, 0.06], "style": "spray"},
		{"text": "IIII  IIII  IIII  IIII  II", "pos": [-84.5, 5.0, n], "yaw_deg": 0, "size": 150, "color": [0.72, 0.09, 0.06], "style": "spray"},
		{"text": "3 SHORT", "pos": [-77.4, 3.7, n], "yaw_deg": 0, "size": 80, "color": [0.72, 0.09, 0.06], "style": "spray"},
		{"text": "NO RUNNING", "sub": "SHOES MUST BE RETURNED", "pos": [e, 3.0, 60.0], "yaw_deg": -90, "size": 42, "color": [0.85, 0.8, 0.7], "style": "plaque_small"},
		{"text": "NO RUNNING", "sub": "THIS MEANS YOU, DARLENE", "pos": [e, 3.0, 105.0], "yaw_deg": -90, "size": 42, "color": [0.85, 0.8, 0.7], "style": "plaque_small"},
		{"text": "ALARM WILL NOT SOUND", "pos": [w, 3.1, 116.0], "yaw_deg": 90, "size": 34, "color": [0.9, 0.3, 0.2], "style": "plaque_small"}]
	var i := 0
	for d: Dictionary in list:
		d["mount"] = "free"
		SignMaker.make(k.root, d, "GymSign_%d" % i, "institution")
		i += 1
	# banners under the trusses, over the folded stand
	i = 0
	for b: Array in [["STATE\nWRESTLING\n1994", "gym_cloth_blue", 0.02], ["STATE\nTRACK\n2003", "gym_cloth", -0.03], ["SECOND PLACE\n2011\nWE KNOW", "gym_cloth_blue", 0.05],
			["PERFECT\nATTENDANCE\nH. CONNER", "gym_cloth_white", 0.0], ["CHESS\nREGIONALS\n2016", "gym_cloth", 0.02], ["END OF\nTHE WORLD\n2ND PERIOD", "gym_cloth_blue", -0.12]]:
		var z := 55.0 + i * 10.4
		var c := Vector3(-53.6, 7.1, z)
		var roll := Basis(Vector3.RIGHT, float(b[2]))
		k.box_xf(Transform3D(roll, c), Vector3(0.03, 2.2, 1.7), str(b[1]), false)
		k_tube(k, c + roll * Vector3(0, 1.1, -0.95), c + roll * Vector3(0, 1.1, 0.95), 0.025, "gym_steel", 6)
		for dz: float in [-0.9, 0.9]:
			k_tube(k, c + roll * Vector3(0, 1.1, dz), Vector3(c.x, 9.0, z + dz), 0.008, "gym_steel", 4)
		SignMaker.make(k.root, {"text": b[0], "pos": [c.x - 0.02, c.y, z], "yaw_deg": -90, "size": 34, "mount": "free", "style": "field_paint",
			"color": [0.12, 0.14, 0.3] if str(b[1]) == "gym_cloth_white" else [0.85, 0.68, 0.25]}, "GymBanner_%d" % i, "institution")
		i += 1
