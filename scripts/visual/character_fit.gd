# CharacterFit (D-169) — fits the character creator's hair and wearables to each MakeHuman body; presentation only.
#   Head: the skull as a radial map (HeadMap: radius per direction from a centre, in the head bone's space, from the
#   body's head-skinned vertices). fit_hair() moves / scales a hair export from the head it was made on onto this
#   skull (D-168), then pushes any strand that dips into the scalp back out and, under a hat, presses the hair flat
#   to the skull so nothing pokes through. Hats (cap, beanie, hard hat, cowboy hat, bandana) and goggles are shells
#   built on the same map with a clearance, so every hat fits every head and hair.
#   Torso: BodyMap = front / back depth of the torso per (x, y) in an upright frame on spine_03 (x right, y up, z
#   front); the backpack (rounded pack, flap, pocket, shoulder straps), bandolier (leather sash with brass shells)
#   and scarf (two wraps and hanging ends) are built on it.
# Shapes take their numbers from appearance.json "wear_shapes" by build name; meshes are cached per body + spec.
# Depends on: ArmIK (bone lookup by name).
class_name CharacterFit
extends RefCounted

const TMAX := 2.2  # rad from straight up the head map covers (~126 deg: down past the ears)

static var _heads: Dictionary = {}  # body mesh -> HeadMap
static var _head_sig: Dictionary = {}  # session 12-11: head points hash -> HeadMap (one body's outfits share it)
static var mutex := Mutex.new()  # session 12-11: the creator warms fits on a worker; builds lock around fits
static var _bodies: Dictionary = {}  # body mesh -> BodyMap
static var _hair: Dictionary = {}  # key -> fitted hair mesh
static var _wear: Dictionary = {}  # key -> built wear mesh
static var _mats: Dictionary = {}  # material key -> Material
static var _tex: Dictionary = {}  # normal map name -> Texture2D
static var _refs: Dictionary = {}  # session 12-11: full-body FBX path -> BodyRef


class HeadMap:
	extends RefCounted
	var c := Vector3.ZERO  # centre, head-bone space
	var nt := 36
	var np := 72
	var r := PackedFloat32Array()
	var box := AABB()  # the skull's head-skinned vertices

	func radius(d: Vector3) -> float:
		var th := acos(clampf(d.y, -1.0, 1.0))
		var ph := fposmod(atan2(d.z, d.x), TAU)
		var ft := clampf(th / TMAX, 0.0, 1.0) * (nt - 1)
		var fp := ph / TAU * np
		var t0 := mini(int(ft), nt - 2)
		var p0 := int(fp) % np
		var p1 := (p0 + 1) % np
		var a := ft - t0
		var b := fp - floorf(fp)
		var r00 := r[t0 * np + p0]
		var r01 := r[t0 * np + p1]
		var r10 := r[(t0 + 1) * np + p0]
		var r11 := r[(t0 + 1) * np + p1]
		return lerpf(lerpf(r00, r01, b), lerpf(r10, r11, b), a)

	# The point on the skull (plus `extra` metres out) at polar angle th from straight up, azimuth ph (pi/2 = front).
	func point(th: float, ph: float, extra := 0.0) -> Vector3:
		var d := CharacterFit.dir(th, ph)
		return c + d * (radius(d) + extra)


class BodyMap:
	extends RefCounted
	var frame := Transform3D.IDENTITY  # frame coords -> spine_03 bone space
	var x0 := -0.3
	var y0 := -0.76
	var step := 0.02
	var nx := 31
	var ny := 64
	var zf := PackedFloat32Array()  # front surface z per cell (NAN = none)
	var zb := PackedFloat32Array()  # back surface z per cell
	var neck_y := 0.2
	var shoulder_x := 0.18
	var hip_y := -0.45
	var neck := Vector4.ZERO  # neck ellipse at its base: centre x, centre z, half width, half depth
	var debug := ""

	func _cell(x: float, y: float) -> int:
		var i := int(round((x - x0) / step))
		var j := int(round((y - y0) / step))
		if i < 0 or i >= nx or j < 0 or j >= ny:
			return -1
		return j * nx + i

	func front(x: float, y: float) -> float:
		var k := _cell(x, y)
		return zf[k] if k >= 0 else NAN

	func back(x: float, y: float) -> float:
		var k := _cell(x, y)
		return zb[k] if k >= 0 else NAN

	# Half width of the torso at height y (widest filled cell).
	func half_width(y: float) -> float:
		var w := 0.0
		for i in nx:
			var x := x0 + i * step
			if not is_nan(front(x, y)):
				w = maxf(w, absf(x))
		return w

	# Highest y with torso at column x (the top of the shoulder there).
	func top_at(x: float) -> float:
		for j in range(ny - 1, -1, -1):
			if not is_nan(front(x, y0 + j * step)):
				return y0 + j * step
		return neck_y


static var _read: Dictionary = {}  # D-227 "mesh id|surface" -> [WeakRef of the mesh, its arrays]
static var _read_lock := Mutex.new()
static var report := PackedStringArray()  # tests: what the last fits did


static func dir(th: float, ph: float) -> Vector3:
	return Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))


# Polar angle (rad) of a band at azimuth ph from [front, side, back] degrees.
static func band(ph: float, deg: Array) -> float:
	var f := sin(ph)  # +1 front (ph = pi/2), -1 back
	var side := deg_to_rad(float(deg[1]))
	if f >= 0.0:
		return lerpf(side, deg_to_rad(float(deg[0])), f)
	return lerpf(side, deg_to_rad(float(deg[2])), -f)


# The index in mi's Skin of the bone named `bone` (case-insensitive), -1 if none.
static func bind_of(mi: MeshInstance3D, skel: Skeleton3D, bone: String) -> int:
	var want := bone.to_lower()
	for k in mi.skin.get_bind_count():
		var bn := str(mi.skin.get_bind_name(k))
		if bn == "" and mi.skin.get_bind_bone(k) >= 0 and mi.skin.get_bind_bone(k) < skel.get_bone_count():
			bn = skel.get_bone_name(mi.skin.get_bind_bone(k))
		if bn.to_lower() == want:
			return k
	return -1


# A copy of grid g (nx x ny, NAN = empty) with empty cells that have 3+ filled neighbours filled by their average,
# three times over.
static func _fill_gaps(g: PackedFloat32Array, nx: int, ny: int) -> PackedFloat32Array:
	var out := g.duplicate()
	for pass_ in 3:
		var src := out.duplicate()
		for j in ny:
			for i in nx:
				if not is_nan(src[j * nx + i]):
					continue
				var sum := 0.0
				var n := 0
				for dj in [-1, 0, 1]:
					for di in [-1, 0, 1]:
						var ii: int = i + di
						var jj: int = j + dj
						if ii >= 0 and ii < nx and jj >= 0 and jj < ny and not is_nan(src[jj * nx + ii]):
							sum += src[jj * nx + ii]
							n += 1
				if n >= 3:
					out[j * nx + i] = sum / n
	return out


# Debug / tests: the numbers a BodyMap came out with.
static func describe(bm: BodyMap) -> String:
	var valid := 0
	for k in bm.zf.size():
		if not is_nan(bm.zf[k]):
			valid += 1
	var y := bm.neck_y - 0.2
	return bm.debug + "\n  neck_y %.3f hip_y %.3f shoulder_x %.3f cells %d half_w(neck-0.1) %.3f half_w(neck-0.3) %.3f front/back(0, neck-0.2) %.3f / %.3f top_at(-0.1) %.3f neck %s" % [
		bm.neck_y, bm.hip_y, bm.shoulder_x, valid, bm.half_width(bm.neck_y - 0.1), bm.half_width(bm.neck_y - 0.3),
		bm.front(0.0, y), bm.back(0.0, y), bm.top_at(-0.1), bm.neck]


# D-227 what a surface is made of. It has to come back from the graphics card, which stops the game until the card is idle (4-8 ms a buffer on an RTX 4060), and one
# body's skin is asked for by the head map, the collar, the sleeves and the skin under the clothes: each is fetched once, the last READ_KEPT are kept.
const READ_KEPT := 32
static func _arrays(mesh: Mesh, surface: int) -> Array:
	var key := "%d|%d" % [mesh.get_instance_id(), surface]
	_read_lock.lock()
	var had: Array = _read.get(key, [])
	_read_lock.unlock()
	if not had.is_empty() and (had[0] as WeakRef).get_ref() == mesh:
		return (had[1] as Array).duplicate(true)   # (deep: the fits write into what they get)
	var arr := mesh.surface_get_arrays(surface)
	_read_lock.lock()
	if _read.size() >= READ_KEPT:
		_read.erase(_read.keys()[0])
	_read[key] = [weakref(mesh), arr]
	_read_lock.unlock()
	return arr.duplicate(true)


