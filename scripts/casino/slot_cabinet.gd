# SlotCabinet - D-216 how a slot machine of the Golden Loper looks: one shared mesh (cabinet with an arched lit topper, glass round the reels, belly
# art, a sloped button deck, chrome, LED edges, pull arm, stool in front) in one draw, six machines by name (data/landmarks/casino.json slot_themes, art in
# assets/casino/slot_art.png), told apart by instance shader parameters. The reels (window centre (0, 1.325, 0.145), 0.51 x 0.30) stay SlotMachine's.
# Usage: SlotCabinet.attach(machine, str(machine.get_meta("theme", "loper7s"))); set_flash(mesh, 0..1) on a win.
# D-217 wear: the strength the landmark was built with (meta "wear" on the machine, data/landmarks/casino.json "wear"); none = as new.
# Depends on: CasinoRoomMesh, shaders/casino_slot.gdshader.
class_name SlotCabinet
extends RefCounted

const THEMES := ["loper7s", "stampede", "crane_season", "twister", "corn_cash", "hwy30"]
const TITLES := {"loper7s": "Loper 7s", "stampede": "Stampede", "crane_season": "Crane Season", "twister": "Twister", "corn_cash": "Corn Cash", "hwy30": "Highway 30"}
const SEAT_H := 0.66
const STOOL_Z := 0.80

static var _mesh: ArrayMesh
static var _mat: ShaderMaterial


static func attach(machine: Node3D, theme: String) -> MeshInstance3D:
	if _mesh == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/casino_slot.gdshader")
		_mat.set_shader_parameter("art", load("res://assets/casino/slot_art.png"))
		_mat.set_shader_parameter("mask", load("res://assets/casino/wear_mask.png"))
		_mesh = _build()
		_mesh.surface_set_material(0, _mat)
	if machine.has_meta("wear"):
		_mat.set_shader_parameter("wear", float(machine.get_meta("wear")))
	var mi := MeshInstance3D.new()
	mi.name = "Cabinet"
	mi.mesh = _mesh
	mi.visibility_range_end = 45.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	machine.add_child(mi)
	mi.set_instance_shader_parameter("theme", float(maxi(0, THEMES.find(theme))))
	mi.set_instance_shader_parameter("seed", fposmod(machine.position.x * 0.37 + machine.position.z * 0.61, 1.0))
	return mi


static func set_flash(cabinet: MeshInstance3D, amount: float) -> void:
	cabinet.set_instance_shader_parameter("flash", amount)


static func title(theme: String) -> String:
	return str(TITLES.get(theme, "Loper 7s"))


