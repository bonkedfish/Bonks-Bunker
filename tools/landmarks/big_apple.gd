# BigApple — builds the Big Apple Fun Center (D-079; 500 W 4th St) into a LandmarkKit from
# data/landmarks/big_apple.json. Local frame = map axes (x east, z south), origin at the building's centre.
# Shell, rooms, furniture, burn damage, signs, lights, loot and lair markers are data (LandmarkParts); this file adds
# the repeated set pieces: the bowling centre (lanes, gutters, approaches, ball returns, pinsetter housings, masking
# panels, score monitors, a few racks of pins), rows of arcade cabinets, and the outdoor go-kart track (asphalt
# ribbon along a traced centre line, tyre stacks on both edges, parked karts), and the playable pool tables (D-084:
# a PoolTable from scenes/pool_table.tscn at each "pool_tables" spot, named PoolTable_<n>). D-197: the duckpin room
# ("duckpin": short lanes, small pins), more kart tracks ("kart_tracks", optionally edged with white / red plastic
# barriers instead of tyres: the indoor track) and placed models ("models": dinosaur statues, assets/props/polypizza,
# scaled to a height in metres, standing on the given floor point).
# Depends on: LandmarkKit, landmark_parts.gd, scenes/pool_table.tscn.
extends RefCounted

const Smooth := preload("res://tools/landmarks/smooth_kit.gd")

const Parts := preload("res://tools/landmarks/landmark_parts.gd")
const Finish := preload("res://tools/landmarks/big_apple_finish.gd")  # D-218
const POOL_TABLE := preload("res://scenes/pool_table.tscn")


static func build(k: LandmarkKit, d: Dictionary, rng: RandomNumberGenerator) -> void:
	var fy := float(d.dims.floor_y)
	k.floors = [fy]   # D-218
	k.cell_m = 180.0
	Parts.build_all(k, d, "big_apple", fy)
	Finish.build(k, d, fy)   # D-218
	_bowling(k, d.bowling, fy, rng)
	for row: Dictionary in d.arcade_rows:
		_cabinets(k, row, fy, rng)
	_kart_track(k, d.kart_track, rng)
	for t: Dictionary in d.get("kart_tracks", []):
		_kart_track(k, t, rng)
	if d.has("duckpin"):
		_duckpin(k, d.duckpin, fy, rng)
	var mi := 0
	for m: Dictionary in d.get("models", []):
		_model(k, m, mi)
		mi += 1
	Parts.fills(k, d, fy)   # D-218
	var n := 1
	for pt: Dictionary in d.get("pool_tables", []):  # [x, z] + yaw_deg; the table's floor is the room floor
		var at: Array = pt.pos
		k.place(POOL_TABLE, Transform3D(Basis(Vector3.UP, deg_to_rad(float(pt.get("yaw_deg", 0.0)))), Vector3(at[0], fy, at[1])),
			{"table_id": "big_apple_%d" % n}, "PoolTable_%d" % n)
		n += 1