# Vertices of the body (bind space of `bind`) whose weight on any bind in `on` is > min_w. Returns PackedVector3Array.
static func _verts(mi: MeshInstance3D, bind: int, on: Array, min_w: float, off: Array = []) -> PackedVector3Array:
	var out := PackedVector3Array()
	var xf := mi.skin.get_bind_pose(bind)
	var kind := PackedByteArray()  # per bind index: 1 = counts, 2 = rules the vertex out (fast lookup)
	kind.resize(mi.skin.get_bind_count() + 1)
	for b: int in on:
		kind[b] = 1
	for b: int in off:
		kind[b] = 2
	for si in mi.mesh.get_surface_count():
		var arr := _arrays(mi.mesh, si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bo.size() / maxi(v.size(), 1)
		for i in v.size():
			var w := 0.0
			var w_off := 0.0
			for j in per:
				var kj := kind[mini(bo[i * per + j], kind.size() - 1)]
				if kj == 1:
					w += we[i * per + j]
				elif kj == 2:
					w_off += we[i * per + j]
			if w > min_w and w_off < 0.4:
				out.append(xf * v[i])
	return out


static func head_map(mi: MeshInstance3D, skel: Skeleton3D) -> HeadMap:
	if _heads.has(mi.mesh):
		return _heads[mi.mesh]
	var hb := bind_of(mi, skel, "head")
	if hb < 0:
		return null
	var pts := _verts(mi, hb, [hb], 0.5)
	var sig := hash(pts)
	if _head_sig.has(sig):  # the same head under another outfit: same map, so its fitted hair / hats are reused
		_heads[mi.mesh] = _head_sig[sig]
		return _head_sig[sig]
	var h := head_map_from(pts)
	if h != null:
		_heads[mi.mesh] = h
		_head_sig[sig] = h
	return h


# A skull map from a head's points (head-bone space for a body; a GLB's own reference head for imported wear, D-170).
static func head_map_from(pts: PackedVector3Array) -> HeadMap:
	var h := HeadMap.new()
	if pts.is_empty():
		return null
	var box := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		box = box.expand(p)
	h.box = box
	h.c = Vector3(box.get_center().x, box.end.y - 0.52 * box.size.x, box.get_center().z - 0.01)
	h.r.resize(h.nt * h.np)
	h.r.fill(-1.0)
	for p in pts:
		var u := p - h.c
		var ln := u.length()
		if ln < 0.001:
			continue
		var d := u / ln
		var th := acos(clampf(d.y, -1.0, 1.0))
		if th > TMAX:
			continue
		var ti := int(round(th / TMAX * (h.nt - 1)))
		var pi_ := int(round(fposmod(atan2(d.z, d.x), TAU) / TAU * h.np)) % h.np
		h.r[ti * h.np + pi_] = maxf(h.r[ti * h.np + pi_], ln)
	for it in 80:  # fill empty bins from their neighbours
		var left := 0
		var nr := h.r.duplicate()
		for t in h.nt:
			for q in h.np:
				if h.r[t * h.np + q] >= 0.0:
					continue
				var s := 0.0
				var n := 0
				for dt in [-1, 0, 1]:
					for dq in [-1, 0, 1]:
						var tt: int = t + dt
						if tt < 0 or tt >= h.nt:
							continue
						var v := h.r[tt * h.np + posmod(q + dq, h.np)]
						if v >= 0.0:
							s += v
							n += 1
				if n > 0:
					nr[t * h.np + q] = s / n
				else:
					left += 1
		h.r = nr
		if left == 0:
			break
	for pass_ in 2:  # smooth (the max per bin is noisy)
		var sm := h.r.duplicate()
		for t in h.nt:
			for q in h.np:
				var s := 0.0
				var n := 0
				for dt in [-1, 0, 1]:
					var tt: int = clampi(t + dt, 0, h.nt - 1)
					for dq in [-1, 0, 1]:
						s += h.r[tt * h.np + posmod(q + dq, h.np)]
						n += 1
				sm[t * h.np + q] = s / n
		h.r = sm
	return h


# mis: the model's skinned meshes (body and clothes - MakeHuman drops the body under clothes, so the torso is mostly
# shirt); cached under the first one's mesh.
static func body_map(mis: Array, skel: Skeleton3D) -> BodyMap:
	var first_mi: MeshInstance3D = mis[0]
	if _bodies.has(first_mi.mesh):
		return _bodies[first_mi.mesh]
	var s3 := ArmIK.bone(skel, "spine_03")
	if s3 < 0:
		return null
	var s3_inv := skel.get_bone_global_rest(s3).affine_inverse()
	var at := func(bone: String) -> Vector3:  # a bone's rest position in spine_03 space
		var k := ArmIK.bone(skel, bone)
		return (s3_inv * skel.get_bone_global_rest(k)).origin if k >= 0 else Vector3.ZERO
	var neck: Vector3 = at.call("neck_01")
	var pelvis: Vector3 = at.call("pelvis")
	var arm_r: Vector3 = at.call("upperarm_r")
	var thigh_l: Vector3 = at.call("thigh_l")
	var pts := PackedVector3Array()
	for mi: MeshInstance3D in mis:
		var sb := bind_of(mi, skel, "spine_03")
		if sb < 0:
			continue
		var limbs: Array = []
		for bn: String in ["upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r", "calf_l",
				"calf_r", "head"]:
			var k := bind_of(mi, skel, bn)
			if k >= 0:
				limbs.append(k)
		var torso_b: Array = []
		for bn: String in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "clavicle_l", "clavicle_r",
				"thigh_l", "thigh_r"]:
			var k := bind_of(mi, skel, bn)
			if k >= 0:
				torso_b.append(k)
		pts.append_array(_verts(mi, sb, torso_b, 0.5, limbs))
	if pts.size() < 50:
		return null
	var up := (neck - pelvis).normalized()
	var hb := ArmIK.bone(skel, "Head")  # the face is +z in the head bone's space (D-168 skull box: nose at +z)
	var fwd := (s3_inv * skel.get_bone_global_rest(hb)).basis * Vector3(0, 0, 1) if hb >= 0 else Vector3(0, 0, 1)
	fwd -= up * fwd.dot(up)
	fwd = fwd.normalized()
	var right := up.cross(fwd).normalized()  # (+x is the body's left: the frame faces +z)
	fwd = right.cross(up).normalized()
	var bm := BodyMap.new()
	bm.frame = Transform3D(Basis(right, up, fwd), pelvis - up * pelvis.dot(up))  # on the spine axis, spine_03's height
	var inv := bm.frame.affine_inverse()
	var qbox := AABB()
	for p in pts:
		qbox = qbox.expand(inv * p) if qbox.size != Vector3.ZERO else AABB(inv * p, Vector3(0.0001, 0.0001, 0.0001))
	bm.debug = "pts %d q box %s up %s fwd %s pelvis %s neck %s" % [pts.size(), qbox, up, fwd, pelvis, neck]
	bm.zf.resize(bm.nx * bm.ny)
	bm.zb.resize(bm.nx * bm.ny)
	bm.zf.fill(-INF)
	bm.zb.fill(INF)
	for p in pts:
		var q := inv * p
		var k := bm._cell(q.x, q.y)
		if k < 0:
			continue
		bm.zf[k] = maxf(bm.zf[k], q.z)
		bm.zb[k] = minf(bm.zb[k], q.z)
	for k in bm.zf.size():
		if bm.zf[k] == -INF:
			bm.zf[k] = NAN
		if bm.zb[k] == INF:
			bm.zb[k] = NAN
	bm.zf = _fill_gaps(bm.zf, bm.nx, bm.ny)  # close the gaps between sparse vertices (each surface on its own)
	bm.zb = _fill_gaps(bm.zb, bm.nx, bm.ny)
	for k in bm.zf.size():  # a cell needs both surfaces, apart
		if is_nan(bm.zf[k]) or is_nan(bm.zb[k]) or bm.zf[k] - bm.zb[k] < 0.03:
			bm.zf[k] = NAN
			bm.zb[k] = NAN
	bm.neck_y = (inv * neck).y
	bm.hip_y = (inv * thigh_l).y
	bm.shoulder_x = absf((inv * arm_r).x)
	var npts := PackedVector3Array()
	for mi: MeshInstance3D in [first_mi]:  # the neck from the body only (a collar would widen it)
		var sb := bind_of(mi, skel, "spine_03")
		var nb := bind_of(mi, skel, "neck_01")
		if sb >= 0 and nb >= 0:
			npts.append_array(_verts(mi, sb, [nb], 0.6))
	var nbox := AABB()
	var first := true
	for p in npts:
		var q := inv * p
		if absf(q.y - bm.neck_y - 0.03) < 0.03:
			nbox = AABB(q, Vector3.ZERO) if first else nbox.expand(q)
			first = false
	if not first:
		var hx := nbox.size.x * 0.5
		bm.neck = Vector4(nbox.get_center().x, nbox.get_center().z, hx, maxf(nbox.size.z * 0.5, hx * 0.85))
	else:
		bm.neck = Vector4(0, 0, 0.055, 0.06)
	_bodies[first_mi.mesh] = bm
	return bm


