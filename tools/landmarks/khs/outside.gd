# KhsOutside - D-218 what stands in front of and on the school: the entrance portico with its lettering and lamps, flagpole, notice sign, benches, bicycle
# rack, a school bus that nearly made it, the planetarium's copper dome. Drawn into KhsShell's outside meshes. Depends on: KhsShell, KhsProps, KhsStairs.
extends RefCounted

const P := preload("res://tools/landmarks/khs/khs_props.gd")
const BRICK := Color(0.80, 0.62, 0.53)
const STONE := Color(0.74, 0.70, 0.60)


# A pen for the props library that draws into an outside mesh (it only needs m, k, props and random numbers).
class Pen extends RefCounted:
	var m: CasinoRoomMesh
	var k: LandmarkKit
	var props: PropStream
	var rng := RandomNumberGenerator.new()
	func rf(a: float, b: float) -> float: return rng.randf_range(a, b)
	func chance(p: float) -> bool: return rng.randf() < p
	func pick(a: Array) -> Variant: return a[rng.randi_range(0, a.size() - 1)]
	func cell(i: int, cols: int, rows: int) -> Rect2: return Rect2(float(i % cols) / cols + 0.001, float(i / cols) / rows + 0.001, 1.0 / cols - 0.002, 1.0 / rows - 0.002)
	func at(x: float, z: float, yaw := 0.0, y := 0.0) -> void:
		m.frame = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))
		m.col = Color.WHITE
	func solid(lo: Vector3, hi: Vector3) -> void:
		var keep := k.frame
		k.frame = m.frame
		k.block(lo, hi, "", true)
		k.frame = keep
	func model(mid: String, p := Vector3.ZERO, yaw := 0.0, sc := 1.0) -> void:
		var c: Dictionary = DataLoader.load_json("res://data/art/prop_catalog.json").models.get(mid, {})
		if c.is_empty():
			return
		var b := m.frame.basis * Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc)
		var o: Array = c.centre
		props.add(str(c.path), Transform3D(b.scaled(Vector3.ONE * float(c.get("base", 1.0))), m.frame * p - b * Vector3(o[0], o[1], o[2])), true, 60.0)


static func build(shell: RefCounted, k: LandmarkKit, props: PropStream) -> void:
	var c := Pen.new()
	c.k = k
	c.props = props
	c.rng.seed = 77
	c.m = shell.wing(5.0, -25.0)
	_portico(c, shell, k)
	_grounds(c)
	_bus(c)
	for d: Array in [[120.0, -92.0, Vector3(1, 0, 0), 3.4], [-60.0, -92.0, Vector3(-1, 0, 0), 3.4], [-48.5, 148.0, Vector3(0, 0, 1), 3.4], [-97.0, 116.0, Vector3(-1, 0, 0), 3.4], [-97.0, 145.0, Vector3(-1, 0, 0), 3.4]]:
		shell.door_ramp(d[0], d[1], d[2], d[3])
		c.m = shell.wing(d[0], d[1])
		c.at(d[0], d[1], atan2(d[2].x, d[2].z))
		_exit_door(c, 3.0, 2.62)
	c.m = shell.wing(-63.5, 135.0)  # the dome
	var R := 9.95
	c.at(-63.5, 135.0, 0.0, 8.4)
	c.m.col = BRICK * 0.95
	c.m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(R, 0), Vector2(R, 0.9)]), 48, "brick")
	c.m.col = Color(0.36, 0.35, 0.33)  # the roof between the drum and the square hole in the slab
	for i in 40:
		var o := []
		for t: float in [TAU * i / 40.0, TAU * (i + 1) / 40.0]:
			var v := Vector2(cos(t), sin(t))
			var sq := v * 10.0 / maxf(absf(v.x), absf(v.y))
			o.append([Vector3(v.x * (R - 0.1), 0.02, v.y * (R - 0.1)), Vector3(sq.x, 0.02, sq.y)])
		c.m.quad(o[0][0], o[1][0], o[1][1], o[0][1], "roof")
		c.m.quad(o[0][0], o[0][1], o[1][1], o[1][0], "roof")
	c.m.col = STONE
	c.m.lathe(Vector3(0, 0.9, 0), PackedVector2Array([Vector2(R, 0), Vector2(R + 0.18, 0), Vector2(R + 0.18, 0.2), Vector2(R - 0.1, 0.2)]), 48, "stone")
	var prof := PackedVector2Array()
	for i in 13:
		var t := PI * 0.5 * i / 12.0
		prof.append(Vector2(maxf(cos(t) * (R - 0.1), 0.001), 1.1 + sin(t) * 4.9))
	c.m.col = Color(0.30, 0.46, 0.40)
	c.m.lathe(Vector3.ZERO, prof, 48, "copper")
	for i in 16:
		var a := TAU * i / 16.0
		var rib := PackedVector3Array()
		for q in prof:
			rib.append(Vector3(sin(a) * (q.x + 0.02), q.y + 0.02, cos(a) * (q.x + 0.02)))
		c.m.col = Color(0.26, 0.40, 0.35)
		c.m.tube(rib, 0.05, "metal", 4)
	c.m.cyl(Vector3(0, 5.95, 0), 0.35, 0.4, "metal", 12)
	P.rod(c, Vector3(0, 6.3, 0), Vector3(0, 8.6, 0), 0.03, "metal")
	c.at(0, 0)
	k.block(Vector3(-73.5, 13.6, 125.0), Vector3(-53.5, 14.0, 145.0), "")