# Lanes run along z from the approach (z_approach) past the foul line (z_foul) to the pins (z_pins) and the pit.
static func _bowling(k: LandmarkKit, b: Dictionary, fy: float, rng: RandomNumberGenerator) -> void:
	var n := int(b.lanes)
	var x0 := float(b.x0)
	var pair := (float(b.x1) - x0) / (n / 2)
	var za := float(b.z_approach)
	var zf := float(b.z_foul)
	var zp := float(b.z_pins)
	var zb := float(b.z_back)
	var racked: Array = b.racked_lanes
	for p in n / 2:
		var px := x0 + p * pair
		_ball_return(k, Vector3(px + 1.56, fy, (za + zf) * 0.5 - 0.6), rng)
		k.box(Vector3(px + 1.56, fy + 2.9, zf - 2.5), Vector3(1.6, 0.9, 0.12), "monitor", 0.0, false)        # score monitor
		for row in 5:   # D-218 a frozen game: names and frames
			for col in 11:
				if (row * 7 + col * 5 + p) % 4 != 0:
					k.box(Vector3(px + 0.90 + col * 0.13, fy + 3.18 - row * 0.14, zf - 2.565), Vector3(0.20 if col == 0 else 0.055, 0.05, 0.004), "window_lit" if row == 0 else "tube_white", 0.0, false)
		for e: float in [-0.7, 0.7]:
			k.box(Vector3(px + 1.56 + e, fy + 5.4, zf - 2.5), Vector3(0.03, 4.1, 0.03), "steel", 0.0, false)
		for side in 2:
			var lane := p * 2 + side
			var lx := px + 0.79 + side * 1.536  # lane 1.066 + two 0.235 gutters each; capping between pairs
			k.block(Vector3(lx - 0.53, fy, zf), Vector3(lx + 0.53, fy + 0.03, zp + 1.0), "lane", false)
			k.block(Vector3(lx - 0.53, fy, za), Vector3(lx + 0.53, fy + 0.02, zf), "approach", false)
			for g: float in [-0.65, 0.65]:
				k.block(Vector3(lx + g - 0.12, fy - 0.05, zf), Vector3(lx + g + 0.12, fy + 0.0, zp + 1.0), "gutter", false)
			k.block(Vector3(lx - 0.53, fy + 0.03, zf - 0.02), Vector3(lx + 0.53, fy + 0.035, zf + 0.02), "foul_line", false)
			if lane in racked:
				_pins(k, Vector3(lx, fy + 0.03, zp), rng, int(lane) % 3 == 0)
		k.block(Vector3(px - 0.08, fy, zf), Vector3(px + 0.08, fy + 0.25, zp + 1.0), "capping", false)
	# Pinsetter housings across the back with the masking panel above, solid so nobody walks into the machines.
	k.box_xf(Transform3D(Basis(), Vector3((x0 + float(b.x1)) * 0.5, fy + 1.0, (zp + 1.0 + zb) * 0.5)), Vector3(float(b.x1) - x0, 2.0, zb - zp - 1.0), "", true)
	Finish.pinsetters(k, x0, float(b.x1), fy, zp, n)   # D-218: dark mouths, sweeps, and the Big Apple's own skyline above them
	k.block(Vector3(x0, fy, za - 0.4), Vector3(float(b.x1), fy + 0.05, za), "approach", false)


static func _pins(k: LandmarkKit, head: Vector3, rng: RandomNumberGenerator, knocked: bool) -> void:
	var spots := [Vector2(0, 0), Vector2(-0.15, 0.26), Vector2(0.15, 0.26), Vector2(-0.3, 0.52), Vector2(0, 0.52),
		Vector2(0.3, 0.52), Vector2(-0.45, 0.78), Vector2(-0.15, 0.78), Vector2(0.15, 0.78), Vector2(0.45, 0.78)]
	for s: Vector2 in spots:
		var base := head + Vector3(s.x, 0.0, s.y)
		if knocked and rng.randf() < 0.6:
			Smooth.lathe(k, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5), base + Vector3(rng.randf_range(-0.2, 0.2), 0.06, 0.1)), [[0.0, 0.0], [0.026, 0.0], [0.060, 0.115], [0.052, 0.18], [0.023, 0.27], [0.032, 0.32], [0.0, 0.38]], "pin", 9)
			continue
		Smooth.lathe(k, Transform3D(Basis(), base), [[0.0, 0.0], [0.026, 0.0], [0.045, 0.06], [0.060, 0.115], [0.052, 0.18], [0.028, 0.235], [0.023, 0.27], [0.032, 0.32], [0.026, 0.365], [0.0, 0.38]], "pin", 9)   # D-218


# A straight row of cabinets (screen + marquee boxes), some knocked over or burned.
static func _cabinets(k: LandmarkKit, r: Dictionary, fy: float, rng: RandomNumberGenerator) -> void:
	var a := Vector2(r.a[0], r.a[1])
	var b := Vector2(r.b[0], r.b[1])
	var n := maxi(1, floori(a.distance_to(b) / float(r.spacing)))
	var yaw := deg_to_rad(float(r.yaw_deg))
	var burned := float(r.get("burned", 0.0))
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var mat := "charred" if rng.randf() < burned else "cabinet"
		if rng.randf() < float(r.get("toppled", 0.0)):
			k.box_xf(Transform3D(Basis(Vector3.UP, yaw + rng.randf_range(-0.5, 0.5)) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(p.x, fy + 0.4, p.y)),
				Vector3(0.75, 1.8, 0.8), mat)
			continue
		var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, fy, p.y))
		k.box_xf(xf.translated_local(Vector3(0, 0.9, 0)), Vector3(0.75, 1.8, 0.8), mat)  # D-192: becomes an arcade model