# Hair from its own export onto this head (D-168 move / scale from `made_for`), then pushed out of the scalp and,
# where `press` covers it (a hat or strap: {"deg": [front, side, back] band, "lo_deg": optional upper edge,
# "flat_m": hair thickness left}), pressed flat to the skull; with a BodyMap, hair hanging below the neck that ends
# up inside the torso (down the back, over the shoulders) is put back on the outside. Returns [mesh, crown y]. Cached.
static func fit_hair(pm: MeshInstance3D, mesh: Mesh, made_for: Array, head: HeadMap, skel: Skeleton3D,
		press: Dictionary, bm: BodyMap = null) -> Array:
	var key := "%d|%d|%s|%s" % [mesh.get_instance_id(), head.get_instance_id(), str(made_for), str(press)]
	if _hair.has(key):
		return _hair[key]
	var hb := bind_of(pm, skel, "head")
	if hb < 0:
		return [mesh, head.box.end.y]
	var skull := head.box
	var k := skull.size.x / maxf(float(made_for[3]), 0.01)
	var src_at := Vector3(float(made_for[0]), float(made_for[1]), float(made_for[2]))
	var sc := skull.get_center()
	var dst_at := Vector3(sc.x, skull.end.y, sc.z)
	var low := float(made_for[4]) if made_for.size() > 4 else 1.0
	var push := float(made_for[5]) if made_for.size() > 5 else 0.0
	var b := pm.skin.get_bind_pose(hb)
	var bi := b.affine_inverse()
	var m := Transform3D(Basis.from_scale(Vector3.ONE * k), dst_at - src_at * k)
	var m1 := Transform3D(Basis.IDENTITY, (dst_at - src_at) * Vector3(1.0, low, 1.0))
	var chin := skull.position.y
	var gap := 0.004
	var p_deg: Array = press.get("deg", [])
	var p_lo: Array = press.get("lo_deg", [])
	var flat := float(press.get("flat_m", 0.008))
	var s3 := bind_of(pm, skel, "spine_03") if bm != null else -1
	var b3 := pm.skin.get_bind_pose(s3) if s3 >= 0 else Transform3D.IDENTITY
	var to_frame := bm.frame.affine_inverse() * b3 if s3 >= 0 else Transform3D.IDENTITY
	var from_frame := to_frame.affine_inverse()
	var out := ArrayMesh.new()
	var crown := -INF
	for si in mesh.get_surface_count():
		var arr := _arrays(mesh, si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in v.size():
			var h := b * v[i]
			var hk := m * h
			var w := clampf((chin - hk.y) / 0.12, 0.0, 1.0)
			var ws := w * w * (3.0 - 2.0 * w)
			var p := hk.lerp(m1 * h, ws)
			var out_dir := Vector3(p.x - sc.x, 0.0, p.z - sc.z)
			if push > 0.0 and out_dir.length() > 0.001:
				p += out_dir.normalized() * push * ws
			var u := p - head.c
			var ln := u.length()
			if ln > 0.001:
				var d := u / ln
				var th := acos(clampf(d.y, -1.0, 1.0))
				if th < TMAX - 0.05:
					var rs := head.radius(d)
					var lim := INF
					if not p_deg.is_empty():
						var ph := fposmod(atan2(d.z, d.x), TAU)
						var edge := band(ph, p_deg)
						var top := band(ph, p_lo) if not p_lo.is_empty() else -1.0
						if th > top - 0.12 and th < edge + 0.14:
							var into := minf(minf(edge + 0.14 - th, th - top + 0.12) / 0.14, 1.0)  # ramps at the edges
							lim = rs + flat + (1.0 - into) * 0.04
					ln = clampf(ln, rs + gap, maxf(lim, rs + gap))
					p = head.c + d * ln
			var vm := bi * p
			if s3 >= 0:
				var q := to_frame * vm
				if q.y < bm.neck_y + 0.12:
					var zf := bm.front(q.x, q.y)
					var zb := bm.back(q.x, q.y)
					if not is_nan(zf) and q.z > zb - 0.012 and q.z < zf + 0.012:
						q.z = zb - 0.012 if q.z - zb < zf - q.z else zf + 0.012
						vm = from_frame * q
			v[i] = vm
			crown = maxf(crown, p.y)
		arr[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
			mesh.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(si, mesh.surface_get_material(si))
	out.set_meta("fitted", true)
	_hair[key] = [out, crown]
	return _hair[key]


# The clothing mesh with its leg hems (per leg - each side of x = 0, mesh space y up - the lowest point in each of 24
# directions round the opening, and `band` m above it) let down `drop` m:
# on the heavy female body the shorts stop a few cm above where the skin under them is cut away, which left a
# see-through gap round the thighs. Cached.
static func drop_hem(mi: MeshInstance3D, drop: float, band: float) -> ArrayMesh:
	var key := "hem|%d|%f|%f" % [mi.mesh.get_instance_id(), drop, band]
	if _wear.has(key):
		return _wear[key]
	const BINS := 24
	var out := ArrayMesh.new()
	for si in mi.mesh.get_surface_count():
		var arr := _arrays(mi.mesh, si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var low := {-1.0: INF, 1.0: INF}  # per leg (side of x = 0): lowest point, then the opening's centre
		for p in v:
			var sd := -1.0 if p.x < 0.0 else 1.0
			low[sd] = minf(low[sd], p.y)
		var centre := {-1.0: Vector2.ZERO, 1.0: Vector2.ZERO}
		var cnt := {-1.0: 0, 1.0: 0}
		for p in v:
			var sd := -1.0 if p.x < 0.0 else 1.0
			if p.y < float(low[sd]) + 0.08:
				centre[sd] += Vector2(p.x, p.z)
				cnt[sd] += 1
		var hem := {-1.0: PackedFloat32Array(), 1.0: PackedFloat32Array()}  # hem height per angle round the leg
		for sd: float in [-1.0, 1.0]:
			centre[sd] /= maxf(cnt[sd], 1)
			var h := PackedFloat32Array()
			h.resize(BINS)
			h.fill(INF)
			hem[sd] = h
		var bin := func(p: Vector3, sd: float) -> int:
			var c: Vector2 = centre[sd]
			return int(fposmod(atan2(p.z - c.y, p.x - c.x), TAU) / TAU * BINS) % BINS
		for p in v:
			var sd := -1.0 if p.x < 0.0 else 1.0
			if p.y < float(low[sd]) + 0.12:
				var h: PackedFloat32Array = hem[sd]
				var b: int = bin.call(p, sd)
				h[b] = minf(h[b], p.y)
				hem[sd] = h
		for i in v.size():
			var sd := -1.0 if v[i].x < 0.0 else 1.0
			if v[i].y > float(low[sd]) + 0.12 + band:
				continue
			var hb: float = (hem[sd] as PackedFloat32Array)[bin.call(v[i], sd)]
			if hb == INF:
				continue
			v[i].y -= drop * (1.0 - clampf((v[i].y - hb) / band, 0.0, 1.0))
		arr[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
			mi.mesh.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(si, mi.mesh.surface_get_material(si))
	_wear[key] = out
	return out


# D-170: a top (shirt / tee) with its neckline drawn in to sit `gap` m off the neck: MakeHuman cuts the body away under
# clothes, so a crew neck that stood off the neck showed its own inside as a dark ring and looked detached. Vertices
# within `depth` m below the neckline's top and inside `reach` m of the neck are pulled toward it (outward ones in,
# inward ones out), fading with depth. Cached.
static func fit_collar(mi: MeshInstance3D, skel: Skeleton3D, bm: BodyMap, gap: float, depth: float,
		reach: float, follow := 0.0) -> ArrayMesh:
	var key := "collar|%d|%d|%f|%f|%f|%f" % [mi.mesh.get_instance_id(), bm.get_instance_id(), gap, depth, reach, follow]
	if _wear.has(key):
		return _wear[key]
	var sb := bind_of(mi, skel, "spine_03")
	if sb < 0:
		return mi.mesh
	var to_frame := bm.frame.affine_inverse() * mi.skin.get_bind_pose(sb)
	var from_frame := to_frame.affine_inverse()
	var nk := bm.neck
	var nb := bind_of(mi, skel, "neck_01")  # the rim leans on the neck by `follow` so it moves with the head
	var out := ArrayMesh.new()
	for si in mi.mesh.get_surface_count():
		var arr := _arrays(mi.mesh, si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bo.size() / maxi(v.size(), 1)
		var moved := 0
		var top := -INF  # the neckline: highest point of this top near the neck
		for p in v:
			var q := to_frame * p
			if Vector2((q.x - nk.x) / (nk.z + reach), (q.z - nk.y) / (nk.w + reach)).length() < 1.0:
				top = maxf(top, q.y)
		if top == -INF:
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
				mi.mesh.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			out.surface_set_material(si, mi.mesh.surface_get_material(si))
			continue
		for i in v.size():
			var q := to_frame * v[i]
			var w := 1.0 - clampf((top - q.y) / depth, 0.0, 1.0)
			if w <= 0.0:
				continue
			var d := Vector2((q.x - nk.x) / nk.z, (q.z - nk.y) / nk.w)  # in neck radii
			var r := d.length()
			var reach_r := 1.0 + reach / minf(nk.z, nk.w)
			if r < 0.001 or r > reach_r:
				continue
			var want := 1.0 + gap / minf(nk.z, nk.w)
			var fade := 1.0 - clampf((r - want) / (reach_r - want), 0.0, 1.0) * 0.15  # far ones move a little less
			var nr := lerpf(r, want, w * w * (3.0 - 2.0 * w) * fade)
			var nd := d / r * nr
			q.x = nk.x + nd.x * nk.z
			q.z = nk.y + nd.y * nk.w
			v[i] = from_frame * q
			_shift_weight(bo, we, per, i, nb, follow * w * w)
			moved += 1
		report.append("collar %s surf %d: top %.3f moved %d neck %s" % [mi.name, si, top, moved, nk])
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_BONES] = bo
		arr[Mesh.ARRAY_WEIGHTS] = we
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
			mi.mesh.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(si, mi.mesh.surface_get_material(si))
	_wear[key] = out
	return out


# Moves `amount` (0..1) of vertex i's skin weight onto bind `to` (8 or 4 slots per vertex); in place.
static func _shift_weight(bo: PackedInt32Array, we: PackedFloat32Array, per: int, i: int, to: int, amount: float) -> void:
	if amount <= 0.0 or to < 0:
		return
	var slot := -1
	var low := 0
	for j in per:
		we[i * per + j] *= 1.0 - amount
		if bo[i * per + j] == to:
			slot = j
		if we[i * per + j] < we[i * per + low]:
			low = j
	if slot < 0:  # take over the weakest slot, handing its weight to the target
		slot = low
		bo[i * per + slot] = to
	var sum := 0.0
	for j in per:
		sum += we[i * per + j]
	we[i * per + slot] += 1.0 - sum


# Blends vertex i's skin weights toward `src` ({bind: weight}) by `amount`, keeping the strongest `per`; in place.
static func _blend_weights(bo: PackedInt32Array, we: PackedFloat32Array, per: int, i: int, src: Dictionary,
		amount: float) -> void:
	var mix := {}
	for j in per:
		if we[i * per + j] > 0.0:
			mix[bo[i * per + j]] = mix.get(bo[i * per + j], 0.0) + we[i * per + j] * (1.0 - amount)
	for b: int in src:
		mix[b] = mix.get(b, 0.0) + float(src[b]) * amount
	var keys := mix.keys()
	keys.sort_custom(func(x: int, y: int) -> bool: return mix[x] > mix[y])
	var sum := 0.0
	for j in per:
		sum += float(mix[keys[j]]) if j < keys.size() else 0.0
	for j in per:
		if j < keys.size() and sum > 0.0:
			bo[i * per + j] = keys[j]
			we[i * per + j] = float(mix[keys[j]]) / sum
		else:
			bo[i * per + j] = 0
			we[i * per + j] = 0.0


# Per bind of `mi`: skeleton global rest * bind pose (mesh -> rest pose space for vertices on that bind).
static func _bind_rest(mi: MeshInstance3D, skel: Skeleton3D) -> Array:
	var xs: Array = []
	for k in mi.skin.get_bind_count():
		var bone := mi.skin.get_bind_bone(k)
		var bn := str(mi.skin.get_bind_name(k))
		if bn != "":
			bone = skel.find_bone(bn)
		xs.append(skel.get_bone_global_rest(bone) * mi.skin.get_bind_pose(k) if bone >= 0 else Transform3D.IDENTITY)
	return xs


# The weighted blend of the bind transforms vertex i uses (what skinning applies in the rest pose).
static func _skin_xf(xs: Array, bo: PackedInt32Array, we: PackedFloat32Array, per: int, i: int) -> Transform3D:
	var bx := Vector3.ZERO
	var by := Vector3.ZERO
	var bz := Vector3.ZERO
	var o := Vector3.ZERO
	for j in per:
		var w := we[i * per + j]
		if w <= 0.0 or bo[i * per + j] >= xs.size():
			continue
		var x: Transform3D = xs[bo[i * per + j]]
		bx += x.basis.x * w
		by += x.basis.y * w
		bz += x.basis.z * w
		o += x.origin * w
	return Transform3D(Basis(bx, by, bz), o)


# Session 12-08: garment edges move with the skin they meet. Every vertex of `mi` within `reach` m of the body's
# skin (rest pose, through each mesh's own weights and bind poses) takes on the nearest skin vertex's weights, by
# `amount` fading to 0 at `reach` - so at the neckline, the shoulder tops and the hems the cloth bends exactly like
# the skin beside it (no skin poking through when the shoulders shrug, no collar lifting off when the head leans).
static func follow_skin(mi: MeshInstance3D, body: MeshInstance3D, skel: Skeleton3D, reach: float,
		amount: float, smooth_passes := 0, smooth_from := 0.72) -> ArrayMesh:
	var key := "follow|%d|%d|%f|%f|%d|%f" % [mi.mesh.get_instance_id(), body.mesh.get_instance_id(), reach, amount,
		smooth_passes, smooth_from]
	if _wear.has(key):
		return _wear[key]
	var mxs := _bind_rest(mi, skel)
	var bxs := _bind_rest(body, skel)
	var bind_map := {}
	for k in body.skin.get_bind_count():
		var bn := str(body.skin.get_bind_name(k))
		if bn == "" and body.skin.get_bind_bone(k) >= 0:
			bn = skel.get_bone_name(body.skin.get_bind_bone(k))
		bind_map[k] = bind_of(mi, skel, bn)
	var cell := maxf(reach, 0.01)
	var grid := {}  # Vector3i -> Array of [pos, weights]
	var y0 := INF
	var y1 := -INF
	for bsi in body.mesh.get_surface_count():
		var barr := _arrays(body.mesh, bsi)
		var bv: PackedVector3Array = barr[Mesh.ARRAY_VERTEX]
		var bbo: PackedInt32Array = barr[Mesh.ARRAY_BONES]
		var bwe: PackedFloat32Array = barr[Mesh.ARRAY_WEIGHTS]
		if bbo.is_empty():
			continue
		var bper := bbo.size() / maxi(bv.size(), 1)
		for i in bv.size():
			var p := _skin_xf(bxs, bbo, bwe, bper, i) * bv[i]
			var d := {}
			for j in bper:
				var mb2: int = bind_map.get(bbo[i * bper + j], -1)
				if mb2 >= 0 and bwe[i * bper + j] > 0.0:
					d[mb2] = d.get(mb2, 0.0) + bwe[i * bper + j]
			if d.is_empty():
				continue
			var gk := Vector3i((p / cell).floor())
			if not grid.has(gk):
				grid[gk] = []
			(grid[gk] as Array).append([p, d])
			y0 = minf(y0, p.y)
			y1 = maxf(y1, p.y)
	var smooth_y := y0 + (y1 - y0) * smooth_from
	var pins := {}  # binds on the neck / head: the collar keeps its own follow weights (fit_collar)
	for k in mi.skin.get_bind_count():
		var bn := str(mi.skin.get_bind_name(k))
		if bn == "" and mi.skin.get_bind_bone(k) >= 0:
			bn = skel.get_bone_name(mi.skin.get_bind_bone(k))
		if bn.to_lower().contains("neck") or bn.to_lower().contains("head"):
			pins[k] = true
	var out := ArrayMesh.new()
	var moved := 0
	var smoothed := 0
	for si in mi.mesh.get_surface_count():
		var arr := _arrays(mi.mesh, si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bo.size() / maxi(v.size(), 1)
		if per > 0:
			for i in v.size():
				var xf := _skin_xf(mxs, bo, we, per, i)
				var p := xf * v[i]
				var c := Vector3i((p / cell).floor())
				var best: Array = []
				var best_d := reach * reach
				for dx in range(-1, 2):
					for dy in range(-1, 2):
						for dz in range(-1, 2):
							var gk := c + Vector3i(dx, dy, dz)
							if not grid.has(gk):
								continue
							for e: Array in grid[gk]:
								var d2 := (e[0] as Vector3).distance_squared_to(p)
								if d2 < best_d:
									best_d = d2
									best = e
				if best.is_empty():
					continue
				_blend_weights(bo, we, per, i, best[1], amount * (1.0 - sqrt(best_d) / reach))
				v[i] = _skin_xf(mxs, bo, we, per, i).affine_inverse() * p  # same rest place, new weights
				moved += 1
			if smooth_passes > 0:
				smoothed += _smooth_weights(arr, v, bo, we, per, mxs, smooth_y, smooth_passes, pins)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_BONES] = bo
			arr[Mesh.ARRAY_WEIGHTS] = we
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
			mi.mesh.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(si, mi.mesh.surface_get_material(si))
	report.append("follow_skin %s: %d vertices lean on the skin, %d smoothed" % [mi.name, moved, smoothed])
	_wear[key] = out
	return out


# D-170 the proxies' shoulder caps are weighted in a hard step from spine / clavicle to upper arm, so with the arms
# down from the A-pose they bunch up into "shoulder pads" (the body skin under the shirt is deleted by the export,
# so there's no skin there to copy from). Above smooth_y the weights are averaged with their mesh neighbours
# (welded across UV seams) `passes` times, spreading the bend; each vertex keeps its rest place. Vertices on the
# neck / head binds (`pins`, the collar) aren't changed.
static func _smooth_weights(arr: Array, v: PackedVector3Array, bo: PackedInt32Array, we: PackedFloat32Array, per: int,
		mxs: Array, smooth_y: float, passes: int, pins: Dictionary) -> int:
	var rest := PackedVector3Array()
	rest.resize(v.size())
	var weld := PackedInt32Array()
	weld.resize(v.size())
	var ids := {}
	for i in v.size():
		rest[i] = _skin_xf(mxs, bo, we, per, i) * v[i]
		var k := Vector3i((rest[i] * 2000.0).round())
		if not ids.has(k):
			ids[k] = ids.size()
		weld[i] = ids[k]
	var n := ids.size()
	var nb: Array = []
	nb.resize(n)
	for w in n:
		nb[w] = {}
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	for t in range(0, idx.size() - 2, 3):
		for e in 3:
			var a := weld[idx[t + e]]
			var b := weld[idx[t + (e + 1) % 3]]
			(nb[a] as Dictionary)[b] = true
			(nb[b] as Dictionary)[a] = true
	var first := PackedInt32Array()
	first.resize(n)
	first.fill(-1)
	for i in v.size():
		if first[weld[i]] < 0:
			first[weld[i]] = i
	var region: Array[int] = []
	for w in n:
		var fi := first[w]
		var pinned := 0.0
		for j in per:
			pinned += we[fi * per + j] if pins.has(bo[fi * per + j]) else 0.0
		if rest[fi].y > smooth_y and pinned < 0.05:
			region.append(w)
	for _p in passes:
		var avg := {}
		for w: int in region:
			var acc := {}
			var cnt := 0
			for o: int in ([w] + (nb[w] as Dictionary).keys()):
				var fi := first[o]
				for j in per:
					if we[fi * per + j] > 0.0:
						acc[bo[fi * per + j]] = acc.get(bo[fi * per + j], 0.0) + we[fi * per + j]
				cnt += 1
			for b: int in acc:
				acc[b] = float(acc[b]) / cnt
			avg[w] = acc
		for i in v.size():
			if avg.has(weld[i]):
				_blend_weights(bo, we, per, i, avg[weld[i]], 1.0)
	var in_region := {}
	for w: int in region:
		in_region[w] = true
	for i in v.size():
		if in_region.has(weld[i]):
			v[i] = _skin_xf(mxs, bo, we, per, i).affine_inverse() * rest[i]
	return region.size()


# D-170 sleeves follow the arm. Works on where each vertex really sits in the rest pose (its own weights and bind
# poses - MakeHuman's clothes and body don't share bind poses), in the upper arm's frame. Short tee sleeves of `mi`
# are: swung about the shoulder joint onto the arm when their axis points off it, lengthened to cover the skin's cut
# edge, drawn in to `gap` m off the arm skin of `body`, and given the weights of the nearest arm skin (ramping in
# from the shoulder), so a raised or swinging arm keeps its sleeve. Long sleeves are left alone.
static func fit_sleeve(mi: MeshInstance3D, body: MeshInstance3D, skel: Skeleton3D, gap: float, reach: float,
		from_t: float) -> ArrayMesh:
	var key := "sleeve|%d|%d|%f|%f|%f" % [mi.mesh.get_instance_id(), body.mesh.get_instance_id(), gap, reach, from_t]
	if _wear.has(key):
		return _wear[key]
	var out := ArrayMesh.new()
	var arrs: Array = []
	for si in mi.mesh.get_surface_count():
		arrs.append(_arrays(mi.mesh, si))
	var mxs := _bind_rest(mi, skel)
	var bxs := _bind_rest(body, skel)
	var bind_map := {}  # body bind -> mi bind (same bone)
	for k in body.skin.get_bind_count():
		var bn := str(body.skin.get_bind_name(k))
		if bn == "" and body.skin.get_bind_bone(k) >= 0:
			bn = skel.get_bone_name(body.skin.get_bind_bone(k))
		bind_map[k] = bind_of(mi, skel, bn)
	var barrs: Array = []
	for bsi in body.mesh.get_surface_count():
		barrs.append(_arrays(body.mesh, bsi))
	for side: String in ["l", "r"]:
		var ub := skel.find_bone("upperarm_" + side)
		var lb := skel.find_bone("lowerarm_" + side)
		var mb := bind_of(mi, skel, "upperarm_" + side)
		var bb := bind_of(body, skel, "upperarm_" + side)
		if ub < 0 or lb < 0 or mb < 0 or bb < 0:
			continue
		var g_arm := skel.get_bone_global_rest(ub)
		var to_arm := g_arm.affine_inverse()
		var along := skel.get_bone_rest(lb).origin
		var arm_len := along.length()
		var u := along / arm_len
		var e1 := u.cross(Vector3.FORWARD if absf(u.z) < 0.9 else Vector3.UP).normalized()
		var e2 := u.cross(e1)
		const NA := 16
		var ns := int(arm_len / 0.01) + 1
		var rad := PackedFloat32Array()  # arm skin radius per 1 cm slice and 16 angles round the bone
		rad.resize(ns * NA)
		rad.fill(0.0)
		var start := PackedFloat32Array()  # where the skin starts down the arm, per angle (the body is cut under clothes)
		start.resize(NA)
		start.fill(arm_len)
		var arm_pts := PackedVector3Array()  # mostly on the upper arm
		var skin_pts := PackedVector3Array()  # touched by it, with their weights (in mi's binds)
		var skin_w: Array = []
		for barr: Array in barrs:
			var bv: PackedVector3Array = barr[Mesh.ARRAY_VERTEX]
			var bbo: PackedInt32Array = barr[Mesh.ARRAY_BONES]
			var bwe: PackedFloat32Array = barr[Mesh.ARRAY_WEIGHTS]
			var bper := bbo.size() / maxi(bv.size(), 1)
			for i in bv.size():
				var on_arm := 0.0
				for j in bper:
					if bbo[i * bper + j] == bb:
						on_arm += bwe[i * bper + j]
				if on_arm < 0.05:
					continue
				var q := to_arm * (_skin_xf(bxs, bbo, bwe, bper, i) * bv[i])
				var t := q.dot(u)
				if t > 0.6 * arm_len:
					continue
				var d := {}
				for j in bper:
					var mb2: int = bind_map.get(bbo[i * bper + j], -1)
					if mb2 >= 0 and bwe[i * bper + j] > 0.0:
						d[mb2] = d.get(mb2, 0.0) + bwe[i * bper + j]
				skin_pts.append(q)
				skin_w.append(d)
				if on_arm < 0.5:
					continue
				arm_pts.append(q)
				var s := int(t / 0.01)
				if s < 0 or s >= ns:
					continue
				var rv := q - u * t
				var a := int(fposmod(atan2(rv.dot(e2), rv.dot(e1)), TAU) / TAU * NA) % NA
				rad[s * NA + a] = maxf(rad[s * NA + a], rv.length())
				if t > from_t * arm_len:
					start[a] = minf(start[a], t)
		for pass_ in 4:  # fill empty cells from neighbours round the ring, then along the arm
			for s in ns:
				for a in NA:
					if rad[s * NA + a] > 0.0:
						continue
					var n := 0
					var sum := 0.0
					for o: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
						var ss := s + o.x
						if ss < 0 or ss >= ns:
							continue
						var vv := rad[ss * NA + (a + o.y + NA) % NA]
						if vv > 0.0:
							sum += vv
							n += 1
					if n > 0:
						rad[s * NA + a] = sum / n
		for a in NA:  # still empty up by the shoulder (skin cut away under the sleeve): carry the nearest slice up
			var first := -1
			for s in ns:
				if rad[s * NA + a] > 0.0:
					first = s
					break
			for s in maxi(first, 0):
				rad[s * NA + a] = rad[first * NA + a]
		for arr: Array in arrs:
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per := bo.size() / maxi(v.size(), 1)
			# the sleeve = vertices MakeHuman weighted to this upper arm, near its bone (the torso side isn't)
			var sleeve := PackedInt32Array()
			var pos := PackedVector3Array()  # their rest positions in the arm frame
			var hem := -INF  # the sleeve's end along the bone
			for i in v.size():
				var on_arm := 0.0
				for j in per:
					if bo[i * per + j] == mb:
						on_arm += we[i * per + j]
				if on_arm < 0.3:
					continue
				var q := to_arm * (_skin_xf(mxs, bo, we, per, i) * v[i])

				var t := q.dot(u)
				var rv0 := q - u * t
				if t > 0.0 and t < arm_len and rv0.length() < 0.15:
					sleeve.append(i)
					pos.append(q)
					hem = maxf(hem, t)
			if sleeve.is_empty():
				report.append("sleeve %s %s: no sleeve found" % [mi.name, side])
				continue
			if hem > 0.6 * arm_len:  # a long sleeve (men's shirt) runs on down the forearm
				report.append("sleeve %s %s: long sleeve (hem t %.3f), left alone" % [mi.name, side, hem])
				continue
			var c_h := Vector3.ZERO  # hem ring centre
			var n_h := 0
			for q in pos:
				if q.dot(u) > hem - 0.012:
					c_h += q
					n_h += 1
			c_h /= maxi(n_h, 1)
			# the skin's centre on a slice just below where it is whole (the cut edge itself is ragged and one-sided)
			var sorted_start := Array(start)
			sorted_start.sort()
			var t_full := minf(float(sorted_start[NA - 1]) + 0.01, 0.6 * arm_len)
			var c_s := Vector3.ZERO
			var n_s := 0
			for q in arm_pts:
				if absf(q.dot(u) - t_full) < 0.01:
					c_s += q
					n_s += 1
			c_s /= maxi(n_s, 1)
			var swing := Quaternion.IDENTITY
			var lengthen := 0.0
			if n_s > 0 and n_h > 0 and c_h.length() > 0.01 and c_s.length() > 0.01:
				swing = Quaternion(c_h.normalized(), c_s.normalized())  # MakeHuman's sleeve tube can sit off the arm
				lengthen = 0.0  # the swing already brings the hem down over the cut edge
			# session 12-08: the shoulder cap round the sleeve (weighted under 0.3 to the upper arm) swings too, by
			# its own upper-arm weight - the same blend skinning uses - so the cap no longer stays where the
			# off-axis sleeve was and reads as a shoulder pad
			var in_sleeve := {}
			for i in sleeve:
				in_sleeve[i] = true
			if swing != Quaternion.IDENTITY:
				for i in v.size():
					if in_sleeve.has(i):
						continue
					var on_arm := 0.0
					for j in per:
						if bo[i * per + j] == mb:
							on_arm += we[i * per + j]
					if on_arm <= 0.0:
						continue
					var xf := _skin_xf(mxs, bo, we, per, i)
					var q := to_arm * (xf * v[i])
					var t := q.dot(u)
					var amt := smoothstep(0.0, 0.3, on_arm) * smoothstep(-0.03, 0.5 * hem, t)
					if amt <= 0.0:
						continue
					q = Quaternion.IDENTITY.slerp(swing, amt) * q
					v[i] = xf.affine_inverse() * (g_arm * q)
			for k in sleeve.size():
				var i := sleeve[k]
				var q := pos[k]
				var t := q.dot(u)
				q = Quaternion.IDENTITY.slerp(swing, smoothstep(-0.02, 0.5 * hem, t)) * q
				q += u * lengthen * smoothstep(0.0, hem, t)
				t = q.dot(u)
				var rv := q - u * t
				var r := rv.length()
				if r > 0.001:
					var a := int(fposmod(atan2(rv.dot(e2), rv.dot(e1)), TAU) / TAU * NA) % NA
					var skin := rad[clampi(int(t / 0.01), 0, ns - 1) * NA + a]
					if skin > 0.0:
						var w := smoothstep(from_t * arm_len, from_t * arm_len + 0.025, t)
						q = u * t + rv / r * lerpf(r, skin + gap, w)
				var best := -1
				var best_d := INF
				for kk in skin_pts.size():
					var d2 := skin_pts[kk].distance_squared_to(q)
					if d2 < best_d:
						best_d = d2
						best = kk
				if best >= 0:
					_blend_weights(bo, we, per, i, skin_w[best], smoothstep(0.0, 0.02, t))  # bends like the skin under it
				# a mesh position that the new weights carry to q in the rest pose
				v[i] = _skin_xf(mxs, bo, we, per, i).affine_inverse() * (g_arm * q)
			var rs := PackedFloat32Array()
			for q in pos:
				if q.dot(u) > hem - 0.012:
					rs.append((q - u * q.dot(u)).length())
			rs.sort()
			var skin_r := PackedFloat32Array()
			for q in arm_pts:
				if absf(q.dot(u) - t_full) < 0.01:
					skin_r.append((q - u * q.dot(u)).length())
			skin_r.sort()
			report.append("sleeve %s %s: arm %.3f hem t %.3f verts %d hem ring %d skin slice %d (t %.3f) swing %.1f deg lengthen %.3f c_h %s c_s %s hem r %s skin r %s" % [
				mi.name, side, arm_len, hem, sleeve.size(), n_h, n_s, t_full, rad_to_deg(swing.get_angle()), lengthen, c_h, c_s,
				[rs[0], rs[rs.size() / 2], rs[rs.size() - 1]] if rs.size() > 0 else [],
				[skin_r[0], skin_r[skin_r.size() / 2], skin_r[skin_r.size() - 1]] if skin_r.size() > 0 else []])
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_BONES] = bo
			arr[Mesh.ARRAY_WEIGHTS] = we
	for si in arrs.size():
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs[si], [], {},
			mi.mesh.surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(si, mi.mesh.surface_get_material(si))
	_wear[key] = out
	return out


# --- wearables ----------------------------------------------------------------------------------------------------

# A mesh being built: one SurfaceTool per material key.
class Buf:
	extends RefCounted
	var st: Dictionary = {}
	var xf := Transform3D.IDENTITY  # applied to every vertex (frame -> bone space)
	var group := 1  # smooth group: each grid() surface smooths only within itself (crisp edges between surfaces)

	func _tool(mat: String) -> SurfaceTool:
		if not st.has(mat):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			st[mat] = s
		return st[mat]

	func tri(mat: String, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, col := Color.WHITE) -> void:
		var s := _tool(mat)
		s.set_smooth_group(group)
		for e: Array in [[a, ua], [b, ub], [c, uc]]:
			s.set_color(col)
			s.set_uv(e[1])
			s.add_vertex(xf * (e[0] as Vector3))

	func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2,
			ud: Vector2, col := Color.WHITE) -> void:
		tri(mat, a, b, c, ua, ub, uc, col)
		tri(mat, a, c, d, ua, uc, ud, col)

	# A grid of points rows[i][j] (closed in j when `loop`) as quads.
	func grid(mat: String, rows: Array, loop: bool, uv_scale := Vector2(1, 1), cols: Array = []) -> void:
		group += 1
		for i in rows.size() - 1:
			var a: Array = rows[i]
			var b2: Array = rows[i + 1]
			var n := a.size() if loop else a.size() - 1
			for j in n:
				var j1 := (j + 1) % a.size()
				var u0 := float(j) / a.size() * uv_scale.x
				var u1 := float(j + 1) / a.size() * uv_scale.x
				var v0 := float(i) / rows.size() * uv_scale.y
				var v1 := float(i + 1) / rows.size() * uv_scale.y
				var col: Color = cols[i] if i < cols.size() else Color.WHITE
				quad(mat, a[j], a[j1], b2[j1], b2[j], Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1), col)

	func commit(tint: Color) -> ArrayMesh:
		var mesh := ArrayMesh.new()
		for mat: String in st:
			var s: SurfaceTool = st[mat]
			s.generate_normals()
			s.generate_tangents()
			s.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, CharacterFit.material(mat, tint))
		return mesh


