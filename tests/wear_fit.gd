# WearFit — session 12-11 job 1c: does every hat / extra fit every body. For each body x outfit, each hat (cap,
# beanie, hard hat, cowboy, bandana) and extra (backpack, bandolier, goggles, scarf) alone, in idle / run / crouch:
#   inside  share of the item's vertices more than 4 mm inside the skin / clothes under it (signed by the nearest
#           posed skin vertex's normal) - limit 2 %
#   deep    99th percentile depth of those (cm) - limit 1.0
#   float   2nd percentile distance from the item to the skin / clothes (cm): how close its nearest part sits -
#           limit 1.5 (a hat's band, a strap, a lens rim should touch)
# Sheets: tests/_look/wear_fit_<body>_<outfit>_<tag>.png (one row per item: front / side / back, idle).
# Results: tests/_look/wear_fit_<tag>.txt (tag from tests/_look/wear_fit_tag.txt: "before done" -> after).
# Depends on: AppearanceRules, CharacterAnimator, data/art/appearance.json (hats, extras, wear_shapes).
extends Node3D

const TAG_FILE := "res://tests/_look/wear_fit_tag.txt"
const LOOKS := [["female_avg", "casual"], ["female_avg", "shorts"], ["female_heavy", "casual"], ["female_heavy", "shorts"],
	["male_avg", "casual"], ["male_avg", "work"], ["male_heavy", "casual"], ["male_heavy", "work"]]
