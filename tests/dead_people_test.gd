# DeadPeopleTest - D-214 the dead people of Kearney (assets/characters/dead): each dead_* model loads with its real
# clips, stands 2.0 - 2.4 m, stays inside the budget (2 surfaces, <= 16k triangles, LODs, 2 shared materials), carries
# the bones that walking, ragdoll, twitch and crawl look for, and rolls the same look (tones, hair, hat, hands) for the
# same seed on every peer but different ones for different seeds. Works headless.
# Run: Godot --headless --path . res://tests/dead_people_test.tscn   Result: tests/_look/dead_people_test.txt
# Depends on: CharacterAnimator, ZombieLook, EyeShine, HumanoidRetarget, enemies.json, zombie_look.json, scare.json.
extends Node3D

const BONES := ["pelvis", "spine_03", "neck_01", "head", "upperarm_l", "lowerarm_r", "hand_l", "thigh_l", "calf_r", "foot_l", "ball_r"]

var lines := PackedStringArray()
var fails := 0


func _ready() -> void:
	var models: Dictionary = DataLoader.load_json(CharacterAnimator.DATA_PATH).models
	var enemies := DataLoader.load_json("res://data/enemies/enemies.json")
	var eyes: Dictionary = DataLoader.load_json("res://data/tuning/scare.json").eyes
	var used := {}
	for id: String in enemies:
		if enemies[id] is Dictionary:
			for m: String in enemies[id].get("models", []):
				used[m] = true
				_check(models.has(m), "%s: model %s exists" % [id, m])
	var set_def: Dictionary = DataLoader.load_json(CharacterAnimator.DATA_PATH).anim_sets.mixamo_zombie
	for id: String in models:
		if not id.begins_with("dead_"):
			continue
		_check(used.has(id) or id == "dead_bloater", "%s is used by an enemy" % id)  # the heavy man: made, not in use (D-113)
		_check((ZombieLook.data().people as Dictionary).has(id), "%s has a parts entry in zombie_look.json" % id)
		_check((eyes.at as Dictionary).has(id), "%s has its eyes in scare.json" % id)
		var a := CharacterAnimator.new()
		add_child(a)
		_check(a.set_model(id) and a._model_id == id, "%s loads (not a fallback)" % id)
		var h := a.height_m()
		_check(h >= 2.0 and h <= 2.4, "%s is %.2f m" % [id, h])
		var skel := a.skeleton()
		var have := {}
		for i in skel.get_bone_count():
			have[HumanoidRetarget.canon(skel.get_bone_name(i))] = true
		for b: String in BONES:
			_check(have.has(b), "%s has the bone %s" % [id, b])
		for clip: String in set_def.files:
			_check(a.clip_length(clip) > 0.0, "%s has the clip %s" % [id, clip])
		var look := ZombieLook.dress(a)
		var tris := 0
		var surfaces := 0
		var lods := 0
		for mi in look:
			for s in mi.mesh.get_surface_count():
				surfaces += 1
				tris += (mi.mesh as ArrayMesh).surface_get_array_index_len(s) / 3
				lods += (RenderingServer.mesh_get_surface(mi.mesh.get_rid(), s).get("lods", []) as Array).size()
				_check(mi.get_surface_override_material(s) is ShaderMaterial, "%s wears the zombie shader" % id)
		_check(surfaces <= 2 and tris <= 16000 and lods >= 2 * surfaces, "%s: %d surfaces, %d triangles, %d LODs" % [id, surfaces, tris, lods])
		_check(EyeShine.attach(skel, eyes, id) != null, "%s has eye glints" % id)
		var first := _roll(look, 7)
		var kinds := {}
		for sd in 40:
			kinds[_roll(look, sd)[0]] = true
		_check(_roll(look, 7) == first, "%s: the same seed gives the same look" % id)
		_check(kinds.size() >= 2, "%s: %d sets of hair / hat / hands in 40 seeds" % [id, kinds.size()])
		a.free()
	lines.append("%d failure(s)" % fails)
	print("\n".join(lines))
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	var f := FileAccess.open("res://tests/_look/dead_people_test.txt", FileAccess.WRITE)
	if f:
		f.store_string("\n".join(lines))
		f.close()
	get_tree().quit(1 if fails > 0 else 0)


func _roll(look: Array[MeshInstance3D], sd: int) -> Array:
	ZombieLook.vary(look, sd)
	return [look[0].get_instance_shader_parameter("parts"), look[0].get_instance_shader_parameter("skin_tint"),
		look[0].get_instance_shader_parameter("cloth_tint"), look[0].get_instance_shader_parameter("blood")]


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	if not ok or not (" has the " in what or " exists" in what):
		lines.append(("ok   " if ok else "FAIL ") + what)