static func _build() -> ArrayMesh:
	var r := CasinoRoomMesh.new()
	const M := "m"
	var brass := Color(0.90, 0.62, 0.25)
	var chrome := Color(0.72, 0.72, 0.75)
	var as_body := func() -> void: r.uv2 = Vector2.ZERO
	var kind := func(k: float, c := Color.WHITE) -> void:
		r.uv2 = Vector2(k, 0)
		r.col = c
	# Side outline (z, y), front to the right: kick plate, belly, deck, glass, forehead.
	const W := 0.335
	kind.call(0.0)
	var side := PackedVector2Array([Vector2(-0.30, 0.0), Vector2(0.22, 0.0), Vector2(0.22, 0.66), Vector2(0.33, 0.80), Vector2(0.33, 0.86), Vector2(0.145, 0.98), Vector2(0.135, 1.66), Vector2(-0.30, 1.72)])
	var tri := Geometry2D.triangulate_polygon(side)
	var s := r.st(M)
	for sx: float in [-1.0, 1.0]:
		for t in tri.size() / 3:
			var p: Array[Vector3] = []
			for j in 3:
				p.append(Vector3(sx * W, side[tri[t * 3 + j]].y, side[tri[t * 3 + j]].x))
			var n := Vector3(sx, 0, 0)
			if (p[1] - p[0]).cross(p[2] - p[0]).dot(n) > 0.0:
				p = [p[0], p[2], p[1]]
			for q in p:
				r.vert(s, q, n, Vector2(q.z, q.y))
	var f := func(z0: float, y0: float, z1: float, y1: float, inset := 0.0, uv := Rect2()) -> void:  # a strip of the front, lower edge to upper edge
		r.quad(Vector3(-W + inset, y0, z0), Vector3(W - inset, y0, z0), Vector3(W - inset, y1, z1), Vector3(-W + inset, y1, z1), M, uv)
	kind.call(4.0)
	f.call(0.22, 0.0, 0.22, 0.12)
	kind.call(0.0)
	f.call(0.22, 0.12, 0.22, 0.66)
	kind.call(1.0)
	f.call(0.226, 0.16, 0.226, 0.63, 0.045, Rect2(0.03, 0.42, 0.94, 0.36))   # belly glass
	kind.call(0.0)
	f.call(0.22, 0.66, 0.33, 0.80)
	kind.call(3.0, brass)
	f.call(0.33, 0.80, 0.33, 0.86)
	kind.call(4.0)
	f.call(0.33, 0.86, 0.145, 0.98)
	kind.call(1.0)
	f.call(0.322, 0.869, 0.165, 0.971, 0.025, Rect2(0.0, 0.805, 1.0, 0.09))  # button deck
	kind.call(4.0)
	f.call(0.145, 0.98, 0.135, 1.66)
	kind.call(1.0)
	f.call(0.152, 1.00, 0.150, 1.105, 0.03, Rect2(0.0, 0.90, 1.0, 0.098))    # meters
	kind.call(0.0)
	r.quad(Vector3(W, 0, -0.30), Vector3(-W, 0, -0.30), Vector3(-W, 1.72, -0.30), Vector3(W, 1.72, -0.30), M)
	# Glass frame round the reels, brass, a payline.
	kind.call(3.0, brass)
	for e: Array in [[-0.275, 1.130, 0.275, 1.160], [-0.275, 1.490, 0.275, 1.520], [-0.275, 1.130, -0.250, 1.520], [0.250, 1.130, 0.275, 1.520], [-0.0935, 1.16, -0.0765, 1.49], [0.0765, 1.16, 0.0935, 1.49]]:
		r.box(Vector3(e[0], e[1], 0.13), Vector3(e[2], e[3], 0.164), M, false)
	kind.call(2.0)
	for sx: float in [-1.0, 1.0]:
		r.box(Vector3(sx * 0.300 - 0.010, 1.12, 0.13), Vector3(sx * 0.300 + 0.010, 1.60, 0.158), M, false)
	r.box(Vector3(-0.31, 1.545, 0.13), Vector3(0.31, 1.565, 0.158), M, false)
	# Topper: an arched light box leaning toward the player.
	var keep := r.frame
	r.frame = Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0, 1.64, 0.02))
	const TW := 0.36
	const TH := 0.36
	var arch := PackedVector2Array()
	for i in 13:
		var u := float(i) / 12.0
		arch.append(Vector2(lerpf(TW, -TW, u), TH + 0.10 * sin(u * PI)))
	for zf: float in [1.0, -1.0]:
		kind.call(1.0 if zf > 0.0 else 0.0)
		for i in 12:
			var a := arch[i]
			var b := arch[i + 1]
			var z := 0.13 if zf > 0.0 else -0.10
			var pts := [Vector3(b.x, 0.0, z), Vector3(a.x, 0.0, z), Vector3(a.x, a.y, z), Vector3(b.x, b.y, z)]
			var H := TH + 0.10
			var uvs := []
			for q: Vector3 in pts:
				uvs.append(Vector2(0.5 + q.x / TW * 0.485, 0.40 * (1.0 - q.y / H) + 0.002))
			for j: int in ([0, 2, 1, 0, 3, 2] if zf > 0.0 else [0, 1, 2, 0, 2, 3]):
				r.vert(r.st(M), pts[j], Vector3(0, 0, zf), uvs[j])
	var rim := PackedVector3Array([Vector3(TW + 0.012, -0.01, 0.13)])
	for a in arch:
		rim.append(Vector3(a.x * 1.033, a.y + 0.012, 0.13))
	rim.append(Vector3(-TW - 0.012, -0.01, 0.13))
	var run := 0.0
	for i in rim.size() - 1:   # rim: a brass edge, then the LED line along it
		var a := rim[i]
		var b := rim[i + 1]
		var L := a.distance_to(b)
		kind.call(3.0, brass)
		var back := Vector3(0, 0, -0.24)
		r.quad(a + back, a + Vector3(0, 0, 0.02), b + Vector3(0, 0, 0.02), b + back, M)
		kind.call(2.0)
		var inw := (Vector3(0, 0.15, 0.13) - (a + b) * 0.5).normalized() * 0.022
		r.quad(a + Vector3(0, 0, 0.021), a + inw + Vector3(0, 0, 0.026), b + inw + Vector3(0, 0, 0.026), b + Vector3(0, 0, 0.021), M, Rect2(run, 0, L, 1))
		run += L
	r.frame = keep
	# Chrome corners, LED edges down the front, coin tray, pull arm with a red ball, candle on top.
	kind.call(2.0)
	for sx: float in [-1.0, 1.0]:
		r.box(Vector3(sx * (W - 0.012) - 0.008, 0.14, 0.215), Vector3(sx * (W - 0.012) + 0.008, 0.65, 0.232), M, false)
	kind.call(3.0, chrome)
	r.box(Vector3(-0.17, 0.035, 0.20), Vector3(0.17, 0.10, 0.30), M)
	r.cyl(Vector3(W + 0.045, 1.02, -0.02), 0.045, 0.10, M, 10)
	r.tube(PackedVector3Array([Vector3(W + 0.045, 1.08, -0.02), Vector3(W + 0.055, 1.30, 0.01), Vector3(W + 0.055, 1.44, 0.03)]), 0.012, M, 6)
	kind.call(5.0)
	r.bulbs(PackedVector3Array([Vector3(W + 0.055, 1.46, 0.03)]), 0.032, 0.0, Color.WHITE, M)
	# Stool: brass foot and post, buttoned seat with a low back.
	var z := STOOL_Z
	kind.call(3.0, brass)
	r.lathe(Vector3(0, 0, z), PackedVector2Array([Vector2(0.21, 0), Vector2(0.21, 0.025), Vector2(0.06, 0.055), Vector2(0.03, 0.09), Vector2(0.03, SEAT_H - 0.10), Vector2(0.10, SEAT_H - 0.08)]), 14, M)
	r.ring(Vector3(0, 0.26, z), 0.15, 0.011, M, 16)
	kind.call(5.0)
	r.lathe(Vector3(0, 0, z), PackedVector2Array([Vector2(0.17, SEAT_H - 0.08), Vector2(0.205, SEAT_H - 0.05), Vector2(0.205, SEAT_H - 0.015), Vector2(0.17, SEAT_H + 0.005), Vector2(0.001, SEAT_H + 0.012)]), 16, M)
	r.lathe(Vector3(0, SEAT_H + 0.05, z), PackedVector2Array([Vector2(0.20, 0.0), Vector2(0.215, 0.12), Vector2(0.21, 0.24), Vector2(0.18, 0.24), Vector2(0.175, 0.0)]), 12, M, -0.95, 0.95)
	var st: SurfaceTool = r.sts[M]
	st.index()
	return st.commit()