const POSES := ["idle", "run", "crouch"]
const LIMITS := {"inside": 0.02, "deep_m": 0.01, "float_m": 0.015}
const CELL := 0.03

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
	var d := AppearanceRules.data()
	var items: Array = []
	for h: String in d.hats:
		if (d.hats[h] as Dictionary).has("build"):
			items.append(["hat", h])
	for e: String in d.extras:
		if (d.extras[e] as Dictionary).has("build"):
			items.append(["extra", e])
	lines.append("wear fit (%s). limits: inside <= %.0f %% of the item's vertices (> 4 mm in), deep (p99) <= %.1f cm, float (p2 distance to skin / clothes) <= %.1f cm" % [
		tag, LIMITS.inside * 100, LIMITS.deep_m * 100, LIMITS.float_m * 100])
	for lk: Array in LOOKS:
		var a := CharacterAnimator.new()
		a.keep_models = true
		add_child(a)
		var shots: Array = []
		for it: Array in items:
			var look := {"body": lk[0], "outfit": lk[1], "hair": "short", "hat": "none", "extra": "none"}
			look[it[0]] = it[1]
			look = AppearanceRules.sanitize(look)
			a.set_model(AppearanceRules.model_of(look), false, AppearanceRules.dress(look))
			for pose: String in POSES:
				a._skeleton.reset_bone_poses()
				if pose == "run":
					a.one_shot("run", 10.0)
				for k in 24:
					a.update(1.0 / 60.0, false, false, 100.0, false, pose == "crouch")
					await get_tree().process_frame
				_judge("%s/%s %-9s %-6s" % [lk[0], lk[1], it[1], pose], _measure(a))
			a._skeleton.reset_bone_poses()
			for k in 24:
				a.update(1.0 / 60.0, false, false, 100.0, false, false)
				await get_tree().process_frame
			var row: Array = []
			for ang: float in [0.0, PI / 2.0, PI]:
				var off := Vector3(sin(ang), 0.0, -cos(ang)) * 1.3
				var hb := a._skeleton.find_bone("neck_01")
				var at := (a._skeleton.global_transform * a._skeleton.get_bone_global_pose(hb)).origin if hb >= 0 else Vector3(0, 1.4, 0)
				cam.transform = Transform3D(Basis.looking_at(-off), at + off)
				cam.current = true
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				row.append(get_viewport().get_texture().get_image())
			shots.append(row)
		_sheet(shots, "%s_%s" % lk)
		a.free()
	lines.append("%d failure(s)" % fails)
	var f := FileAccess.open("res://tests/_look/wear_fit_%s.txt" % tag, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	if tag == "before":
		var t := FileAccess.open(TAG_FILE, FileAccess.WRITE)
		t.store_string("before done")
		t.close()
	get_tree().quit()


# Item vertices (skeleton space) against the posed skin / clothes (skinned meshes that aren't hair or wear).
func _measure(a: CharacterAnimator) -> Dictionary:
	var skel := a._skeleton
	var to_skel := skel.global_transform.affine_inverse()
	var sp := PackedVector3Array()
	var sn := PackedVector3Array()
	var item := PackedVector3Array()
	for mi: MeshInstance3D in skel.get_parent().find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or mi.mesh == null:
			continue
		if mi.skin != null and not mi.has_meta("slot"):
			var xs: Array = []
			var axes := {}  # bind -> [bone origin, child origin] posed (no child: 10 cm up the bone)
			for k in mi.skin.get_bind_count():
				var bn := str(mi.skin.get_bind_name(k))
				var bone := skel.find_bone(bn) if bn != "" else mi.skin.get_bind_bone(k)
				xs.append(skel.get_bone_global_pose(bone) * mi.skin.get_bind_pose(k) if bone >= 0 else Transform3D.IDENTITY)
				if bone >= 0:
					var g := skel.get_bone_global_pose(bone)
					var kids := skel.get_bone_children(bone)
					var tip := skel.get_bone_global_pose(kids[0]).origin if kids.size() == 1 else g.origin + g.basis.y.normalized() * 0.1
					if kids.size() > 1:  # spine_03 / pelvis: up the middle (neck / spine)
						for kc in kids:
							var kn := skel.get_bone_name(kc).to_lower()
							if kn.contains("neck") or kn.contains("spine"):
								tip = skel.get_bone_global_pose(kc).origin
					axes[k] = [g.origin, tip]
			for si in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(si)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
				var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
				var per := bo.size() / maxi(v.size(), 1)
				for i in v.size():
					var x := CharacterFit._skin_xf(xs, bo, we, per, i)
					var p := x * v[i]
					var nn := (x.basis * n[i]).normalized()
					var hb := 0  # MakeHuman's normals aren't reliably outward (two-sided cloth): point them away
					for j in per:  # from the heaviest bone's segment
						if we[i * per + j] > we[i * per + hb]:
							hb = j
					var seg: Array = axes.get(bo[i * per + hb], [])
					if seg.size() == 2:
						var a0: Vector3 = seg[0]
						var ab: Vector3 = seg[1] - a0
						var t := clampf((p - a0).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
						if nn.dot(p - (a0 + ab * t)) < 0.0:
							nn = -nn
					sp.append(p)
					sn.append(nn)
		elif mi.skin == null and mi.has_meta("gear") and not _is_hair(mi):
			var xf := to_skel * mi.global_transform
			for si in mi.mesh.get_surface_count():
				var v: PackedVector3Array = mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
				var step := maxi(1, v.size() / 4000)
				for i in range(0, v.size(), step):
					item.append(xf * v[i])
	var grid := {}
	for j in sp.size():
		var c := Vector3i((sp[j] / CELL).floor())
		if not grid.has(c):
			grid[c] = PackedInt32Array()
		var cell: PackedInt32Array = grid[c]
		cell.append(j)
		grid[c] = cell
	var depth := PackedFloat32Array()
	var dist := PackedFloat32Array()
	var inside := 0
	for p: Vector3 in item:
		var c := Vector3i((p / CELL).floor())
		var best := -1
		var bd := INF
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				for dz in range(-2, 3):
					for j in (grid.get(c + Vector3i(dx, dy, dz), PackedInt32Array()) as PackedInt32Array):
						var dd := p.distance_squared_to(sp[j])
						if dd < bd:
							bd = dd
							best = j
		if best < 0:
			dist.append(2.0 * CELL)
			continue
		var s := (p - sp[best]).dot(sn[best])
		dist.append(sqrt(bd))
		if s < -0.004:
			inside += 1
			depth.append(-s)
	return {"n": item.size(), "inside": float(inside) / maxf(item.size(), 1.0), "deep": _pct(depth, 0.99),
		"float": _pct(dist, 0.02)}


func _is_hair(mi: MeshInstance3D) -> bool:
	for si in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(si)
		if m != null and m.has_meta("wear_hair"):
			return true
	return false


func _judge(name_: String, r: Dictionary) -> void:
	var bad := PackedStringArray()
	if int(r.n) == 0:
		bad.append("no item mesh")
	else:
		if float(r.inside) > LIMITS.inside:
			bad.append("%.0f %% inside" % [float(r.inside) * 100])
		if float(r.deep) > LIMITS.deep_m:
			bad.append("%.1f cm deep" % [float(r.deep) * 100])
		if float(r.float) > LIMITS.float_m:
			bad.append("floats %.1f cm off" % [float(r.float) * 100])
	lines.append("%s verts %5d  inside %4.1f %%  deep %4.1f cm  float %4.1f cm%s" % [name_, r.n, float(r.inside) * 100,
		float(r.deep) * 100, float(r.float) * 100, ("   FAIL: " + ", ".join(bad)) if not bad.is_empty() else ""])
	if not bad.is_empty():
		fails += 1


func _pct(a: PackedFloat32Array, p: float) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return s[clampi(int(s.size() * p), 0, s.size() - 1)]


func _sheet(shots: Array, name_: String) -> void:
	var w := 160
	var h := 213
	var sheet := Image.create(w * 3, h * shots.size(), false, (shots[0][0] as Image).get_format())
	for r in shots.size():
		for c in 3:
			var s: Image = shots[r][c]
			s.resize(w, h)
			sheet.blit_rect(s, Rect2i(0, 0, w, h), Vector2i(c * w, r * h))
	sheet.save_png("res://tests/_look/wear_fit_%s_%s.png" % [name_, tag])
