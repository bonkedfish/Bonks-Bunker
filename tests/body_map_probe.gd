# BodyMapProbe — D-169 timing of the first build of a look, piece by piece (outfit scene load, head map, body map,
# hair fit, each wearable, the normal rebuild), and the BodyMap numbers per body.
# Results: tests/_look/body_map_probe.txt. Depends on: AppearanceRules, CharacterAnimator, CharacterFit.
extends Node3D


func _ready() -> void:
	var out := PackedStringArray()
	var look := AppearanceRules.sanitize({"body": "female_heavy", "outfit": "shorts", "hair": "long", "hat": "cowboy",
		"extra": "backpack"})
	var d := AppearanceRules.dress(look)
	var t := Time.get_ticks_usec()
	var model := (load(str(d.path)) as PackedScene).instantiate() as Node3D
	add_child(model)
	out.append("load outfit: %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var body: MeshInstance3D = null
	var skinned: Array = []
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.skin and str(mi.name).begins_with("outfit_"):
			body = mi
			skinned.push_front(mi)
		elif mi.skin:
			skinned.append(mi)
	t = Time.get_ticks_usec()
	var hm := CharacterFit.head_map(body, skel)
	out.append("head map: %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	t = Time.get_ticks_usec()
	var bm := CharacterFit.body_map(skinned, skel)
	out.append("body map: %.0f ms (%d meshes)" % [(Time.get_ticks_usec() - t) / 1000.0, skinned.size()])
	var part: Dictionary = d.parts[0]
	t = Time.get_ticks_usec()
	var hs := (load(str(part.from)) as PackedScene).instantiate()
	out.append("load hair: %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	for pm: MeshInstance3D in hs.find_children("*", "MeshInstance3D", true, false):
		if not RegEx.create_from_string(str(part.mesh_re)).search(str(pm.name)):
			continue
		t = Time.get_ticks_usec()
		var fixed := CharacterAnimator._fixed_normals(pm.mesh as ArrayMesh)
		out.append("hair normals: %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
		t = Time.get_ticks_usec()
		CharacterFit.fit_hair(pm, fixed, part.skull, hm, skel, d.get("hair_press", {}), bm)
		out.append("hair fit: %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	for w: Dictionary in d.wear:
		t = Time.get_ticks_usec()
		CharacterFit.wear(w, hm, bm)
		out.append("wear %s: %.0f ms" % [w.build, (Time.get_ticks_usec() - t) / 1000.0])
	t = Time.get_ticks_usec()
	CharacterAnimator._fixed_normals(body.mesh as ArrayMesh)
	out.append("body normals: %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	hs.free()
	var a := CharacterAnimator.new()
	add_child(a)
	t = Time.get_ticks_usec()
	a.set_model(AppearanceRules.model_of(look), false, d)
	out.append("whole set_model after that (cached pieces): %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	for b: CharacterFit.BodyMap in CharacterFit._bodies.values():
		out.append(CharacterFit.describe(b))
	var f := FileAccess.open("res://tests/_look/body_map_probe.txt", FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	get_tree().quit()