static func _exit_door(c: RefCounted, w: float, h: float) -> void:  # pen on the wall line, z = out
	var m: CasinoRoomMesh = c.m
	var Skn := preload("res://tools/landmarks/khs/khs_skin.gd")
	var keep: Transform3D = m.frame
	m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(-w * 0.5, 0.0, 0.15))
	m.col = Color(0.20, 0.27, 0.42)
	Skn.reveal(m, w, h, 0.12, 0.15, "metal")
	Skn.casing(m, w, h, 0.12, 0.1, 0.03, "metal")
	for s: float in [0.0, 1.0]:  # steel leaves standing open against the wall
		m.frame = keep * Transform3D(Basis(Vector3.UP, (0.35 if s == 0.0 else -0.2)), Vector3((s - 0.5) * (w + 0.1), 0.14, 0.22))
		var d := -1.0 if s == 0.0 else 1.0
		m.col = Color(0.20, 0.30, 0.50)
		m.box(Vector3(minf(0, d * 1.42), 0, -0.025), Vector3(maxf(0, d * 1.42), h - 0.2, 0.025), "metal")
		m.col = Color(0.5, 0.5, 0.48)
		m.box(Vector3(minf(d * 0.15, d * 1.3), 0.95, 0.025), Vector3(maxf(d * 0.15, d * 1.3), 1.03, 0.09), "steel")
	m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(0, h + 0.45, 0.15))
	m.col = Color(0.60, 0.58, 0.52)
	m.box(Vector3(-w * 0.5 - 0.4, 0, 0), Vector3(w * 0.5 + 0.4, 0.14, 1.3), "conc")
	m.col = Color(1.0, 0.82, 0.55)
	m.box(Vector3(-0.2, -0.1, 0.3), Vector3(0.2, 0.0, 0.5), "lamp")
	m.frame = keep


