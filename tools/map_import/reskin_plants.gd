# ReskinPlants - D-219 gives the finished map cells the new ground plants without building them again: the cells point to
# shared mesh files (world/generated/cells/shared/<kind>_<n>.res, D-213), so writing a new mesh into the same file changes every
# plant of that kind on the map. Also writes the plant materials and the near corn (assets/plants), and world/generated/
# vegetation/plant_*.res where they exist (used by a later cell build). Some seconds; safe to run again.
# Run the scene without arguments. The old files go to world/generated/plants_before once. Log: tests/_look/reskin_plants.txt.
# Depends on: PlantCards, data/art/vegetation.json, data/art/decay.json, data/map/import_config.json.
extends Node

const BACKUP := "res://world/generated/plants_before"
const NEAR := ["res://assets/plants/corn_near_0.res", "res://assets/plants/corn_near_1.res"]

var log := PackedStringArray()


func _ready() -> void:
	PlantCards.materials()
	var veg: Dictionary = DataLoader.load_json("res://data/art/vegetation.json")
	var rng := RandomNumberGenerator.new()
	rng.seed = 219
	for i in NEAR.size():
		_save(PlantCards.build(rng, "corn_near", veg.plants.corn, i), NEAR[i])
	var shared := str((DataLoader.load_json("res://data/map/import_config.json") as Dictionary).cells_dir) + "/shared"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BACKUP))
	FileAccess.open(BACKUP + "/.gdignore", FileAccess.WRITE)
	var files := DirAccess.get_files_at(shared)
	var done := 0
	for id: String in veg.plants:
		var p: Dictionary = veg.plants[id]
		var i := 0
		for f in files:
			if _kind(f) == id:
				_swap(shared + "/" + f, PlantCards.build(rng, str(p.kind), p, i))
				i += 1
		done += i
		for v in 12:
			var path := "res://world/generated/vegetation/plant_%s_%d.res" % [id, v]
			if ResourceLoader.exists(path):
				_save(PlantCards.build(rng, str(p.kind), p, v), path)
		log.append("%s: %d shared files" % [id, i])
	var k := 0
	for f in files:
		if _kind(f) == "grass_clump":
			_swap(shared + "/" + f, PlantCards.clump(rng, k))
			k += 1
		elif _kind(f) == "crack_weeds":
			var box := AABB(Vector3(-0.5, 0, 0), Vector3(1, 0.25, 0.1))
			var old := load(shared + "/" + f) as Mesh
			if old:
				box = old.get_aabb()
			_swap(shared + "/" + f, PlantCards.weeds(rng, clampf(box.size.x, 0.4, 1.4), clampf(box.size.y, 0.12, 0.32)))
			done += 1
	log.append("grass_clump: %d" % k)
	log.append("DONE: %d meshes in the finished cells changed" % (done + k))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	FileAccess.open("res://tests/_look/reskin_plants.txt", FileAccess.WRITE).store_string("\n".join(log))
	print("\n".join(log))
	get_tree().quit()


# "corn_far_e8560fa2194e.res" -> "corn_far"
func _kind(file: String) -> String:
	return file.get_basename().substr(0, file.get_basename().rfind("_"))


func _swap(path: String, mesh: Mesh) -> void:
	var kept := BACKUP + "/" + path.get_file()
	if not FileAccess.file_exists(kept):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(kept))
	_save(mesh, path)


func _save(mesh: Mesh, path: String) -> void:
	var err := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		log.append("FAIL %s: %s" % [path, error_string(err)])