# Built wear for one spec ({build, color, ...shape numbers}) on this head / body. null if the map is missing.
static func wear(spec: Dictionary, head: HeadMap, body: BodyMap) -> ArrayMesh:
	var shape := spec.duplicate()
	shape.erase("color")  # session 12-11: colour goes on through the materials (CharacterAnimator._retint)
	var key := "%d|%d|%s" % [head.get_instance_id() if head else 0, body.get_instance_id() if body else 0, JSON.stringify(shape)]
	if _wear.has(key):
		return _wear[key]
	var c: Array = spec.get("color", [0.5, 0.5, 0.5])
	var tint := Color(c[0], c[1], c[2])
	var buf := Buf.new()
	match str(spec.build):
		"cap":
			if head == null: return null
			_cap(buf, head, spec)
		"beanie":
			if head == null: return null
			_beanie(buf, head, spec)
		"hard_hat":
			if head == null: return null
			_hard_hat(buf, head, spec)
		"cowboy":
			if head == null: return null
			_cowboy(buf, head, spec)
		"bandana":
			if head == null: return null
			_bandana(buf, head, spec)
		"goggles":
			if head == null: return null
			_goggles(buf, head, spec)
		"backpack":
			if body == null: return null
			buf.xf = body.frame
			_backpack(buf, body, spec)
		"bandolier":
			if body == null: return null
			buf.xf = body.frame
			_bandolier(buf, body, spec)
		"scarf":
			if body == null: return null
			buf.xf = body.frame
			_scarf(buf, body, spec)
		_:
			return null
	var mesh := buf.commit(tint)
	_wear[key] = mesh
	return mesh