static func _portico(c: RefCounted, shell: RefCounted, k: LandmarkKit) -> void:
	var m: CasinoRoomMesh = c.m
	shell.door_ramp(0.0, -25.0, Vector3(1, 0, 0), 12.0)
	# deck, four brick piers, a deep canopy with the lettering above it
	c.at(0, -25.0)
	for z: float in [-5.4, -1.95 - 1.6, 1.95 + 1.6, 5.4]:
		m.col = BRICK
		m.box(Vector3(3.3, -0.7, z - 0.38), Vector3(4.06, 3.5, z + 0.38), "brick", false)
		m.col = STONE
		m.box(Vector3(3.22, -0.7, z - 0.46), Vector3(4.14, 0.35, z + 0.46), "stone")
		m.box(Vector3(3.22, 3.3, z - 0.46), Vector3(4.14, 3.52, z + 0.46), "stone")
		c.solid(Vector3(3.25, -0.7, z - 0.42), Vector3(4.1, 3.5, z + 0.42))
	m.col = Color(0.70, 0.67, 0.58)
	m.box(Vector3(0.1, 3.5, -6.6), Vector3(4.9, 4.0, 6.6), "stone")
	m.col = Color(0.40, 0.39, 0.36)
	m.box(Vector3(0.1, 4.0, -6.7), Vector3(5.0, 4.1, 6.7), "metal")
	m.col = Color(0.42, 0.29, 0.18)
	for i in 22:
		m.box(Vector3(0.2, 3.46, -6.4 + i * 0.6), Vector3(4.8, 3.5, -6.4 + i * 0.6 + 0.5), "wood")
	k.block(Vector3(0.1, 3.5, -31.6), Vector3(4.9, 4.0, -18.4), "")
	for z: float in [-3.6, 0.0, 3.6]:
		m.col = Color(1.0, 0.84, 0.58)
		m.box(Vector3(2.0, 3.42, z - 0.25), Vector3(2.5, 3.46, z + 0.25), "lamp")
	var o := OmniLight3D.new()
	o.name = "Lamp_portico"
	o.position = Vector3(2.4, 3.0, -25.0)
	o.light_color = Color(1.0, 0.82, 0.55)
	o.light_energy = 2.2
	o.omni_range = 9.0
	o.distance_fade_enabled = true
	o.distance_fade_begin = 60.0
	o.distance_fade_length = 15.0
	k.root.add_child(o)
	# the doors: a glazed screen, one pair of leaves off
	c.at(0.0, -25.0, PI * 0.5)
	var keep := m.frame
	m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0.0))
	m.col = Color(0.44, 0.42, 0.36)
	for x: float in [-2.6, 2.55]:
		m.box(Vector3(x, 0, -0.08), Vector3(x + 0.06, 2.8, 0.08), "steel")
	m.box(Vector3(-2.6, 2.4, -0.08), Vector3(2.6, 2.48, 0.08), "steel")
	m.col = Color.WHITE
	m.quad(Vector3(-2.55, 2.48, 0), Vector3(2.55, 2.48, 0), Vector3(2.55, 2.8, 0), Vector3(-2.55, 2.8, 0), "glass")
	for a: Array in [[-2.5, 1.9, 1.0], [2.5, -1.5, -1.0]]:
		m.frame = keep * Transform3D(Basis(Vector3.UP, a[1]), Vector3(a[0], 0.14, 0.0))
		m.col = Color(0.44, 0.42, 0.36)
		var w := 1.2 * float(a[2])
		for q: Array in [[0.0, 0.0, 0.07, 2.3], [1.13, 0.0, 1.2, 2.3], [0.0, 0.0, 1.2, 0.2], [0.0, 2.2, 1.2, 2.3], [0.0, 0.95, 1.2, 1.05]]:
			m.box(Vector3(minf(q[0] * a[2], q[2] * a[2]), q[1], -0.025), Vector3(maxf(q[0] * a[2], q[2] * a[2]), q[3], 0.025), "steel")
		m.quad(Vector3(minf(0, w), 0.2, 0), Vector3(maxf(0, w), 0.2, 0), Vector3(maxf(0, w), 2.2, 0), Vector3(minf(0, w), 2.2, 0), "glass")
	m.frame = keep
	c.at(0.16, -25.0, PI * 0.5, 7.0)
	P.text(c, "EST. 1961", "oswald", 0.34, Color(0.62, 0.58, 0.47), 0.05, "metal")