static func _kart_track(k: LandmarkKit, t: Dictionary, rng: RandomNumberGenerator) -> void:
	var pts := PackedVector2Array()
	for p: Array in t.centre:
		pts.append(Vector2(p[0], p[1]))
	var w := float(t.width) * 0.5
	var y := float(t.y)
	var faces := PackedVector3Array()
	var n := pts.size()
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var na := _side(pts, i) * w
		var nb := _side(pts, (i + 1) % n) * w
		var q := [Vector3(a.x + na.x, y, a.y + na.y), Vector3(b.x + nb.x, y, b.y + nb.y), Vector3(b.x - nb.x, y, b.y - nb.y), Vector3(a.x - na.x, y, a.y - na.y)]
		k.quad(q[0], q[1], q[2], q[3], "asphalt")
		faces.append_array(PackedVector3Array([q[0], q[1], q[2], q[0], q[2], q[3]]))
		var seg_len := a.distance_to(b)
		var m := maxi(1, floori(seg_len / float(t.tyre_m)))
		var barrier := str(t.get("edge", "tyres")) == "barrier"
		for j in m:
			var c := a.lerp(b, float(j) / m)
			var s := _side(pts, i)
			for side: float in [-1.0, 1.0]:
				var tp := c + s * side * (w + 0.4)
				if barrier:  # interlocking plastic barrier blocks, alternating white / red
					var mid := a.lerp(b, (j + 0.5) / m) + s * side * (w + 0.4)
					if _track_dist(pts, mid) < w + 0.2:
						continue  # inside of a tight bend: this block would sit on the track
					k.box(Vector3(mid.x, y + 0.4, mid.y), Vector3(0.45, 0.8, seg_len / m - 0.05), "barrier" if (i + j) % 2 == 0 else "barrier_red",
						-atan2(b.y - a.y, b.x - a.x) + PI * 0.5)
				else:
					Finish.tyres(k, Vector3(tp.x, y, tp.y), rng)   # D-218
	k.trimesh(faces)
	for kp: Array in t.karts:  # [x, z, yaw_deg]
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(kp[2]))), Vector3(kp[0], y, kp[1]))
		k.box_xf(xf.translated_local(Vector3(0, 0.25, 0)), Vector3(1.1, 0.3, 1.9), "kart" if rng.randf() < 0.7 else "kart_b")
		k.box_xf(xf.translated_local(Vector3(0, 0.55, 0.25)), Vector3(0.5, 0.5, 0.15), "tyre", false)


static func _side(pts: PackedVector2Array, i: int) -> Vector2:
	var n := pts.size()
	var d := (pts[(i + 1) % n] - pts[(i - 1 + n) % n]).normalized()
	return Vector2(-d.y, d.x)


# D-194: a ball return shaped like one (no free model exists): low base with a rail track on top, the domed hood the
# balls roll out of at the pit end, and a few balls waiting in the track.
static func _ball_return(k: LandmarkKit, at: Vector3, rng: RandomNumberGenerator) -> void:
	k.box_xf(Transform3D(Basis(), at + Vector3(0, 0.3, 0)), Vector3(0.5, 0.6, 1.7), "", true)   # D-218 rounded hood, rails, real balls
	Smooth.soft_box(k, Transform3D(Basis(), at + Vector3(0, 0.17, 0)), Vector3(0.44, 0.34, 1.7), 0.08, "ball_return")
	Smooth.soft_box(k, Transform3D(Basis(Vector3.RIGHT, -0.12), at + Vector3(0, 0.52, 0.58)), Vector3(0.56, 0.52, 0.60), 0.18, "ball_return")
	k.box(at + Vector3(0, 0.50, 0.30), Vector3(0.30, 0.26, 0.08), "tyre", 0.0, false)
	k.box(at + Vector3(0, 0.80, 0.52), Vector3(0.40, 0.012, 0.10), "neon_trim", 0.0, false)
	for x: float in [-0.13, 0.13]:
		Smooth.tube(k, at + Vector3(x, 0.40, -0.84), at + Vector3(x, 0.44, 0.40), 0.022, "chrome", 7)
	Smooth.tube(k, at + Vector3(-0.13, 0.40, -0.84), at + Vector3(0.13, 0.40, -0.84), 0.022, "chrome", 7)
	for i in rng.randi_range(1, 4):
		WornDress.ball(k, Transform3D(Basis(), at + Vector3(0, 0.51, 0.12 - i * 0.235)), 0.109, ["bowling_ball", "ball_red", "ball_green", "ball_black"][rng.randi() % 4])