# A shell over the head from the crown down to a band ([front, side, back] deg), `clear` m off the skull, `lift` m
# more at the top (fullness), `nphi` round. Returns the rows (top first) so callers can add edges.
static func _shell(head: HeadMap, deg: Array, clear: float, lift: float, rows := 12, nphi := 48) -> Array:
	var out: Array = []
	for i in rows + 1:
		var t := float(i) / rows
		var ring: Array = []
		for j in nphi:
			var ph := float(j) / nphi * TAU
			var th := maxf(t * band(ph, deg), 0.02)
			ring.append(head.point(th, ph, clear + lift * (1.0 - t * t)))
		out.append(ring)
	return out


# A turned-out edge on the last ring of a shell: `out` m outward and `down` m down (hem / roll).
static func _hem(buf: Buf, mat: String, head: HeadMap, ring: Array, out_m: float, down: float, col := Color.WHITE) -> Array:
	var outer: Array = []
	for p: Vector3 in ring:
		var o := Vector3(p.x - head.c.x, 0, p.z - head.c.z).normalized()
		outer.append(p + o * out_m - Vector3(0, down, 0))
	buf.grid(mat, [ring, outer], true, Vector2(8, 0.2), [col])
	return outer


# A brim off a ring: width per azimuth from `w` [front, side, back], curl up at the sides, droop at front / back;
# only between azimuths `from_ph`..`to_ph` when given (a visor). Two faces with an edge (thickness `thick`).
static func _brim(buf: Buf, mat: String, head: HeadMap, ring: Array, w: Array, curl: float, droop: float,
		thick: float, span := -1.0, steps := 5) -> void:
	var n := ring.size()
	var top_rows: Array = []
	var bot_rows: Array = []
	for k in steps + 1:
		var s := float(k) / steps
		var top_r: Array = []
		var bot_r: Array = []
		for j in n:
			var ph := float(j) / n * TAU
			var base: Vector3 = ring[j]
			var o := Vector3(base.x - head.c.x, 0, base.z - head.c.z).normalized()
			var f := sin(ph)
			var width := lerpf(float(w[1]), float(w[0]), maxf(f, 0.0)) if f >= 0.0 else lerpf(float(w[1]), float(w[2]), -f)
			var lim := 1.0
			if span > 0.0:
				var off := absf(wrapf(ph - PI * 0.5, -PI, PI))
				if off > span:
					width = 0.0
				else:
					lim = cos(off / span * PI * 0.5)
					width *= pow(lim, 0.5)
			var side := absf(cos(ph))
			var p := base + o * width * s
			p.y += curl * side * side * pow(s, 1.5) - droop * (1.0 - side) * s * s
			if span > 0.0:
				p.y -= droop * pow(off_of(ph), 2.0) * s
			top_r.append(p)
			bot_r.append(p - Vector3(0, thick, 0))
		top_rows.append(top_r)
		bot_rows.append(bot_r)
	buf.grid(mat, top_rows, span <= 0.0, Vector2(6, 1))
	var rev: Array = []
	for r: Array in bot_rows:
		var rr := r.duplicate()
		rr.reverse()
		rev.append(rr)
	buf.grid(mat, rev, span <= 0.0, Vector2(6, 1))
	buf.grid(mat, [top_rows[steps], bot_rows[steps]], span <= 0.0, Vector2(6, 0.1))


