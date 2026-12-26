# KhsStairs - D-218 flights with drawn steps over a smooth walkable ramp (capsules can't climb 17 cm steps) and the switchback stairwells.
# The ramp runs through the noses of the steps, so feet stand on the steps and there is no lip at the bottom. Depends on: KhsCtx, LandmarkKit.
extends RefCounted

const TREAD := 0.33


# Steps from a (bottom edge) to b (top edge), centre lines, w wide. The upper landing must reach TREAD past b towards a.
static func flight(c: RefCounted, a: Vector3, b: Vector3, w: float, tread: String, tc: Color, side: String, sc: Color, hollow := false) -> void:
	var m: CasinoRoomMesh = c.m
	var k: LandmarkKit = c.k
	var dir := Vector3(b.x - a.x, 0, b.z - a.z)
	var run := dir.length()
	dir /= run
	var n := maxi(2, roundi((b.y - a.y) / 0.175))
	var t := run / n
	var r := (b.y - a.y) / n
	var keep := m.frame
	var kk := k.frame
	k.frame = m.frame
	k.ramp(a - dir * t, b - dir * t, w, 0.3, "")
	k.frame = kk
	m.frame = keep * Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), a)   # +z = up the stairs
	for i in n:
		m.col = tc
		m.box(Vector3(-w * 0.5, r * (i + 1) - 0.045, i * t - 0.025), Vector3(w * 0.5, r * (i + 1), (i + 1) * t), tread, true)
		m.col = Color(0.20, 0.19, 0.17)
		m.box(Vector3(-w * 0.5 + 0.05, r * (i + 1) - 0.004, i * t - 0.028), Vector3(w * 0.5 - 0.05, r * (i + 1) + 0.003, i * t + 0.03), "rubber", false)  # worn nosing strip
		if not hollow:
			m.col = sc
			m.quad(Vector3(w * 0.5, r * i - 0.0, i * t), Vector3(-w * 0.5, r * i, i * t), Vector3(-w * 0.5, r * (i + 1) - 0.04, i * t), Vector3(w * 0.5, r * (i + 1) - 0.04, i * t), side)
	var L := Vector2(run, b.y - a.y).length()
	var pitch := -atan2(b.y - a.y, run)
	m.col = sc
	for s: float in [-1.0, 1.0]:  # stringers
		m.tbox(Vector3(s * (w * 0.5 + 0.03), (b.y - a.y) * 0.5 - 0.02, run * 0.5), Vector3(0.06, 0.34, L), side, 0.0, pitch)
	if not hollow:
		m.tbox(Vector3(0, (b.y - a.y) * 0.5 - 0.20, run * 0.5 + 0.05), Vector3(w, 0.05, L), side, 0.0, pitch)
	m.frame = keep


# Handrail along a line of points (feet of the posts), posts every ~1.1 m.
static func handrail(c: RefCounted, pts: PackedVector3Array, h := 0.95, col := Color(0.16, 0.24, 0.46), posts := true, hard := true) -> void:
	var m: CasinoRoomMesh = c.m
	m.col = col
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		m.tube(PackedVector3Array([a + Vector3.UP * h, b + Vector3.UP * h]), 0.026, "metal", 6)
		m.tube(PackedVector3Array([a + Vector3.UP * h * 0.55, b + Vector3.UP * h * 0.55]), 0.014, "metal", 5)
		if posts:
			var n := maxi(1, roundi(a.distance_to(b) / 1.1))
			for j in n + 1:
				var p := a.lerp(b, float(j) / n)
				m.tube(PackedVector3Array([p, p + Vector3.UP * h]), 0.018, "metal", 5)
		if hard:
			var kk: Transform3D = c.k.frame
			c.k.frame = m.frame
			var d := b - a
			var yaw := atan2(d.x, d.z)
			var tilt := atan2(d.y, Vector2(d.x, d.z).length())
			c.k.box_xf(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -tilt), (a + b) * 0.5 + Vector3.UP * h * 0.5), Vector3(0.08, h, d.length()), "", true)
			c.k.frame = kk


