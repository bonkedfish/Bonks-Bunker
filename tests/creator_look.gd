# CreatorLook — the character creator's MakeHuman players (D-131): every body + outfit in a row (mixed skins, hair,
# hats, extras) lit like daytime, front / side / back, head close-ups, a walk, and the creator screen itself.
# Tag ("before" / "after") is the export var, so both runs keep their pictures. Logs mesh / surface counts and any
# missing skin weights (a mesh with no bones attached floats in T-pose).
# Results: tests/_look/creator_result_<tag>.txt; creator_<view>_<tag>.png. Depends on: AppearanceRules,
# CharacterAnimator, scripts/ui/character_creator.gd.
extends Node3D

@export var tag := "before"

const LOOKS := [
	{"body": "male_avg", "outfit": "casual", "skin": 0, "height": 5, "hair": "short", "hair_color": 1, "hat": "none", "extra": "none", "accent": 4},
	{"body": "male_avg", "outfit": "work", "skin": 3, "height": 4, "hair": "afro", "hair_color": 0, "hat": "cap", "extra": "backpack", "accent": 8},
	{"body": "male_heavy", "outfit": "casual", "skin": 2, "height": 5, "hair": "slicked", "hair_color": 2, "hat": "none", "extra": "scarf", "accent": 3},
	{"body": "male_heavy", "outfit": "work", "skin": 0, "height": 6, "hair": "none", "hair_color": 0, "hat": "hard_hat", "extra": "none", "accent": 10},
	{"body": "female_avg", "outfit": "casual", "skin": 1, "height": 3, "hair": "long", "hair_color": 3, "hat": "none", "extra": "none", "accent": 1},
	{"body": "female_avg", "outfit": "shorts", "skin": 3, "height": 3, "hair": "ponytail", "hair_color": 0, "hat": "beanie", "extra": "goggles", "accent": 5},
	{"body": "female_heavy", "outfit": "casual", "skin": 2, "height": 2, "hair": "bob", "hair_color": 4, "hat": "none", "extra": "bandolier", "accent": 0},
	{"body": "female_heavy", "outfit": "shorts", "skin": 1, "height": 4, "hair": "short", "hair_color": 5, "hat": "cowboy", "extra": "none", "accent": 2}]
const GAP := 1.1
@export var IDLE_TRY := {}  # look index -> UAL clip played as its idle (comparison runs)