static func off_of(ph: float) -> float:
	return absf(wrapf(ph - PI * 0.5, -PI, PI)) / PI


static func _cap(buf: Buf, head: HeadMap, s: Dictionary) -> void:
	var rows := _shell(head, s.band_deg, float(s.clear_m), float(s.lift_m))
	buf.grid("fabric", rows, true, Vector2(6, 2))
	var last: Array = rows[rows.size() - 1]
	_hem(buf, "fabric", head, last, 0.002, 0.006)
	_brim(buf, "fabric", head, last, [float(s.visor_m), 0.0, 0.0], 0.0, float(s.visor_droop_m), 0.005,
		deg_to_rad(float(s.visor_span_deg)))
	var top: Vector3 = rows[0][0]
	_blob(buf, "fabric", top + Vector3(0, 0.002, 0), Vector3(0.009, 0.005, 0.009))  # button


static func _beanie(buf: Buf, head: HeadMap, s: Dictionary) -> void:
	var rows := _shell(head, s.band_deg, float(s.clear_m), float(s.lift_m), 12, 64)
	buf.grid("knit", rows, true, Vector2(28, 4))
	# folded cuff: a thicker band over the bottom of the shell
	var deg: Array = s.band_deg
	var cuff_rows: Array = []
	for i in 4:
		var ring: Array = []
		for j in 64:
			var ph := float(j) / 64 * TAU
			var th := band(ph, deg) - deg_to_rad(float(s.cuff_deg)) * (1.0 - i / 3.0)
			ring.append(head.point(th, ph, float(s.clear_m) + float(s.cuff_m) * sin(PI * (0.15 + 0.7 * i / 3.0))))
		cuff_rows.append(ring)
	buf.grid("knit", cuff_rows, true, Vector2(28, 1))
	_hem(buf, "knit", head, cuff_rows[3], -0.006, 0.002)


static func _hard_hat(buf: Buf, head: HeadMap, s: Dictionary) -> void:
	var rows := _shell(head, s.band_deg, float(s.clear_m), float(s.lift_m))
	buf.grid("plastic", rows, true)
	var last: Array = rows[rows.size() - 1]
	_brim(buf, "plastic", head, last, s.brim_m, 0.0, 0.01, 0.006)
	# ridge front to back over the top
	var ridge: Array = []
	for i in 10:
		var t := float(i) / 9.0
		var ph := PI * 0.5 if t < 0.5 else PI * 1.5
		var th := lerpf(band(PI * 0.5, s.band_deg) * 0.9, 0.0, t * 2.0) if t < 0.5 else lerpf(0.0, band(PI * 1.5, s.band_deg) * 0.9, (t - 0.5) * 2.0)
		ridge.append(head.point(maxf(th, 0.01), ph, float(s.clear_m) + float(s.lift_m) * (1.0 - pow(th / 1.6, 2.0)) + 0.004))
	_tube(buf, "plastic", ridge, 0.009, 6, Vector3.ZERO, 0.7)
	# inner headband strap so the hat doesn't look hollow from below
	var hb: Array = []
	for j in 48:
		var ph := float(j) / 48 * TAU
		hb.append(head.point(band(ph, s.band_deg) - 0.05, ph, 0.004))
	var hb2: Array = []
	for p: Vector3 in hb:
		hb2.append(p - Vector3(0, 0.02, 0))
	buf.grid("strap", [hb, hb2], true)


static func _cowboy(buf: Buf, head: HeadMap, s: Dictionary) -> void:
	var deg: Array = s.band_deg
	var clear := float(s.clear_m)
	var nphi := 48
	var base: Array = []
	for j in nphi:
		var ph := float(j) / nphi * TAU
		base.append(head.point(band(ph, deg), ph, clear))
	var ctr := Vector3(head.c.x, 0, head.c.z)
	var top_y := head.box.end.y + float(s.crown_m)
	var rows: Array = [base]
	for i in range(1, 7):  # walls
		var t := i / 6.0
		var ring: Array = []
		for j in nphi:
			var bp: Vector3 = base[j]
			var hp := Vector3(bp.x, 0, bp.z)
			var q := ctr + (hp - ctr) * (1.0 - float(s.taper) * t)
			var ph := float(j) / nphi * TAU
			var pinch := float(s.pinch_m) * pow(maxf(sin(ph), 0.0), 3.0) * t * t  # pinched front
			q += (ctr - q).normalized() * pinch
			ring.append(Vector3(q.x, lerpf(bp.y, top_y, t), q.z))
		rows.append(ring)
	var wall_top: Array = rows[rows.size() - 1]
	for i in range(1, 5):  # top with a crease front to back
		var t := i / 4.0
		var ring: Array = []
		for j in nphi:
			var wp: Vector3 = wall_top[j]
			var q := Vector3(head.c.x, 0, head.c.z).lerp(Vector3(wp.x, 0, wp.z), 1.0 - t * 0.85)
			var dx := absf(q.x - head.c.x)
			ring.append(Vector3(q.x, top_y + 0.006 * (1.0 - t) - float(s.crease_m) * exp(-pow(dx / 0.03, 2.0)) * t, q.z))
		rows.append(ring)
	buf.grid("felt", rows, true, Vector2(8, 2))
	# hat band ribbon round the bottom of the crown
	var r0: Array = []
	var r1: Array = []
	for j in nphi:
		var bp: Vector3 = rows[0][j]
		var o := Vector3(bp.x - head.c.x, 0, bp.z - head.c.z).normalized()
		r0.append(bp + o * 0.003)
		r1.append(bp + o * 0.003 + Vector3(0, 0.022, 0))
	buf.grid("ribbon", [r1, r0], true, Vector2(8, 0.2))
	_brim(buf, "felt", head, base, s.brim_m, float(s.curl_m), float(s.droop_m), 0.006, -1.0, 6)


static func _bandana(buf: Buf, head: HeadMap, s: Dictionary) -> void:
	var rows := _shell(head, s.band_deg, float(s.clear_m), 0.0, 12, 56)
	buf.grid("fabric", rows, true, Vector2(5, 3))
	_hem(buf, "fabric", head, rows[rows.size() - 1], 0.003, 0.002)
	var knot := head.point(band(PI * 1.5, s.band_deg) - 0.08, PI * 1.5, float(s.clear_m) + 0.012)
	_blob(buf, "fabric", knot, Vector3(0.022, 0.016, 0.014))
	for side: float in [-1.0, 1.0]:  # the two tails hanging from the knot
		var pts: Array = []
		for k in 6:
			var t := k / 5.0
			pts.append(knot + Vector3(side * (0.01 + 0.025 * t), -0.11 * t, -0.012 - 0.025 * t * t))
		_ribbon(buf, "fabric", pts, 0.034 - 0.012, Vector3(0, 0, -1), 0.003)