# A switchback well. The pen: x across, -z away from the hall. Rise 4.2 m in two flights; the hall floor arrives on top of the entry.
static func well(c: RefCounted, theme: Color) -> void:
	var m: CasinoRoomMesh = c.m
	var north: bool = c.w < c.l
	var F := Transform3D(Basis.IDENTITY, Vector3(c.x0, c.fy, c.z1)) if north else Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(c.x0, c.fy, c.z0))
	m.frame = F
	var W: float = minf(c.w, c.l)
	var D: float = maxf(c.w, c.l)
	var a := 3.2
	var e := a + 12 * TREAD
	var fw := (W - 0.35) * 0.5
	var steel := Color(0.52, 0.52, 0.48)
	flight(c, Vector3(fw * 0.5, 0, -a), Vector3(fw * 0.5, 2.1, -e), fw - 0.08, "lino", Color(0.62, 0.58, 0.50), "metal", steel)
	flight(c, Vector3(W - fw * 0.5, 2.1, -e), Vector3(W - fw * 0.5, 4.2, -a), fw - 0.08, "lino", Color(0.62, 0.58, 0.50), "metal", steel)
	for b: Array in [[2.1, D, e - TREAD], [4.2, a + TREAD, -0.15]]:  # landings: [y, far, near]
		c.solid(Vector3(0, b[0] - 0.3, -b[1]), Vector3(W, b[0], -b[2]) if b[0] > 3.0 else Vector3(fw, b[0], -b[2]))
		if b[0] < 3.0:
			c.solid(Vector3(fw, b[0] - 0.3, -b[1]), Vector3(W, b[0], -e))
		m.col = Color(0.55, 0.53, 0.48)
		var near: float = b[2] if b[0] > 3.0 else e
		var far: float = b[1] if b[0] < 3.0 else a
		m.box(Vector3(0, b[0] - 0.28, -far), Vector3(W, b[0] - 0.012, -near), "conc")
		m.col = Color(0.62, 0.58, 0.50)
		m.quad(Vector3(0, b[0], -near), Vector3(W, b[0], -near), Vector3(W, b[0], -far), Vector3(0, b[0], -far), "lino")
	# the store under the landing: a wall with a wire door
	m.col = theme.lerp(Color.WHITE, 0.5)
	m.quad(Vector3(0, 0, -e - 0.02), Vector3(W, 0, -e - 0.02), Vector3(W, 1.82, -e - 0.02), Vector3(0, 1.82, -e - 0.02), "block")
	c.solid(Vector3(0, 0, -D), Vector3(W, 1.8, -e - 0.02))
	m.col = Color(0.30, 0.31, 0.32)
	m.box(Vector3(W - fw + 0.3, 0, -e - 0.02), Vector3(W - 0.5, 1.7, -e + 0.03), "metal")
	var well0 := fw + 0.05
	handrail(c, PackedVector3Array([Vector3(well0, 0.1, -a + 0.1), Vector3(well0, 2.1, -e + 0.15)]))
	handrail(c, PackedVector3Array([Vector3(W - well0, 2.2, -e + 0.15), Vector3(W - well0, 4.3, -a - 0.2)]))
	handrail(c, PackedVector3Array([Vector3(0.02, 4.2, -a + 0.06), Vector3(well0, 4.2, -a + 0.06), Vector3(W - well0, 4.2, -a + 0.06)]), 1.05)
	for y: float in [0.0, 2.1]:  # wall rails
		var p := PackedVector3Array([Vector3(0.09, y + 0.95, -a), Vector3(0.09, y + 3.05, -e)]) if y == 0.0 else PackedVector3Array([Vector3(W - 0.09, y + 0.95, -e), Vector3(W - 0.09, y + 3.05, -a)])
		m.col = Color(0.42, 0.28, 0.16)
		m.tube(p, 0.028, "wood_s", 6)
