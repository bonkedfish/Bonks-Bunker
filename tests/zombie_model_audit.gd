# ZombieModelAudit — session 12-11 job 2b: every zombie spawn path and spawn point must draw a Mixamo (new) zombie.
# Sources: ZombieDirector (data/tuning/zombies.json enemy_id + every type in types_by_distance), every LairDirector
# marker in every scene (metadata/enemy on Marker3Ds in group lair_spawns - landmarks, encounters, the school), every
# enemy id an encounter / quest data file names, and every enemy definition. Each (source, enemy, pool index) is
# spawned as a real body (scenes/zombie.tscn, setup -> the model pick every peer runs) and fails if a zombie-team
# body shows a model that is neither a Mixamo one (mx_*) nor one of the dead people (dead_*, D-214) or is listed in zombies.json retired_models. Non-zombie teams
# (raiders, suits) are listed but not judged. Result: tests/_look/zombie_model_audit_<tag>.txt (tag file like the
# other tests: tests/_look/zombie_model_audit_tag.txt "before done" -> after).
# Depends on: scenes/zombie.tscn, EnemyDB, DataLoader.
extends Node3D

const TAG_FILE := "res://tests/_look/zombie_model_audit_tag.txt"
const ZOMBIE_SCENE := preload("res://scenes/zombie.tscn")

var lines := PackedStringArray()
var tag := "before"


func _ready() -> void:
	if FileAccess.file_exists(TAG_FILE) and FileAccess.get_file_as_string(TAG_FILE).strip_edges() == "before done":
		tag = "after"
	var zt := DataLoader.load_json("res://data/tuning/zombies.json")
	var retired: Dictionary = zt.get("retired_models", {"zombie_arm": 1, "zombie_basic": 1, "zombie_chubby": 1, "zombie_ribcage": 1})
	var enemies := DataLoader.load_json("res://data/enemies/enemies.json")
	var sources := []  # [source, enemy id]
	sources.append(["ZombieDirector enemy_id", str(zt.enemy_id)])
	for band: Array in zt.get("types_by_distance", []):
		for e: String in (band[1] as Dictionary):
			sources.append(["ZombieDirector band %s m" % str(band[0]), e])
	var marker_re := RegEx.create_from_string('metadata/enemy\\s*=\\s*&?"([^"]+)"')
	var name_re := RegEx.create_from_string('\\[node name="([^"]+)"')
	var scenes := PackedStringArray()
	_walk("res://", ".tscn", scenes)
	var markers := 0
	for p in scenes:
		var cur := ""
		for l in FileAccess.get_file_as_string(p).split("\n"):
			var nm := name_re.search(l)
			if nm:
				cur = nm.get_string(1)
			var m := marker_re.search(l)
			if m:
				sources.append(["marker %s:%s" % [p.get_file(), cur], m.get_string(1)])
				markers += 1
	var datas := PackedStringArray()
	_walk("res://data", ".json", datas)
	var str_re := RegEx.create_from_string('"([a-z0-9_]+)"')
	for p in datas:
		if p.ends_with("enemies.json") or p.ends_with("zombies.json"):
			continue
		var seen := {}
		for m in str_re.search_all(FileAccess.get_file_as_string(p)):
			var id := m.get_string(1)
			if enemies.has(id) and not seen.has(id):
				seen[id] = true
				sources.append(["data %s" % p.trim_prefix("res://data/"), id])
	for id: String in enemies:
		if enemies[id] is Dictionary:
			sources.append(["definition", id])
	lines.append("zombie model audit (%s): %d spawn sources (%d scene markers)" % [tag, sources.size(), markers])
	var fails := 0
	var checked := {}
	var idx := 0
	for src: Array in sources:
		var id: String = src[1]
		var def: Dictionary = enemies.get(id, {})
		if def.is_empty():
			lines.append("FAIL %s: enemy '%s' is not defined" % [src[0], id])
			fails += 1
			continue
		var n := maxi(1, (def.get("models", []) as Array).size())
		var shown := PackedStringArray()
		var bad := PackedStringArray()
		var zombie := str(def.get("faction", "zombies")) == "zombies"
		for i in n:
			var key := "%s|%d" % [id, i]
			var model: String
			if checked.has(key):
				model = checked[key]
			else:
				var z := ZOMBIE_SCENE.instantiate()
				z.name = str(i)  # the pool index the body picks its model by
				add_child(z)
				z.setup(def, 5.0, 1.0)
				model = str(z.body._model_id)
				z.free()
				checked[key] = model
				idx += 1
			shown.append(model)
			if zombie and (retired.has(model) or not (model.begins_with("mx_") or model.begins_with("dead_"))):
				bad.append(model)
		if not bad.is_empty():
			fails += 1
		lines.append("%s %s -> %s: %s%s" % ["FAIL" if not bad.is_empty() else ("ok  " if zombie else "(not zombie)"), src[0], id,
			", ".join(shown), ("   old model: " + ", ".join(bad)) if not bad.is_empty() else ""])
	lines.append("%d bodies spawned, %d failure(s)" % [idx, fails])
	var f := FileAccess.open("res://tests/_look/zombie_model_audit_%s.txt" % tag, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	if tag == "before":
		var t := FileAccess.open(TAG_FILE, FileAccess.WRITE)
		t.store_string("before done")
		t.close()
	get_tree().quit()


func _walk(dir: String, ext: String, out: PackedStringArray) -> void:
	for d in DirAccess.get_directories_at(dir):
		if d.begins_with(".") or d == "assets" or d == "addons" or d == "tests":
			continue
		_walk(dir.path_join(d), ext, out)
	for fn in DirAccess.get_files_at(dir):
		if fn.ends_with(ext):
			out.append(dir.path_join(fn))