var lines := PackedStringArray()
var cam: Camera3D
var people: Array[CharacterAnimator] = []


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	get_window().size = Vector2i(1600, 900)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.36, 0.34, 0.28)
	ground.material_override = gm
	add_child(ground)
	cam = Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	var t0 := Time.get_ticks_msec()
	for i in LOOKS.size():
		var a := CharacterAnimator.new()
		add_child(a)
		a.position = Vector3((i - (LOOKS.size() - 1) * 0.5) * GAP, 0, 0)
		var extra := AppearanceRules.dress(LOOKS[i])
		if IDLE_TRY.has(i):  # other idle clips to compare (bodies used once in LOOKS, so the retarget cache is theirs)
			var clips: Dictionary = (CharacterAnimator.model_def("mh_human").clips as Dictionary).duplicate()
			clips.idle = IDLE_TRY[i]
			extra.clips = clips
		a.set_model(AppearanceRules.model_of(LOOKS[i]), false, extra)
		people.append(a)
		_describe(i, a)
	lines.append("build %d looks: %d ms" % [LOOKS.size(), Time.get_ticks_msec() - t0])
	var spare := CharacterAnimator.new()  # again, now the files / clips / fits are cached: what a creator click costs
	add_child(spare)
	for i in LOOKS.size():
		var t1 := Time.get_ticks_usec()
		spare.set_model(AppearanceRules.model_of(LOOKS[i]), false, AppearanceRules.dress(LOOKS[i]))
		lines.append("  rebuild %d: %.1f ms" % [i, (Time.get_ticks_usec() - t1) / 1000.0])
	spare.queue_free()
	await _idle(1.5)
	var mid := Vector3(0, 0.95, 0)
	await _probe()
	await _shot("row_front", Vector3(0.5, 1.3, -8.2), mid + Vector3(0.5, 0, 0))  # they face -Z (game forward)
	await _shot("row_side", Vector3(7.5, 1.3, -2.5), mid)
	await _shot("row_back", Vector3(0, 1.3, 6.6), mid)
	for i in [0, 1, 4, 5, 6]:
		var h := people[i].position + Vector3(0, float(AppearanceRules.dress(LOOKS[i]).height_m) - 0.12, 0)
		await _shot("head_%d" % i, h + Vector3(0.25, 0.02, -0.75), h)
		await _shot("headback_%d" % i, h + Vector3(-0.35, 0.1, 0.65), h)
		await _shot("body_%d" % i, people[i].position + Vector3(0.6, 1.1, -2.2), people[i].position + Vector3(0, 0.9, 0))
	# walk: move them all forward (-Z, the way they face) at a walking pace for a bit
	for f in 40:
		for a in people:
			a.position.z -= 4.5 / 60.0
			a.rotation.y = 0.0
		await _idle(1.0 / 60.0)
	await _shot("walk_side", Vector3(6.0, 1.2, people[0].position.z), Vector3(0, 0.95, people[0].position.z))
	await _shot("walk_front", Vector3(0, 1.3, people[0].position.z - 5.5), Vector3(0, 0.95, people[0].position.z))
	for a in people:
		a.queue_free()
	await _creator()
	var f := FileAccess.open("res://tests/_look/creator_result_%s.txt" % tag, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("\n".join(lines))
	get_tree().quit()


# The UAL source rig and the first body's head: which clips there are, where the head bone sits under the skull top.
func _probe() -> void:
	var src := (load("res://assets/characters/ual/UAL1_Standard.glb") as PackedScene).instantiate() as Node3D
	add_child(src)
	src.position = Vector3(people[-1].position.x + GAP, 0, 0)
	var ap := src.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	lines.append("UAL clips: " + ", ".join(ap.get_animation_list()))
	ap.play("Idle")
	var sk := src.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	lines.append("UAL pelvis rest y %.3f; UAL skel xform %s; mh skel xform %s" % [sk.get_bone_global_rest(sk.find_bone("pelvis")).origin.y,
		sk.global_transform, people[0].skeleton().global_transform])
	await _idle(0.5)
	var pairs := [["pelvis", "spine_01"], ["spine_01", "spine_03"], ["spine_03", "neck_01"], ["thigh_l", "calf_l"],
		["calf_l", "foot_l"], ["foot_l", "ball_l"], ["upperarm_l", "lowerarm_l"], ["lowerarm_l", "hand_l"], ["pelvis", "thigh_l"]]
	for pr: Array in pairs:
		var d0 := _dir(sk, pr[0], pr[1])
		var d1 := _dir(people[0].skeleton(), pr[0], pr[1])
		d1 = Vector3(-d1.x, d1.y, -d1.z)  # MakeHuman model is turned 180 about Y
		var r0 := _rest_dir(sk, pr[0], pr[1])
		var r1 := _rest_dir(people[0].skeleton(), pr[0], pr[1])
		lines.append("%s->%s posed UAL %s MH(turned) %s angle %.0f deg | rest UAL %s MH %s" % [pr[0], pr[1], d0, d1,
			rad_to_deg(d0.angle_to(d1)), r0, r1])
	for i in [0, 4]:
		var a := people[i]
		var s := a.skeleton()
		var hb := ArmIK.bone(s, "Head")
		var hy := (s.global_transform * s.get_bone_global_pose(hb)).origin.y
		var top := -INF
		for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
			if str(mi.name).begins_with("outfit_"):
				top = (mi.global_transform * mi.get_aabb()).end.y
		var bones := PackedStringArray()
		for b in s.get_bone_count():
			bones.append(s.get_bone_name(b))
		for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
			if mi.skin != null:
				lines.append("  %s head-local box %s" % [mi.name, _head_box(mi, s)])
		var hair_from := str(AppearanceRules.dress(LOOKS[i]).parts[0].from) if not (AppearanceRules.dress(LOOKS[i]).parts as Array).is_empty() else ""
		if hair_from != "":
			var hs := (load(hair_from) as PackedScene).instantiate()
			add_child(hs)
			var hsk := hs.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
			var hhb := ArmIK.bone(hsk, "Head")
			lines.append("  hair file %s: skel global %s head rest %s (target head rest %s)" % [hair_from.get_file(),
				hsk.global_transform, hsk.get_bone_global_rest(hhb).origin, s.get_bone_global_rest(hb).origin])
			for mi: MeshInstance3D in hs.find_children("*", "MeshInstance3D", true, false):
				lines.append("    %s head-local box %s" % [mi.name, _head_box(mi, hsk)])
			hs.queue_free()
		lines.append("%d head bone y %.3f, body top %.3f (rest aabb), skel scale %s; bones: %s" % [i, hy, top,
			s.global_transform.basis.get_scale(), ", ".join(bones)])


# AABB, in the head bone's own space, of the vertices of `mi` mostly weighted to the head bone (skin bind space).
func _head_box(mi: MeshInstance3D, skel: Skeleton3D) -> AABB:
	var box := AABB()
	var first := true
	if mi.skin == null or mi.mesh == null:
		return box
	var hb := -1
	for k in mi.skin.get_bind_count():
		var bn := str(mi.skin.get_bind_name(k))
		if bn == "":
			bn = skel.get_bone_name(mi.skin.get_bind_bone(k))
		if bn.to_lower() == "head":
			hb = k
	if hb < 0:
		return box
	var bind := mi.skin.get_bind_pose(hb)
	for si in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bo.size() / maxi(v.size(), 1)
		for i in v.size():
			var w := 0.0
			for j in per:
				if bo[i * per + j] == hb:
					w += we[i * per + j]
			if w > 0.6:
				var p := bind * v[i]
				if first:
					box = AABB(p, Vector3.ZERO)
					first = false
				else:
					box = box.expand(p)
	return box


func _dir(s: Skeleton3D, a: String, b: String) -> Vector3:
	var pa := s.global_transform * s.get_bone_global_pose(ArmIK.bone(s, a)).origin
	var pb := s.global_transform * s.get_bone_global_pose(ArmIK.bone(s, b)).origin
	return (pb - pa).normalized().snappedf(0.01)


func _rest_dir(s: Skeleton3D, a: String, b: String) -> Vector3:
	return (s.get_bone_global_rest(ArmIK.bone(s, b)).origin - s.get_bone_global_rest(ArmIK.bone(s, a)).origin).normalized().snappedf(0.01)


func _describe(i: int, a: CharacterAnimator) -> void:
	if i == 5:  # where on the body are the triangles inside the hide box (or its v-flip)?
		for mi: MeshInstance3D in a.find_children("outfit_*", "MeshInstance3D", true, false):
			var arr := mi.mesh.surface_get_arrays(0)
			var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var box := AABB()
			var flip := AABB()
			var n := 0
			var nf := 0
			for k in uv.size():
				if uv[k].x > 0.34 and uv[k].x < 0.445:
					if uv[k].y > 0.645 and uv[k].y < 0.75:
						box = AABB(v[k], Vector3.ZERO) if n == 0 else box.expand(v[k])
						n += 1
					if uv[k].y > 0.25 and uv[k].y < 0.355:
						flip = AABB(v[k], Vector3.ZERO) if nf == 0 else flip.expand(v[k])
						nf += 1
			lines.append("hide box: %d verts at %s; v-flipped: %d verts at %s" % [n, box, nf, flip])
	var s := "%d %s/%s:" % [i, LOOKS[i].body, LOOKS[i].outfit]
	for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible:
			continue
		var unskinned := mi.skin == null and mi.get_parent() is Skeleton3D
		var verts := 0
		if mi.mesh:
			for si in mi.mesh.get_surface_count():
				verts += (mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var mat := mi.get_active_material(0)
		var tris: int = (mi.mesh as ArrayMesh).surface_get_array_index_len(0) / 3 if mi.mesh is ArrayMesh else 0
		s += " [%s %dv %dt %s%s]" % [mi.name, verts, tris, mat.get_class() if mat else "nomat", " UNSKINNED" if unskinned else ""]
	lines.append(s)


func _idle(sec: float) -> void:
	var left := sec
	while left > 0.0:
		var d := get_process_delta_time()
		for a in people:
			if is_instance_valid(a):
				a.update(d, false, false, 100.0, false, false)
		await get_tree().process_frame
		left -= maxf(d, 0.001)


func _shot(name: String, from: Vector3, to: Vector3) -> void:
	cam.transform = Transform3D(Basis.looking_at(to - from), from)
	cam.current = true
	await _idle(0.15)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tests/_look/creator_%s_%s.png" % [name, tag])


func _creator() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var c: Control = load("res://scripts/ui/character_creator.gd").new()
	layer.add_child(c)
	c.open(self, "Tester", LOOKS[4])
	for k in 60:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tests/_look/creator_screen_%s.png" % tag)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
