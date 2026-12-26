# ShirtFit — session 12-11 job 1b: measures how every top fits, per body x outfit x pose, on the CPU from the real
# skinning (skeleton pose x bind pose x weights, the same maths the GPU does). MakeHuman's export deletes the skin
# under the clothes, so the torso is measured against the shirt's own rest-pose shape (MakeHuman fitted it to the
# body there) and the skin that is still there:
#   torso bulge    95th percentile of how far each chest / waist / hip vertex moved outward from its torso frame
#                  (spine bones) since rest - the torso is near rigid, so cloth that balloons out is bulk (<= 1.5 cm)
#   shoulder puff  95th pct of how far each shoulder-cap vertex moved away from its shoulder joint (<= 2.5 cm)
#   sleeve gap     sleeve radius round the upper-arm bone minus the arm skin's radius below the hem (0.3-2.5 cm)
#   hem/trousers   the top's ring size at the hem over the trousers' / shorts' there (never wider: <= 1.10)
# Session 12-11 second pass: the whole body (body_<build>.fbx) is posed with the same skeleton and each top vertex's
# gap off it is measured (chest / waist / hips / shoulder tops, how much it changes posed, and the top's waist width
# over the body's) - the bulge / puff numbers above also count the body's own bending, so they are only reported.
# Poses: rest, idle, run, throw, swing (attack), crouch. Females (avg / heavy x casual / shorts) must pass; males
# (casual / work) are reported for comparison. Results: tests/_look/shirt_fit_<tag>.txt (tag from
# tests/_look/shirt_fit_tag.txt like creator_hitch) and turntables shirt_tt_<body>_<outfit>_<tag>.png (8 angles, idle).
# Depends on: AppearanceRules, CharacterAnimator, data/art/character_models.json cloth_detail (tee / trouser UV rects).
extends Node3D

const TAG_FILE := "res://tests/_look/shirt_fit_tag.txt"
const POSES := ["rest", "idle", "run", "throw", "attack", "crouch"]
const LOOKS := [["female_avg", "casual"], ["female_avg", "shorts"], ["female_heavy", "casual"], ["female_heavy", "shorts"],
	["male_avg", "casual"], ["male_avg", "work"], ["male_heavy", "casual"], ["male_heavy", "work"]]
const LIMITS := {"bulk_m": 0.015, "waist_ratio": 1.10, "flare_m": 0.025, "gap_min_m": 0.003, "gap_max_m": 0.025,
	"body_gap_m": 0.03, "gap_move_m": 0.015, "cap_gap_m": 0.025, "body_width": 1.12}

var lines := PackedStringArray()
var fails := 0
var tag := "before"