static func _goggles(buf: Buf, head: HeadMap, s: Dictionary) -> void:
	var deg: Array = s.band_deg
	var half := deg_to_rad(float(s.strap_deg)) * 0.5
	var clear := float(s.clear_m)
	var r0: Array = []
	var r1: Array = []
	for j in 56:
		var ph := float(j) / 56 * TAU
		var th := band(ph, deg)
		r0.append(head.point(th - half, ph, clear))
		r1.append(head.point(th + half, ph, clear))
	buf.grid("strap", [r0, r1], true, Vector2(12, 1))
	var lens_r := float(s.lens_r_m)
	for side: float in [-1.0, 1.0]:
		var ph := PI * 0.5 - side * float(s.lens_apart_rad)
		var at := head.point(band(ph, deg), ph, clear + 0.004)
		var n := (at - head.c).normalized()
		var cup: Array = []
		for k in 3:
			cup.append(at + n * (k * 0.009))
		_tube(buf, "metal", cup, lens_r, 14, n, 1.0, true)
		_disc(buf, "glass", at + n * 0.019, n, lens_r * 0.82)
	var a := head.point(band(PI * 0.5, deg), PI * 0.5 - float(s.lens_apart_rad) * 0.45, clear + 0.012)
	var b := head.point(band(PI * 0.5, deg), PI * 0.5 + float(s.lens_apart_rad) * 0.45, clear + 0.012)
	_tube(buf, "metal", [a, b], 0.004, 6, Vector3.ZERO, 1.0)


static func _backpack(buf: Buf, bm: BodyMap, s: Dictionary) -> void:
	var w := float(s.size_m[0])
	var h := float(s.size_m[1])
	var d := float(s.size_m[2])
	var top := bm.neck_y - float(s.below_neck_m)
	var bot := top - h
	var zc := INF
	for xi in 7:
		for yi in 7:
			var z := bm.back(-w * 0.35 + xi * w * 0.7 / 6.0, bot + 0.05 + yi * (h - 0.1) / 6.0)
			if not is_nan(z):
				zc = minf(zc, z)
	if zc == INF:
		zc = -0.12
	var centre := Vector3(0, (top + bot) * 0.5, zc - d * 0.5 - 0.005)
	_rounded_box(buf, "fabric", centre, Vector3(w, h, d) * 0.5, 0.28)
	_rounded_box(buf, "fabric_dark", centre + Vector3(0, -h * 0.22, -d * 0.5 - 0.02), Vector3(w * 0.36, h * 0.2, 0.03), 0.3)
	_rounded_box(buf, "fabric_dark", centre + Vector3(0, h * 0.38, -0.008), Vector3(w * 0.51, h * 0.15, d * 0.53), 0.35)
	var ends: Array = []
	for side: float in [-1.0, 1.0]:  # shoulder straps: up the back, over the shoulder, down the chest
		var x := side * float(s.strap_x_m)
		var pts: Array = []
		var y_top := minf(bm.top_at(x), bm.neck_y + 0.02)
		for k in 5:
			var y := lerpf(top - 0.02, y_top - 0.02, k / 4.0)
			var z := bm.back(x, y)
			pts.append(Vector3(x, y, (z if not is_nan(z) else zc) - 0.007))
		for k in range(1, 6):  # over the shoulder
			var t := k / 6.0
			var zb := bm.back(x, y_top - 0.02)
			var zf := bm.front(x, y_top - 0.02)
			if is_nan(zb) or is_nan(zf):
				zb = zc
				zf = 0.08
			pts.append(Vector3(x, y_top + 0.004 + sin(t * PI) * 0.012, lerpf(zb, zf, t)))
		var y_end := bm.neck_y - float(s.strap_front_m)
		for k in 6:
			var y := lerpf(y_top - 0.02, y_end, k / 5.0)
			var z := bm.front(x, y)
			pts.append(Vector3(x * (1.0 + 0.25 * k / 5.0), y, (z if not is_nan(z) else 0.1) + 0.008))
		_ribbon(buf, "strap", pts, float(s.strap_w_m), Vector3.ZERO, 0.006, bm)
		ends.append(pts[pts.size() - 2])
	if ends.size() == 2:  # sternum strap across the chest with a buckle
		var a: Vector3 = ends[0]
		var b: Vector3 = ends[1]
		var row: Array = []
		for k in 7:
			var t := k / 6.0
			var p := a.lerp(b, t)
			var z := bm.front(p.x, p.y)
			row.append(Vector3(p.x, p.y, maxf(p.z, (z if not is_nan(z) else p.z)) + 0.01))
		_ribbon(buf, "strap", row, 0.02, Vector3(0, 0, 1), 0.004)
		_rounded_box(buf, "metal", a.lerp(b, 0.5) + Vector3(0, 0, 0.018), Vector3(0.02, 0.013, 0.005), 0.3)


static func _bandolier(buf: Buf, bm: BodyMap, s: Dictionary) -> void:
	var a := Vector2(-float(s.shoulder_x_m), minf(bm.top_at(-float(s.shoulder_x_m)), bm.neck_y + 0.02))
	var b := Vector2(float(s.hip_x_m), bm.hip_y + float(s.hip_up_m))
	var front: Array = []
	var back_: Array = []
	for k in 14:
		var t := k / 13.0
		var p := a.lerp(b, t)
		var zf := bm.front(p.x, p.y)
		var zb := bm.back(p.x, p.y)
		if is_nan(zf) or is_nan(zb):
			continue
		front.append(Vector3(p.x, p.y, zf + 0.004))
		back_.append(Vector3(p.x, p.y, zb - 0.004))
	if front.size() < 3:
		return
	front = _smooth_z(front)
	back_ = _smooth_z(back_)
	var loop: Array = []
	var f0: Vector3 = front[0]
	var b0: Vector3 = back_[0]
	for k in range(4, 0, -1):  # over the shoulder from the back
		var t := k / 5.0
		loop.append(Vector3(f0.x, f0.y + sin(t * PI) * 0.014 + 0.006, lerpf(f0.z, b0.z, t)))
	loop.append_array(front)
	var fl: Vector3 = front[front.size() - 1]
	var bl: Vector3 = back_[back_.size() - 1]
	var hw := maxf(bm.half_width(fl.y) + 0.006, absf(fl.x) + 0.01)
	for k in range(1, 5):  # round the side of the waist
		var t := k / 5.0
		loop.append(Vector3(lerpf(fl.x, hw, sin(t * PI)), fl.y, lerpf(fl.z, bl.z, t)))
	var rb := back_.duplicate()
	rb.reverse()
	loop.append_array(rb)
	_ribbon(buf, "leather", loop, float(s.width_m), Vector3.ZERO, 0.005, bm, true)
	var n := front.size()
	for k in range(int(n * 0.2), int(n * 0.75)):  # brass shells across the front run
		var p: Vector3 = front[k]
		var q: Vector3 = front[mini(k + 1, n - 1)]
		var along := (q - p).normalized()
		var across := Vector3(0, 0, 1).cross(along).normalized()
		for m in 2:
			var c := p.lerp(q, m * 0.5) + Vector3(0, 0, 0.009)
			_tube(buf, "brass", [c - across * 0.018, c + across * 0.018], 0.0055, 8, Vector3.ZERO, 1.0, true)


static func _scarf(buf: Buf, bm: BodyMap, s: Dictionary) -> void:
	var nk := bm.neck
	var thick := float(s.thick_m)
	for layer in 2:
		var y := bm.neck_y + float(s.low_m) + layer * thick * 1.05
		var pts: Array = []
		for j in 25:
			var a := float(j) / 24.0 * TAU
			var wob := 1.0 + 0.06 * sin(a * 3.0 + layer * 1.7)
			pts.append(Vector3(nk.x + cos(a) * (nk.z + thick * 0.8) * wob, y + 0.006 * sin(a * 2.0 + layer) - 0.012 * maxf(sin(a), 0.0),
				nk.y + sin(a) * (nk.w + thick * 0.8) * wob))
		_tube(buf, "knit", pts, thick, 10, Vector3.ZERO, 1.0)
	var knot := Vector3(nk.x + 0.02, bm.neck_y + float(s.low_m) - 0.005, nk.y + nk.w + thick * 1.6)
	_blob(buf, "knit", knot, Vector3(0.03, 0.026, 0.02))
	for side: float in [-1.0, 1.0]:  # the two ends down the chest
		var pts: Array = []
		for k in 7:
			var t := k / 6.0
			var x := knot.x + side * (0.012 + 0.02 * t)
			var y := knot.y - float(s.ends_m) * t
			var z := bm.front(x, y)
			pts.append(Vector3(x, y, (z if not is_nan(z) else knot.z) + 0.016 + 0.006 * side))
		_ribbon(buf, "knit", pts, 0.06, Vector3(0, 0, 1), 0.01)


# --- primitives in frame / head space ---------------------------------------------------------------------------

# The points with z averaged over each one's neighbours (a strap lying over the coarse torso map without bumps).
static func _smooth_z(pts: Array) -> Array:
	var out: Array = []
	for i in pts.size():
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[i]
		var c: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		out.append(Vector3(b.x, b.y, maxf(b.z, (a.z + b.z + c.z) / 3.0) if b.z > 0.0 else minf(b.z, (a.z + b.z + c.z) / 3.0)))
	return out