static func _grounds(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	c.at(0, -25.0, 0.0, -0.02)  # the forecourt
	m.col = Color(0.44, 0.42, 0.37)
	for i in 5:
		for j in 7:
			m.box(Vector3(3.2 + i * 3.6, -0.3, -12.6 + j * 3.6), Vector3(6.74 + i * 3.6, 0.03 + 0.008 * ((i * 3 + j) % 3), -9.06 + j * 3.6), "conc", false)
	c.solid(Vector3(3.2, -0.4, -12.6), Vector3(21.2, 0.035, 12.6))
	c.at(17.0, -34.0)  # flagpole, flag in rags
	m.col = Color(0.62, 0.62, 0.58)
	m.cyl(Vector3(0, 0, 0), 0.5, 0.4, "stone", 14)
	m.tube(PackedVector3Array([Vector3(0, 0.3, 0), Vector3(0.05, 9.5, 0)]), 0.06, "steel", 8)
	c.solid(Vector3(-0.4, 0, -0.4), Vector3(0.4, 6.0, 0.4))
	for i in 6:
		m.col = Color(0.17, 0.26, 0.48) if i < 3 else Color(0.62, 0.48, 0.18)
		var y := 8.2 + (i % 3) * 0.32
		var x := 0.08 + (i / 3) * 0.75
		var dz := 0.12 * sin(i * 2.0)
		for f in 2:
			var a := Vector3(x, y, dz * float(i / 3))
			var b := Vector3(x + 0.75 - 0.2 * (i % 2) * (i / 3), y + 0.05, dz * 2.0 + 0.1)
			if f == 0:
				m.quad(a, b, b + Vector3(0, 0.31, 0), a + Vector3(0, 0.31, 0), "cloth")
			else:
				m.quad(b, a, a + Vector3(0, 0.31, 0), b + Vector3(0, 0.31, 0), "cloth")
	c.at(17.5, -13.0, PI * 0.5 + 0.12)  # the letter board
	m.col = BRICK
	m.box(Vector3(-2.3, -0.3, -0.35), Vector3(2.3, 0.8, 0.35), "brick")
	m.col = STONE
	m.box(Vector3(-2.4, 0.8, -0.42), Vector3(2.4, 0.92, 0.42), "stone")
	m.col = Color(0.20, 0.27, 0.44)
	m.box(Vector3(-2.1, 0.92, -0.16), Vector3(2.1, 2.7, 0.16), "metal")
	m.col = Color(0.76, 0.72, 0.60)
	m.box(Vector3(-1.95, 1.05, 0.16), Vector3(1.95, 2.2, 0.18), "plastic")
	c.solid(Vector3(-2.3, -0.3, -0.35), Vector3(2.3, 2.7, 0.35))
	var keep := m.frame
	m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(0, 2.42, 0.165))
	P.text(c, "HOME OF THE BEARCATS", "oswald", 0.24, Color(0.70, 0.54, 0.22), 0.02, "metal")
	for i in 3:
		m.frame = keep * Transform3D(Basis.IDENTITY, Vector3(0, 1.93 - i * 0.33, 0.182))
		P.text(c, ["WELCOME BACK STUDENTS", "CL SSES CANC LLED", "BRING OWN WATER"][i], "bebas", 0.24, Color(0.10, 0.10, 0.10), 0.006, "dark")
	c.at(7.0, -40.6, 0.1)  # bicycle rack
	m.col = Color(0.42, 0.43, 0.42)
	for i in 6:
		var pts := []
		for q in 9:
			pts.append(Vector3(-2.0 + i * 0.8, 0.0 + sin(PI * q / 8.0) * 0.75, -0.35 + 0.7 * q / 8.0))
		P.pipe(c, pts, 0.026, "steel", 6)
	c.model("pp_bicycle", Vector3(-1.6, 0, 0.1), PI * 0.5 + 0.2)
	c.model("pp_bicycle", Vector3(0.9, 0, 0.1), PI * 0.5 - 0.1)
	for z: float in [-16.0, -34.0]:
		c.at(8.0, z, PI * 0.5)
		m.col = Color(0.62, 0.59, 0.53)
		for s: float in [-0.8, 0.8]:
			m.box(Vector3(s - 0.12, -0.2, -0.22), Vector3(s + 0.12, 0.42, 0.22), "conc")
		m.col = Color(0.46, 0.34, 0.22)
		for i in 3:
			m.box(Vector3(-1.1, 0.42, -0.22 + i * 0.155), Vector3(1.1, 0.47, -0.09 + i * 0.155), "wood")
		c.solid(Vector3(-1.1, 0, -0.22), Vector3(1.1, 0.47, 0.22))


