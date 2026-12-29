# VendorSafeTest - D-224: every vendor's stand has its safe zone: the stand and 25 m round it, not 32 m; hostiles inside get a way out that is outside.
# Headless. Writes tests/_look/vendor_safe_test.txt, last line "N failure(s)". Depends on: SafeZones, VendorDB, VendorDirector.place_of, landmarks.json.
extends Node3D

var _log := PackedStringArray()
var _fails := 0


func _ready() -> void:
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var lms := DataLoader.load_json("res://data/map/landmarks.json")
	var holder := Node3D.new()
	holder.name = "Landmarks"
	add_child(holder)
	var spots := {}
	for id: String in VendorDB.ids():
		var v := VendorDB.get_vendor(id)
		if not v.has("stand"):
			continue
		var lm: Dictionary = lms.get(str(v.landmark), {})
		if not holder.has_node(str(v.landmark)):
			var n := Node3D.new()
			n.name = str(v.landmark)
			var at := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon)).to_local(float(lm.lat), float(lm.lon))
			holder.add_child(n)
			n.position = Vector3(at.x, 0, at.y)
			n.rotation.y = deg_to_rad(float(lm.get("rotation_deg", 0.0)))
		spots[id] = VendorDirector.place_of(v, lm, cfg, 0.0).origin
	var zones := SafeZones.new()
	add_child(zones)
	await get_tree().physics_frame
	_check(spots.size() >= 6, "%d stands" % spots.size())
	for id: String in spots:
		var p: Vector3 = spots[id]
		_check(zones.contains(p), "%s: safe at the stand" % id)
		var inside := 0
		var outside := 0
		for i in 16:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
			inside += int(zones.contains(p + d * 24.0))
			outside += int(not zones.contains(p + d * 40.0))
		_check(inside == 16 and outside == 16, "%s: safe 24 m round it (%d of 16), not at 40 m (%d of 16)" % [id, inside, outside])
		var way := zones.exit_point(p + Vector3(5, 0, 3))
		_check(not zones.contains(way) and way.distance_to(p) < 60.0, "%s: the way out ends outside, %.0f m off" % [id, way.distance_to(p)])
	_log.append("%d failure(s)" % _fails)
	print("\n".join(_log))
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	var f := FileAccess.open("res://tests/_look/vendor_safe_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	_log.append(("ok    " if ok else "FAIL  ") + what)
	_fails += int(not ok)
