# people_look_test - D-216: every random-event person and the casino / club cast: the model is there, has its files and pictures,
# nobody shares a body with somebody else, the body builds, stands on the ground at a human height with few surfaces, and
# PeopleLook gives the same variant for the same seed and different ones for different seeds. Prints "N failure(s)".
# Run: godot --headless --path . res://tests/people_look_test.tscn     Depends on: CharacterAnimator, PeopleLook, DataLoader.
extends Node3D

const MODELS := "res://data/art/character_models.json"
const SHARED := ["gus_elevator", "wren_home"]  # the same person at another time
const MAX_TRIS := 32000
const MAX_SURFACES := 6

var fails := 0


func _ready() -> void:
	var models: Dictionary = DataLoader.load_json(MODELS).models
	var worn := {}
	for f: String in DirAccess.get_files_at("res://data/npcs"):
		if not (f.begins_with("enc_") or f.begins_with("odd_") or f.begins_with("chiller_") or f.get_basename() in ["gus", "wren", "gus_elevator", "wren_home"]):
			continue
		var npc := DataLoader.load_json("res://data/npcs/" + f)
		var id := str(npc.model)
		_check(models.has(id), "%s: no model %s" % [f, id])
		_check(id.begins_with("ev_"), "%s still uses %s" % [f, id])
		if not f.get_basename() in SHARED:
			_check(not worn.has(id), "%s and %s share %s" % [f, worn.get(id, ""), id])
			worn[id] = f
	var ids: Array = models.keys().filter(func(k: String) -> bool: return k.begins_with("ev_") or k.begins_with("cas_") or k == "colin")  # D-217
	_check(ids.size() >= 51, "only %d people" % ids.size())
	for id: String in ids:
		var def: Dictionary = models[id]
		_check(ResourceLoader.exists(str(def.path)), id + ": no " + str(def.path))
		_check(ResourceLoader.exists(str(def.skin_texture)), id + ": no skin")
		var a := CharacterAnimator.new()
		add_child(a)
		_check(a.set_model(id, false, {}), id + " doesn't load")
		var tris := 0
		var surfaces := 0
		for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh and mi.visible:
				surfaces += mi.mesh.get_surface_count()
				for s in mi.mesh.get_surface_count():
					tris += (mi.mesh as ArrayMesh).surface_get_array_index_len(s) / 3
		_check(tris > 5000 and tris <= MAX_TRIS, "%s: %d triangles" % [id, tris])
		_check(surfaces <= MAX_SURFACES, "%s: %d surfaces" % [id, surfaces])
		_check(a.height_m() > 1.45 and a.height_m() < 2.25, "%s: %.2f m" % [id, a.height_m()])
		a.free()
	for id: String in ids.filter(func(k: String) -> bool: return k.begins_with("cas_guest")):
		var seen := {}
		_check(PeopleLook.variant(id, 0).is_empty(), id + ": seed 0 must be the person as designed")
		for s in range(1, 9):
			var v := PeopleLook.variant(id, s)
			_check(str(v) == str(PeopleLook.variant(id, s)), id + ": a seed gives two looks")
			seen["%s|%s|%s|%s" % [v.get("cloth_turn"), v.get("parts"), v.get("skin_texture"), v.get("hide_mesh_re")]] = true
			if v.has("skin_texture"):
				_check(ResourceLoader.exists(str(v.skin_texture)), "%s: no %s" % [id, v.skin_texture])
			_check(absf(float(v.build) - 1.0) <= 0.05, id + ": build")
		_check(seen.size() >= 3, "%s: only %d looks in 8 seeds" % [id, seen.size()])
	print("people_look_test: %d people, %d failure(s)" % [ids.size(), fails])
	get_tree().quit(mini(fails, 1))


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("  FAIL ", what)