func _ready() -> void:
	if FileAccess.file_exists(TAG_FILE) and FileAccess.get_file_as_string(TAG_FILE).strip_edges() == "before done":
		tag = "after"
	get_window().size = Vector2i(480, 640)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.32, 0.34, 0.38)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.6)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 160, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	var rules: Array = CharacterAnimator.model_def("mh_human").get("cloth_detail", [])
	lines.append("off body = gap between the top and the whole MakeHuman body under it (body_<build>.fbx posed with the same skeleton); limits: <= %.1f cm (shoulder tops %.1f), posed - rest <= %.1f cm, waist width / body <= %.2f. Bulge / puff (movement vs the spine frames) only judged when no body." % [LIMITS.body_gap_m * 100, LIMITS.cap_gap_m * 100, LIMITS.gap_move_m * 100, LIMITS.body_width])
	lines.append("shirt fit (%s). limits: torso bulge (95th pct outward move vs rest) <= %.1f cm, shoulder puff (cap away from the joint) <= %.1f cm, sleeve gap %.1f-%.1f cm, hem / trousers <= %.2f" % [
		tag, LIMITS.bulk_m * 100, LIMITS.flare_m * 100, LIMITS.gap_min_m * 100, LIMITS.gap_max_m * 100, LIMITS.waist_ratio])
	for lk: Array in LOOKS:
		var look := AppearanceRules.sanitize({"body": lk[0], "outfit": lk[1], "hair": "short", "hat": "none", "extra": "none"})
		var a := CharacterAnimator.new()
		add_child(a)
		a.set_model(AppearanceRules.model_of(look), false, AppearanceRules.dress(look))
		var female := str(lk[0]).begins_with("female")
		var m := _meshes(a, rules)
		if m.is_empty():
			lines.append("%s/%s: no top found" % lk)
			a.free()
			continue
		var ft: Dictionary = CharacterAnimator.model_def("mh_human").get("fit_top", {"body_from": "outfit_[a-z]+_", "body_to": "body_"})
		m.ref = CharacterFit.body_ref(RegEx.create_from_string(str(ft.body_from)).sub(str(a._def.path), str(ft.body_to)))
		var rest := {}
		for pose: String in POSES:
			if pose == "rest":
				a._skeleton.reset_bone_poses()
			else:
				a._skeleton.reset_bone_poses()
				if pose in ["run", "throw", "attack"]:
					a.one_shot(pose, 10.0 if pose == "run" else 1.5)
				for k in (24 if pose in ["idle", "run", "crouch"] else 20):
					a.update(1.0 / 60.0, false, false, 100.0, false, pose == "crouch")
					await get_tree().process_frame
			var r := _measure(a._skeleton, m)
			if pose == "rest":
				rest = r
			_report("%s/%s %s" % [lk[0], lk[1], pose], r, rest, female and pose != "rest")
		await _turntable(a, cam, "%s_%s" % lk, float(AppearanceRules.dress(look).height_m))
		a.free()
	lines.append("%d failure(s)" % fails)
	var f := FileAccess.open("res://tests/_look/shirt_fit_%s.txt" % tag, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	if tag == "before":
		var t := FileAccess.open(TAG_FILE, FileAccess.WRITE)
		t.store_string("before done")
		t.close()
	get_tree().quit()


# The top (garment vertices on the shirt side of its UV split), the trousers (the other side), the body skin.
func _meshes(a: CharacterAnimator, rules: Array) -> Dictionary:
	var body_re := RegEx.create_from_string(str(AppearanceRules.data().skin_mesh_re))
	var out := {}
	for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.has_meta("slot") or not (mi.mesh is ArrayMesh):
			continue
		if body_re.search(str(mi.name)):
			out.body = mi
			continue
		var mat := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var tex_name := mat.albedo_texture.resource_path.get_file() if mat and mat.albedo_texture else ""
		for rule: Dictionary in rules:
			if not rule.has("b_rect") or RegEx.create_from_string(str(rule.tex_re)).search(tex_name) == null:
				continue
			out.cloth = mi
			out.rect = rule.b_rect
			out.top_is_b = bool(rule.get("top_is_b", false))  # overalls: the shirt is the rect part
			break  # first match, like SurfaceDetail.rule_for ("male_casualsuit01" also matches "female_...")
	return out if out.has("cloth") and out.has("body") else {}


func _posed(mi: MeshInstance3D, skel: Skeleton3D) -> Array:
	var xs: Array = []
	for k in mi.skin.get_bind_count():
		var bone := skel.find_bone(str(mi.skin.get_bind_name(k))) if str(mi.skin.get_bind_name(k)) != "" else mi.skin.get_bind_bone(k)
		xs.append(skel.get_bone_global_pose(bone) * mi.skin.get_bind_pose(k) if bone >= 0 else Transform3D.IDENTITY)
	var arr := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bo.size() / maxi(v.size(), 1)
	var p := PackedVector3Array()
	p.resize(v.size())
	var arm := PackedFloat32Array()  # upper-arm weight (l / r signed: + left, - right)
	arm.resize(v.size())
	for i in v.size():
		p[i] = CharacterFit._skin_xf(xs, bo, we, per, i) * v[i]
		var al := 0.0
		var ar := 0.0
		for j in per:
			var bn := str(mi.skin.get_bind_name(bo[i * per + j])).to_lower()
			if bn.contains("upperarm") or bn.contains("lowerarm"):
				if bn.ends_with("_l"):
					al += we[i * per + j]
				else:
					ar += we[i * per + j]
		arm[i] = al if al >= ar else -ar
	return [p, arm, arr[Mesh.ARRAY_TEX_UV]]


func _measure(skel: Skeleton3D, m: Dictionary) -> Dictionary:
	var c: Array = _posed(m.cloth, skel)
	var b: Array = _posed(m.body, skel)
	var rect: Array = m.rect
	var cp: PackedVector3Array = c[0]
	var carm: PackedFloat32Array = c[1]
	var uv: PackedVector2Array = c[2]
	var top_l := PackedVector3Array()  # packed arrays are values: fill locals, then store
	var arm_l := PackedFloat32Array()
	var pants_l := PackedVector3Array()
	for i in cp.size():
		var inb: bool = uv[i].x >= float(rect[0]) and uv[i].x <= float(rect[2]) and uv[i].y >= float(rect[1]) and uv[i].y <= float(rect[3])
		if inb != bool(m.get("top_is_b", false)):
			pants_l.append(cp[i])
		else:
			top_l.append(cp[i])
			arm_l.append(carm[i])
	var out := {"top": top_l, "top_arm": arm_l, "pants": pants_l}
	_body_gaps(skel, m, out)
	out.frames = {"hips": _frame(skel, "pelvis", "spine_01"), "waist": _frame(skel, "spine_01", "spine_02"),
		"chest": _frame(skel, "spine_03", "neck_01")}
	out.span = [skel.get_bone_global_pose(skel.find_bone("pelvis")).origin, skel.get_bone_global_pose(skel.find_bone("neck_01")).origin]
	for side: String in ["l", "r"]:
		var sgn := 1.0 if side == "l" else -1.0
		var ux := skel.get_bone_global_pose(skel.find_bone("upperarm_" + side))
		var axis := skel.get_bone_global_pose(skel.find_bone("lowerarm_" + side)).origin - ux.origin
		var alen := axis.length()
		axis /= maxf(alen, 1e-5)
		out["joint_" + side] = ux.origin
		var srad := PackedFloat32Array()
		var hem_t := 0.0
		var top: PackedVector3Array = out.top
		var top_arm: PackedFloat32Array = out.top_arm
		for i in top.size():
			if top_arm[i] * sgn < 0.6:
				continue
			var t := (top[i] - ux.origin).dot(axis) / alen
			hem_t = maxf(hem_t, t)
			if t > 0.25 and t < 0.45:
				srad.append(((top[i] - ux.origin) - axis * (top[i] - ux.origin).dot(axis)).length())
		var arad := PackedFloat32Array()
		var bp: PackedVector3Array = b[0]
		var barm: PackedFloat32Array = b[1]
		for i in bp.size():
			if barm[i] * sgn < 0.6:
				continue
			var t := (bp[i] - ux.origin).dot(axis) / alen
			if t > hem_t + 0.02 and t < hem_t + 0.15:
				arad.append(((bp[i] - ux.origin) - axis * (bp[i] - ux.origin).dot(axis)).length())
		out["gap_" + side] = (_median(srad) - _median(arad)) if srad.size() > 4 and arad.size() > 4 else -1.0
	return out


# Per-vertex: how far each torso vertex moved outward from the torso (its region's frame) since the rest pose, how
# far each shoulder-cap vertex moved away from its shoulder joint, and the hem / trouser ring ratio.
func _compare(r: Dictionary, rest: Dictionary) -> Dictionary:
	var top: PackedVector3Array = r.top
	var top0: PackedVector3Array = rest.top
	var arm0: PackedFloat32Array = rest.top_arm
	var span0: Array = rest.span
	var lo := (span0[0] as Vector3).y
	var hi := (span0[1] as Vector3).y
	var o_h := PackedFloat32Array()
	var o_w := PackedFloat32Array()
	var o_c := PackedFloat32Array()
	var cap_l := PackedFloat32Array()
	var cap_r := PackedFloat32Array()
	for i in top.size():
		var a := arm0[i]
		if absf(a) >= 0.15 and absf(a) <= 0.75:  # shoulder cap: distance from its joint
			var sd := "l" if a > 0 else "r"
			var dv: float = top[i].distance_to(r["joint_" + sd]) - top0[i].distance_to(rest["joint_" + sd])
			if a > 0:
				cap_l.append(dv)
			else:
				cap_r.append(dv)
			continue
		if absf(a) > 0.75:
			continue  # sleeve proper: the sleeve gap covers it
		var t := (top0[i].y - lo) / maxf(hi - lo, 0.01)
		var reg := "hips" if t < 0.25 else ("waist" if t < 0.55 else "chest")
		var q0: Vector3 = (rest.frames[reg] as Transform3D).affine_inverse() * top0[i]
		var q1: Vector3 = (r.frames[reg] as Transform3D).affine_inverse() * top[i]
		var dr := Vector2(q1.x, q1.z).length() - Vector2(q0.x, q0.z).length()
		if reg == "hips":
			o_h.append(dr)
		elif reg == "waist":
			o_w.append(dr)
		else:
			o_c.append(dr)
	var out := {"hips": _pct(o_h, 0.95), "waist": _pct(o_w, 0.95), "chest": _pct(o_c, 0.95),
		"cap_l": _pct(cap_l, 0.95), "cap_r": _pct(cap_r, 0.95)}
	# hem vs trousers: radial size round the pelvis axis at the hem height + 3 cm
	var pinv := (r.frames.hips as Transform3D).affine_inverse()
	var hem_y := INF
	var top_arm: PackedFloat32Array = r.top_arm
	for i in top.size():
		if absf(top_arm[i]) < 0.15:
			hem_y = minf(hem_y, (pinv * top[i]).y)
	var tr := PackedFloat32Array()
	var pr := PackedFloat32Array()
	for i in top.size():
		var q := pinv * top[i]
		if absf(top_arm[i]) < 0.15 and absf(q.y - hem_y - 0.03) < 0.03:
			tr.append(Vector2(q.x, q.z).length())
	for p: Vector3 in r.pants:
		var q := pinv * p
		if absf(q.y - hem_y - 0.03) < 0.03:
			pr.append(Vector2(q.x, q.z).length())
	out.waist_ratio = _median(tr) / _median(pr) if tr.size() > 4 and pr.size() > 4 else -1.0
	out.gap_l = r.gap_l
	out.gap_r = r.gap_r
	if r.has("gaps"):  # against the whole body
		var g: PackedFloat32Array = r.gaps
		var g0: PackedFloat32Array = rest.gaps
		var gr := {"chest": PackedFloat32Array(), "waist": PackedFloat32Array(), "hips": PackedFloat32Array(), "cap": PackedFloat32Array()}
		var mv := PackedFloat32Array()
		for i in top.size():
			var a := absf(arm0[i])
			if a > 0.75:
				continue
			var t := (top0[i].y - lo) / maxf(hi - lo, 0.01)
			var reg := "cap" if a >= 0.15 else ("hips" if t < 0.25 else ("waist" if t < 0.55 else "chest"))
			var arr: PackedFloat32Array = gr[reg]
			arr.append(g[i])
			gr[reg] = arr
			mv.append(g[i] - g0[i])
		for reg: String in gr:
			out["g_" + reg] = _pct(gr[reg], 0.95)
		out.g_move = _pct(mv, 0.95)
		var winv := (r.frames.waist as Transform3D).affine_inverse()  # widths side to side at the waist band
		var tx := Vector2(INF, -INF)
		for i in top.size():
			var t := (top0[i].y - lo) / maxf(hi - lo, 0.01)
			if absf(arm0[i]) < 0.15 and t > 0.3 and t < 0.42:
				var x := (winv * top[i]).x
				tx = Vector2(minf(tx.x, x), maxf(tx.y, x))
		var bx := Vector2(INF, -INF)
		var bb: PackedVector3Array = r.body_band
		var bt: PackedFloat32Array = r.body_t
		for j in bb.size():
			if bt[j] > 0.3 and bt[j] < 0.42:
				var x := (winv * bb[j]).x
				bx = Vector2(minf(bx.x, x), maxf(bx.y, x))
		out.body_width = (tx.y - tx.x) / (bx.y - bx.x) if bx.y - bx.x > 0.05 and tx.y > tx.x else -1.0
	return out


# Against the whole body (CharacterFit.body_ref, posed with this skeleton): each top vertex's gap off the skin
# under it (nearest body vertex at rest, along its posed normal), and the top's / body's width at the waist.
func _body_gaps(skel: Skeleton3D, m: Dictionary, out: Dictionary) -> void:
	var ref: CharacterFit.BodyRef = m.ref
	if ref == null or ref.pos.is_empty():
		return
	var top: PackedVector3Array = out.top
	var xf := {}  # bone name -> rest-to-pose
	for b in skel.get_bone_count():
		xf[skel.get_bone_name(b)] = skel.get_bone_global_pose(b) * skel.get_bone_global_rest(b).affine_inverse()
	var pose_of := func(j: int) -> Transform3D:
		var bx := Vector3.ZERO
		var by := Vector3.ZERO
		var bz := Vector3.ZERO
		var o := Vector3.ZERO
		for q in 4:
			var bn := ref.bones[j * 4 + q]
			var w := ref.we[j * 4 + q]
			if bn == "" or w <= 0.0 or not xf.has(bn):
				continue
			var x: Transform3D = xf[bn]
			bx += x.basis.x * w
			by += x.basis.y * w
			bz += x.basis.z * w
			o += x.origin * w
		return Transform3D(Basis(bx, by, bz), o)
	if not m.has("near"):  # first call is the rest pose
		var near := PackedInt32Array()
		var ni := PackedInt32Array()
		var nd := PackedFloat32Array()
		for p: Vector3 in top:
			ref.nearest(p, 1, ni, nd)
			near.append(ni[0] if ni.size() > 0 else -1)
		m.near = near
		var band := PackedInt32Array()  # body torso vertices round the waist (no arms)
		var lo := skel.get_bone_global_rest(skel.find_bone("pelvis")).origin.y
		var hi := skel.get_bone_global_rest(skel.find_bone("neck_01")).origin.y
		for j in ref.pos.size():
			var y := ref.pos[j].y
			if y < lo - 0.05 or y > hi:
				continue
			var armw := 0.0
			for q in 4:
				var bn := ref.bones[j * 4 + q]
				if bn.contains("arm") or bn.contains("hand"):
					armw += ref.we[j * 4 + q]
			if armw < 0.3:
				band.append(j)
		m.band = band
		var bt := PackedFloat32Array()
		for j in band:
			bt.append((ref.pos[j].y - lo) / maxf(skel.get_bone_global_rest(skel.find_bone("neck_01")).origin.y - lo, 0.01))
		m.band_t = bt
	var near: PackedInt32Array = m.near
	var gaps := PackedFloat32Array()
	for i in top.size():
		var j := near[i]
		if j < 0:
			gaps.append(0.0)
			continue
		var x: Transform3D = pose_of.call(j)
		gaps.append((top[i] - x * ref.pos[j]).dot((x.basis * ref.nrm[j]).normalized()))
	out.gaps = gaps
	var body_pts := PackedVector3Array()
	for j in (m.band as PackedInt32Array):
		body_pts.append((pose_of.call(j) as Transform3D) * ref.pos[j])
	out.body_band = body_pts
	out.body_t = m.band_t


func _pct(a: PackedFloat32Array, p: float) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return s[clampi(int(s.size() * p), 0, s.size() - 1)]


# A body frame at `bone`: up toward `child`, side from the right to the left clavicle, forward = side x up.
func _frame(skel: Skeleton3D, bone: String, child: String) -> Transform3D:
	var o := skel.get_bone_global_pose(skel.find_bone(bone)).origin
	var up := (skel.get_bone_global_pose(skel.find_bone(child)).origin - o).normalized()
	var side := skel.get_bone_global_pose(skel.find_bone("clavicle_l")).origin - skel.get_bone_global_pose(skel.find_bone("clavicle_r")).origin
	side = (side - up * side.dot(up)).normalized()
	return Transform3D(Basis(side, up, side.cross(up)), o)


func _width_at(pts: PackedVector3Array, arm: PackedFloat32Array, inv: Transform3D, y: float) -> float:
	var lo := INF
	var hi := -INF
	for i in pts.size():
		if arm.size() > 0 and absf(arm[i]) > 0.3:
			continue
		var q := inv * pts[i]
		if absf(q.y - y) < 0.025:
			lo = minf(lo, q.x)
			hi = maxf(hi, q.x)
	return hi - lo if hi > lo else 0.0


func _median(a: PackedFloat32Array) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return s[s.size() / 2]


func _report(name_: String, r: Dictionary, rest: Dictionary, judge: bool) -> void:
	var c := _compare(r, rest)
	var bad := PackedStringArray()
	if not c.has("g_chest"):  # no body to measure against: judge the movement vs the spine frames
		for reg: String in ["chest", "waist", "hips"]:
			if float(c[reg]) > LIMITS.bulk_m:
				bad.append("%s bulges %.1f cm" % [reg, float(c[reg]) * 100])
		for sd: String in ["l", "r"]:
			if float(c["cap_" + sd]) > LIMITS.flare_m:
				bad.append("shoulder %s puffs %.1f cm" % [sd, float(c["cap_" + sd]) * 100])
	for sd: String in ["l", "r"]:
		var gap := float(c["gap_" + sd])
		if gap >= 0.0 and (gap < LIMITS.gap_min_m or gap > LIMITS.gap_max_m):
			bad.append("sleeve %s gap %.1f cm" % [sd, gap * 100])
	# only without a body to measure against: since D-212 the trousers are cut away under the top, so the ring left
	# there is no longer the waist (the hips' gap off the body says it instead)
	if float(c.waist_ratio) > LIMITS.waist_ratio and not c.has("g_chest"):
		bad.append("hem / trousers %.2f" % c.waist_ratio)
	var gline := ""
	if c.has("g_chest"):
		for reg: String in ["chest", "waist", "hips"]:
			if float(c["g_" + reg]) > LIMITS.body_gap_m:
				bad.append("%s %.1f cm off the body" % [reg, float(c["g_" + reg]) * 100])
		if float(c.g_cap) > LIMITS.cap_gap_m:
			bad.append("shoulder tops %.1f cm off" % [float(c.g_cap) * 100])
		if float(c.g_move) > LIMITS.gap_move_m:
			bad.append("pulls %.1f cm off the body when posed" % [float(c.g_move) * 100])
		if float(c.body_width) > LIMITS.body_width:
			bad.append("waist %.2fx the body" % c.body_width)
		gline = "\n%-26s off body (p95, cm) chest %4.1f waist %4.1f hips %4.1f shoulder %4.1f | posed vs rest %4.1f | waist width / body %.2f" % [
			"", c.g_chest * 100, c.g_waist * 100, c.g_hips * 100, c.g_cap * 100, c.g_move * 100, c.body_width]
	lines.append("%-26s bulge (p95, cm) chest %4.1f waist %4.1f hips %4.1f | shoulder puff %4.1f / %4.1f | sleeve gap %4.1f / %4.1f | hem/trousers %.2f%s" % [
		name_, c.chest * 100, c.waist * 100, c.hips * 100, c.cap_l * 100, c.cap_r * 100, float(c.gap_l) * 100, float(c.gap_r) * 100,
		c.waist_ratio, ("   FAIL: " + ", ".join(bad)) if judge and not bad.is_empty() else ""] + gline)
	if judge and not bad.is_empty():
		fails += 1


func _turntable(a: CharacterAnimator, cam: Camera3D, name_: String, h: float) -> void:
	a._skeleton.reset_bone_poses()
	for k in 24:
		a.update(1.0 / 60.0, false, false, 100.0, false, false)
		await get_tree().process_frame
	var shots: Array[Image] = []
	for i in 8:
		var ang := TAU * i / 8.0
		var off := Vector3(sin(ang), 0.0, -cos(ang)) * 2.6 + Vector3(0, 0.1, 0)
		var at := Vector3(0, h * 0.62, 0)
		cam.transform = Transform3D(Basis.looking_at(-off), at + off)
		cam.current = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		shots.append(get_viewport().get_texture().get_image())
	var w := shots[0].get_width() / 2
	var hgt := shots[0].get_height() / 2
	var sheet := Image.create(w * 4, hgt * 2, false, shots[0].get_format())
	for i in 8:
		var s := shots[i]
		s.resize(w, hgt)
		sheet.blit_rect(s, Rect2i(0, 0, w, hgt), Vector2i((i % 4) * w, (i / 4) * hgt))
	sheet.save_png("res://tests/_look/shirt_tt_%s_%s.png" % [name_, tag])
