# ReskinPlacedCars - D-225: swaps the cars placed by hand in finished landmark scenes (casino lot, the raiders' wrecks at the bars, country club) for the new ones, without
# building those places again. Their collision boxes stay (same size within a hand). Can be run again. Building the places anew gives the same cars.
# Log: tests/_look/reskin_placed_cars.txt. Run make_light_files afterwards. Depends on: CarFleet, data/landmarks/{casino,downtown_bars,country_club}.json, bars/camp.gd (which wreck is which car).
extends Node

const DIR := "res://world/landmarks"
const Camp := preload("res://tools/landmarks/bars/camp.gd")

var log := PackedStringArray()


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var bad := 0
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".scn"):
			bad += int(not _scene(DIR + "/" + f))
	log.append("DONE, %d failure(s)" % bad)
	print("\n".join(log))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var w := FileAccess.open("res://tests/_look/reskin_placed_cars.txt", FileAccess.WRITE)
	w.store_string("\n".join(log) + "\n")
	w.close()
	get_tree().quit(bad)


# Every car the data knows: [car, x, z, yaw, paint, second paint, mode, wear, seed].
func _known(file: String) -> Array:
	if file == "casino.scn":
		return DataLoader.load_json("res://data/landmarks/casino.json").parked
	if file == "country_club.scn":
		return DataLoader.load_json("res://data/landmarks/country_club.json").get("wrecks", [])  # D-227 none any more
	var out: Array = []
	_wrecks(DataLoader.load_json("res://data/landmarks/downtown_bars.json"), out)
	return out


func _wrecks(v: Variant, out: Array) -> void:
	if v is Dictionary:
		if str(v.get("type", "")) == "car_wreck":
			var c: Array = Camp.CAR[str(v.get("mat", "car_0"))]
			out.append([c[0], v.pos[0], v.pos[1], v.get("yaw", 0.0)] + c.slice(1))
		for k: Variant in v:
			_wrecks(v[k], out)
	elif v is Array:
		for e: Variant in v:
			_wrecks(e, out)


func _scene(path: String) -> bool:
	var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if ps == null:
		log.append("%s: does not load, left alone" % path.get_file())
		return true
	var root := ps.instantiate() as Node3D
	if root == null:
		log.append("%s: does not open, left alone" % path.get_file())
		return true
	var spots: Array = []  # where the old ones stood
	var club := path.get_file() == "country_club.scn"
	for n in root.get_children():
		var name := str(n.name)
		if name.begins_with("Parked_") and n is Node3D:
			if not spots.any(func(p: Vector3) -> bool: return p.distance_to(n.position) < 1.0):
				spots.append(n.position)
		elif not (club and name == "Mesh_car_wreck"):
			continue
		root.remove_child(n)
		n.free()
	var cars: Array = _known(path.get_file())
	if not club:
		cars = cars.filter(func(c: Array) -> bool: return spots.any(func(p: Vector3) -> bool: return Vector2(p.x - float(c[1]), p.z - float(c[2])).length() < 1.2))
	if cars.is_empty() or (club and root.has_meta("car_look")):
		root.free()
		return true
	for c: Array in cars:
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(c[3]))), Vector3(c[1], 0.02, c[2]))
		for m in CarFleet.nodes(CarFleet.fixed(c.slice(4), str(c[0])), xf, "%d" % int(absf(float(c[1])) * 10.0 + absf(float(c[2])))):
			m.name = "Parked_" + str(m.name)
			root.add_child(m)
			m.owner = root
	root.set_meta("car_look", 1)
	var packed := PackedScene.new()
	var tmp := path.trim_suffix(".scn") + "_new.scn"
	var ok := packed.pack(root) == OK and ResourceSaver.save(packed, tmp, ResourceSaver.FLAG_COMPRESS) == OK \
		and ResourceLoader.load(tmp, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) != null \
		and DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK
	log.append("%s: %d old cars, %d new ones%s" % [path.get_file(), spots.size(), cars.size(), "" if ok else "  FAILED to save"])
	root.free()
	return ok