# A flat strip along `pts`, `width` wide, `thick` thick, lying on the surface: its face normal is `normal`, or (when
# ZERO) the horizontal direction out of the body (BodyMap) / the bend of the path.
static func _ribbon(buf: Buf, mat: String, pts: Array, width: float, normal: Vector3, thick: float, bm: BodyMap = null,
		closed := false) -> void:
	var n := pts.size()
	if n < 2:
		return
	var l0: Array = []
	var l1: Array = []
	var l2: Array = []
	var l3: Array = []
	for i in n:
		var p: Vector3 = pts[i]
		var prev: Vector3 = pts[(i - 1 + n) % n] if (closed or i > 0) else p
		var next: Vector3 = pts[(i + 1) % n] if (closed or i < n - 1) else p
		var tng := (next - prev).normalized()
		var nrm := normal
		if nrm == Vector3.ZERO:
			nrm = Vector3(p.x * 0.6, 0, p.z - (((bm.front(p.x, p.y) + bm.back(p.x, p.y)) * 0.5) if bm and not is_nan(bm.front(p.x, p.y)) else 0.0))
			if absf(tng.y) < 0.35 and bm and p.y > bm.neck_y - 0.12:  # over the top of the shoulder: face up
				nrm += Vector3(0, 0.8, 0)
			nrm = nrm.normalized()
		var side := tng.cross(nrm).normalized() * width * 0.5
		l0.append(p - side)
		l1.append(p + side)
		l2.append(p + side + nrm * thick)
		l3.append(p - side + nrm * thick)
	buf.grid(mat, [l3, l2], closed, Vector2(1, float(n) * 0.3))
	buf.grid(mat, [l1, l0], closed, Vector2(1, float(n) * 0.3))
	buf.grid(mat, [l2, l1], closed, Vector2(0.2, float(n) * 0.3))
	buf.grid(mat, [l0, l3], closed, Vector2(0.2, float(n) * 0.3))


# A round tube along `pts`; `fixed_axis` set = a straight cup / cylinder whose ends are capped when `caps`.
static func _tube(buf: Buf, mat: String, pts: Array, r: float, sides: int, fixed_axis: Vector3, taper := 1.0,
		caps := false) -> void:
	var rings: Array = []
	var n := pts.size()
	for i in n:
		var p: Vector3 = pts[i]
		var tng := fixed_axis
		if tng == Vector3.ZERO:
			var a: Vector3 = pts[maxi(i - 1, 0)]
			var b: Vector3 = pts[mini(i + 1, n - 1)]
			tng = (b - a).normalized()
		var ref := Vector3.UP if absf(tng.y) < 0.9 else Vector3.RIGHT
		var u := tng.cross(ref).normalized()
		var v := tng.cross(u).normalized()
		var rr := r * lerpf(taper, 1.0, sin(PI * i / maxf(n - 1, 1))) if taper != 1.0 else r
		var ring: Array = []
		for k in sides:
			var a2 := float(k) / sides * TAU
			ring.append(p + (u * cos(a2) + v * sin(a2)) * rr)
		rings.append(ring)
	buf.grid(mat, rings, true, Vector2(1, 1))
	if caps:
		for e in [0, n - 1]:
			var ring: Array = rings[e]
			var cen: Vector3 = pts[e]
			for k in sides:
				var a: Vector3 = ring[k]
				var b: Vector3 = ring[(k + 1) % sides]
				if e == 0:
					buf.tri(mat, cen, b, a, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
				else:
					buf.tri(mat, cen, a, b, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)


static func _disc(buf: Buf, mat: String, c: Vector3, n: Vector3, r: float) -> void:
	var ref := Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT
	var u := n.cross(ref).normalized()
	var v := n.cross(u).normalized()
	for k in 16:
		var a := float(k) / 16 * TAU
		var b := float(k + 1) / 16 * TAU
		buf.tri(mat, c, c + (u * cos(b) + v * sin(b)) * r, c + (u * cos(a) + v * sin(a)) * r,
			Vector2(0.5, 0.5), Vector2(0.5 + cos(b) * 0.5, 0.5 + sin(b) * 0.5), Vector2(0.5 + cos(a) * 0.5, 0.5 + sin(a) * 0.5))


static func _blob(buf: Buf, mat: String, c: Vector3, r: Vector3) -> void:
	var rows: Array = []
	for i in 7:
		var th := PI * i / 6.0
		var ring: Array = []
		for j in 10:
			var ph := TAU * j / 10.0
			ring.append(c + Vector3(sin(th) * cos(ph) * r.x, cos(th) * r.y, sin(th) * sin(ph) * r.z))
		rows.append(ring)
	buf.grid(mat, rows, true)


# A box with rounded edges (superellipsoid, `round` 0 = box .. 1 = ellipsoid) of half extents `e`.
static func _rounded_box(buf: Buf, mat: String, c: Vector3, e: Vector3, rnd: float) -> void:
	var rows: Array = []
	var ex := maxf(rnd, 0.05)
	for i in 13:
		var th := PI * i / 12.0
		var ring: Array = []
		for j in 24:
			var ph := TAU * j / 24.0
			var st := sin(th)
			var ct := cos(th)
			var sp := sin(ph)
			var cp := cos(ph)
			var f := func(x: float) -> float: return signf(x) * pow(absf(x), ex)
			ring.append(c + Vector3(e.x * f.call(st) * f.call(cp), e.y * f.call(ct), e.z * f.call(st) * f.call(sp)))
		rows.append(ring)
	buf.grid(mat, rows, true, Vector2(3, 3))


# --- materials ------------------------------------------------------------------------------------------------------

static func material(kind: String, tint: Color) -> Material:
	var key := "%s|%s" % [kind, tint.to_html()]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.set_meta("wear_kind", kind)  # session 12-11: re-tinted from the kind (CharacterAnimator._retint)
	match kind:
		"fabric", "fabric_dark":
			m.albedo_color = tint * (0.7 if kind == "fabric_dark" else 1.0)
			m.roughness = 0.92
			_normal(m, "weave", 0.6)
		"knit":
			m.albedo_color = tint
			m.roughness = 0.95
			_normal(m, "ribs", 0.9)
		"felt":
			m.albedo_color = tint * 0.85
			m.roughness = 0.97
			_normal(m, "weave", 0.25)
		"ribbon", "strap":
			m.albedo_color = Color(0.07, 0.065, 0.06)
			m.roughness = 0.75
			_normal(m, "weave", 0.4)
		"plastic":
			m.albedo_color = tint
			m.roughness = 0.38
			m.metallic_specular = 0.6
		"leather":
			m.albedo_color = Color(0.28, 0.17, 0.09)
			m.roughness = 0.62
			_normal(m, "weave", 0.2)
		"brass":
			m.albedo_color = Color(0.72, 0.55, 0.28)
			m.metallic = 0.85
			m.roughness = 0.35
		"metal":
			m.albedo_color = Color(0.35, 0.36, 0.37)
			m.metallic = 0.8
			m.roughness = 0.4
		"glass":
			m.albedo_color = Color(0.08, 0.1, 0.11)
			m.metallic = 0.3
			m.roughness = 0.05
	_mats[key] = m
	return m


static func _normal(m: StandardMaterial3D, name: String, strength: float) -> void:
	if not _tex.has(name):
		var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
		var noise := FastNoiseLite.new()
		noise.frequency = 0.08
		for y in 128:
			for x in 128:
				var h := 0.5
				if name == "ribs":
					h = 0.5 + 0.45 * sin(x / 128.0 * TAU * 8.0) + 0.05 * noise.get_noise_2d(x, y)
				else:  # weave: two crossing thread sets plus fibre noise
					h = 0.5 + 0.18 * sin(x / 128.0 * TAU * 32.0) * sin(y / 128.0 * TAU * 32.0) + 0.15 * noise.get_noise_2d(x * 3.0, y * 3.0)
				img.set_pixel(x, y, Color(h, h, h))
		img.bump_map_to_normal_map(4.0)
		img.generate_mipmaps()
		_tex[name] = ImageTexture.create_from_image(img)
	m.normal_enabled = true
	m.normal_texture = _tex[name]
	m.normal_scale = strength


# Session 12-11 (job 1b, measured by tests/shirt_fit): the whole MakeHuman body of a build (body_<build>.fbx - the
# outfit exports have the skin under the clothes cut away), rest pose: positions, normals and weights by bone name,
# with a 4 cm hash grid for nearest-vertex lookups. Used by tests/shirt_fit to measure tops against the skin.
class BodyRef:
	extends RefCounted
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var bones := PackedStringArray()  # per vertex x per: bone name ("" = none)
	var we := PackedFloat32Array()
	var per := 4
	var grid := {}  # Vector3i -> PackedInt32Array
	const CELL := 0.04

	func nearest(p: Vector3, k: int, out_i: PackedInt32Array, out_d: PackedFloat32Array) -> void:
		out_i.clear()
		out_d.clear()
		var c := Vector3i((p / CELL).floor())
		for ring in 3:
			for dx in range(-ring, ring + 1):
				for dy in range(-ring, ring + 1):
					for dz in range(-ring, ring + 1):
						if maxi(absi(dx), maxi(absi(dy), absi(dz))) != ring:
							continue
						var cell: PackedInt32Array = grid.get(c + Vector3i(dx, dy, dz), PackedInt32Array())
						for j in cell:
							var d := p.distance_to(pos[j])
							if out_i.size() < k:
								out_i.append(j)
								out_d.append(d)
							else:
								var w := 0
								for q in k:
									if out_d[q] > out_d[w]:
										w = q
								if d < out_d[w]:
									out_i[w] = j
									out_d[w] = d
			if out_i.size() >= k and ring >= 1:
				var far := 0.0
				for q in out_d:
					far = maxf(far, q)
				if far <= ring * CELL:
					return


static func body_ref(path: String) -> BodyRef:
	if _refs.has(path):
		return _refs[path]
	var ref := BodyRef.new()
	_refs[path] = ref
	if not ResourceLoader.exists(path):
		return ref
	var inst := (load(path) as PackedScene).instantiate()
	var bmi: MeshInstance3D = inst.find_children("*", "MeshInstance3D", true, false)[0]
	var bskel: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	var xs := _bind_rest(bmi, bskel)
	var names := PackedStringArray()
	for k in bmi.skin.get_bind_count():
		var bn := str(bmi.skin.get_bind_name(k))
		if bn == "" and bmi.skin.get_bind_bone(k) >= 0:
			bn = bskel.get_bone_name(bmi.skin.get_bind_bone(k))
		names.append(bn)
	for si in bmi.mesh.get_surface_count():
		var arr := _arrays(bmi.mesh, si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bo.size() / maxi(v.size(), 1)
		for i in v.size():
			var xf := _skin_xf(xs, bo, we, per, i)
			var idx := ref.pos.size()
			ref.pos.append(xf * v[i])
			ref.nrm.append((xf.basis * n[i]).normalized())
			for j in 4:  # the four heaviest (MakeHuman sorts them)
				var ok := j < per and we[i * per + j] > 0.0
				ref.bones.append(names[bo[i * per + j]] if ok else "")
				ref.we.append(we[i * per + j] if ok else 0.0)
			var c := Vector3i((ref.pos[idx] / BodyRef.CELL).floor())
			if not ref.grid.has(c):
				ref.grid[c] = PackedInt32Array()
			var cell: PackedInt32Array = ref.grid[c]
			cell.append(idx)
			ref.grid[c] = cell
	inst.free()
	return ref