# D-197 duckpin lanes: lanes along z, approach at z_approach, pins at z_pins (either direction), the string pinsetter
# boxed in behind them; small pins and palm-size balls (no finger holes) on a rack at the approach.
static func _duckpin(k: LandmarkKit, b: Dictionary, fy: float, rng: RandomNumberGenerator) -> void:
	var za := float(b.z_approach)
	var zf := float(b.z_foul)
	var zp := float(b.z_pins)
	var zb := float(b.z_back)
	var dir := signf(zp - zf)
	var xs: Array = b.x
	var racked: Array = b.get("racked", [])
	var x0 := float(xs[0]) - 0.86
	var x1 := float(xs[xs.size() - 1]) + 0.86
	for i in xs.size():
		var lx := float(xs[i])
		_slab_z(k, lx - 0.5, lx + 0.5, zf, zp + dir * 0.9, fy, fy + 0.03, "lane")
		_slab_z(k, lx - 0.5, lx + 0.5, za, zf, fy, fy + 0.02, "approach")
		for g: float in [-0.6, 0.6]:
			_slab_z(k, lx + g - 0.1, lx + g + 0.1, zf, zp + dir * 0.9, fy - 0.05, fy, "gutter")
		_slab_z(k, lx - 0.5, lx + 0.5, zf - 0.02, zf + 0.02, fy + 0.03, fy + 0.035, "foul_line")
		if i > 0:
			var cx := (float(xs[i - 1]) + lx) * 0.5
			_slab_z(k, cx - 0.08, cx + 0.08, zf, zp + dir * 0.9, fy, fy + 0.25, "capping")
		if i in racked:
			var spots := [Vector2(0, 0), Vector2(-0.12, 0.2), Vector2(0.12, 0.2), Vector2(-0.24, 0.4), Vector2(0, 0.4),
				Vector2(0.24, 0.4), Vector2(-0.36, 0.6), Vector2(-0.12, 0.6), Vector2(0.12, 0.6), Vector2(0.36, 0.6)]
			for sp: Vector2 in spots:
				k.cylinder(Vector3(lx + sp.x, fy + 0.03, zp + dir * sp.y), 0.045, 0.24, "pin", 6)
		k.box(Vector3(lx, fy + 2.4, zf + dir * 1.0), Vector3(0.9, 0.5, 0.08), "monitor", 0.0, false)  # score screen
	_slab_z(k, x0, x1, zp + dir * 0.9, zb, fy, fy + 2.0, "machine", true)          # string pinsetters, boxed in
	_slab_z(k, x0, x1, zp + dir * 0.7, zp + dir * 0.9, fy + 2.0, fy + 3.0, "masking")
	k.box(Vector3(x0 - 0.2, fy + 0.45, za - dir * 0.2), Vector3(0.4, 0.9, 1.4), "ball_rack")
	for j in 8:
		k.cylinder(Vector3(x0 - 0.2 + rng.randf_range(-0.1, 0.1), fy + 0.9, za - dir * (0.2 + (j - 4) * 0.16)), 0.06, 0.12, "bowling_ball", 8)


static func _slab_z(k: LandmarkKit, xa: float, xb: float, za: float, zb: float, ya: float, yb: float, mat: String, collide := false) -> void:
	k.block(Vector3(minf(xa, xb), minf(ya, yb), minf(za, zb)), Vector3(maxf(xa, xb), maxf(ya, yb), maxf(za, zb)), mat, collide)


# D-197 a placed model (assets/props/polypizza/<id>.glb), scaled so it stands `height` m tall on its point.
static func _model(k: LandmarkKit, m: Dictionary, i: int) -> void:
	var path := "res://assets/props/polypizza/%s.glb" % str(m.id)
	if not ResourceLoader.exists(path):
		push_warning("big_apple: model %s missing" % path)
		return
	var scene := load(path) as PackedScene
	var probe := scene.instantiate() as Node3D
	var box := AABB()
	var first := true
	for mi: Node in probe.find_children("*", "MeshInstance3D", true, false):
		var inst := mi as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var n: Node = inst
		while n != probe and n is Node3D:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var bb := xf * inst.get_aabb()
		box = bb if first else box.merge(bb)
		first = false
	probe.free()
	if first or box.size.y <= 0.0:
		return
	var sc := float(m.height) / box.size.y
	var p: Array = m.pos
	var basis := Basis(Vector3.UP, deg_to_rad(float(m.get("yaw_deg", 0.0)))).scaled(Vector3.ONE * sc)
	var centre := Vector3(box.get_center().x, box.position.y, box.get_center().z) * sc
	var xf := Transform3D(basis, Vector3(p[0], p[1], p[2]) - Basis(Vector3.UP, deg_to_rad(float(m.get("yaw_deg", 0.0)))) * centre)
	k.place(scene, xf, {}, "Model_%d_%s" % [i, str(m.id)])


static func _track_dist(pts: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		best = minf(best, p.distance_to(a + ab * t))
	return best