# Long yellow bus, nose in the flower bed, emergency door open.
static func _bus(c: RefCounted) -> void:
	var m: CasinoRoomMesh = c.m
	c.at(15.6, -52.0, 0.35)
	m.frame = m.frame * Transform3D(Basis(Vector3.BACK, 0.035), Vector3.ZERO)
	var yel := Color(0.66, 0.46, 0.09)
	var W := 1.2
	m.col = yel  # body: x across, z along (front +z)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * W - 0.03, 0.55, -5.0), Vector3(s * W + 0.03, 1.55, 3.6), "metal")
		m.box(Vector3(s * W - 0.03, 2.3, -5.0), Vector3(s * W + 0.03, 2.7, 3.6), "metal")
		m.col = Color(0.08, 0.08, 0.08)
		for y: float in [0.75, 1.1, 1.45]:
			m.box(Vector3(s * (W + 0.03) - 0.012, y, -5.0), Vector3(s * (W + 0.03) + 0.012, y + 0.05, 3.6), "metal")
		m.col = yel
		for i in 10:
			m.box(Vector3(s * W - 0.03, 1.55, -5.0 + i * 0.945), Vector3(s * W + 0.03, 2.3, -4.92 + i * 0.945), "metal")
			if i < 9 and (i * 5 + int(s)) % 4:
				m.quad(Vector3(s * W, 1.55, -4.92 + i * 0.945), Vector3(s * W, 1.55, -4.06 + i * 0.945), Vector3(s * W, 2.3, -4.06 + i * 0.945), Vector3(s * W, 2.3, -4.92 + i * 0.945), "glass")
	var roof := []
	for i in 9:
		var a := PI * i / 8.0
		roof.append(Vector3(cos(a) * (W + 0.02), 2.7 + sin(a) * 0.32, 0))
	for i in 8:
		m.quad(roof[i] + Vector3(0, 0, 3.7), roof[i] + Vector3(0, 0, -5.05), roof[i + 1] + Vector3(0, 0, -5.05), roof[i + 1] + Vector3(0, 0, 3.7), "metal")
	m.col = Color(0.14, 0.14, 0.14)
	m.box(Vector3(-W, 0.5, -5.0), Vector3(W, 0.6, 3.6), "rubber")
	m.col = yel
	m.box(Vector3(-W, 0.55, -5.05), Vector3(-0.45, 2.7, -4.98), "metal")
	m.box(Vector3(0.45, 0.55, -5.05), Vector3(W, 2.7, -4.98), "metal")
	m.tbox(Vector3(0.85, 1.55, -5.4), Vector3(0.9, 1.9, 0.05), "metal", 1.25)
	m.box(Vector3(-W, 0.55, 3.56), Vector3(W, 1.5, 3.64), "metal")
	m.box(Vector3(-W, 2.35, 3.56), Vector3(W, 2.75, 3.64), "metal")
	m.box(Vector3(-0.95, 0.5, 3.6), Vector3(0.95, 1.4, 5.0), "metal")
	m.quad(Vector3(-W, 1.5, 3.6), Vector3(W, 1.5, 3.6), Vector3(W, 2.35, 3.6), Vector3(-W, 2.35, 3.6), "glass")
	m.col = Color(0.12, 0.12, 0.12)
	m.box(Vector3(-0.7, 0.65, 5.0), Vector3(0.7, 1.2, 5.03), "metal")
	m.box(Vector3(-1.15, 0.35, 5.0), Vector3(1.15, 0.55, 5.18), "metal")
	for s: float in [-0.82, 0.82]:
		m.col = Color(0.7, 0.68, 0.58)
		var keep := m.frame
		m.frame = keep * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s, 0.95, 5.0))
		m.cyl(Vector3.ZERO, 0.11, 0.04, "plastic", 12)
		m.frame = keep
	for z: float in [-3.4, 4.0]:
		for s: float in [-1.0, 1.0]:
			var keep := m.frame
			m.frame = keep * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * 1.05 + 0.13, 0.42 if z < 0.0 or s > 0.0 else 0.32, z))
			m.col = Color(0.08, 0.08, 0.08)
			m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.001, 0), Vector2(0.42, 0), Vector2(0.46, 0.04), Vector2(0.46, 0.22), Vector2(0.42, 0.26), Vector2(0.001, 0.26)]), 18, "rubber")
			m.frame = keep
	for i in 8:
		for s: float in [-0.7, 0.7]:
			m.col = Color(0.20, 0.27, 0.24)
			m.box(Vector3(s - 0.38, 0.6, -4.2 + i * 0.95), Vector3(s + 0.38, 1.0, -3.8 + i * 0.95), "leather")
			m.tbox(Vector3(s, 1.25, -4.22 + i * 0.95), Vector3(0.76, 0.65, 0.09), "leather", 0.0, -0.1)
	var side := m.frame
	for s: float in [-1.0, 1.0]:
		m.frame = side * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * (W + 0.045), 2.42, -0.6))
		P.text(c, "KEARNEY PUBLIC SCHOOLS", "oswald", 0.26, Color(0.08, 0.08, 0.08), 0.008, "dark")
	m.frame = side
	c.solid(Vector3(-W, 0.0, -5.0), Vector3(W, 2.9, 3.6))
	c.solid(Vector3(-0.95, 0, 3.6), Vector3(0.95, 1.4, 5.1))
