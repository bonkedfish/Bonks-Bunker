# BuildTrains (D-227) - the wrecked freight trains: one landmark scene per site of data/landmarks/railway_trains.json (world/landmarks/rail_*.scn) and the words of their notes
# (data/lore/railway.json, places measured in the cars). Also prints the lat / lon for data/map/landmarks.json. Run: godot --headless --path . res://tools/rail/build_trains.tscn
# The scene's origin is the natural ground at the site's place, as build_cells.gd sets landmarks down; the cars' heights come from RailLine, so rails and wheels meet.
# Depends on: rail_line.gd, train_parts.gd, LandmarkKit, landmark_parts.gd, data/map/rail_stock.json, assets/rail (bake_rail.tscn).
extends Node

const RailLine := preload("res://tools/map_import/rail_line.gd")
const TrainParts := preload("res://tools/rail/train_parts.gd")
const Parts := preload("res://tools/landmarks/landmark_parts.gd")
const DATA := "res://data/landmarks/railway_trains.json"
const LORE := "res://data/lore/railway.json"


func _ready() -> void:
	var line: RailLine = RailLine.load_map()
	var c := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(c.center_lat), float(c.center_lon))
	var sites: Dictionary = DataLoader.load_json(DATA).sites
	var notes := {}
	var said := PackedStringArray()
	for key: String in sites:
		var d: Dictionary = sites[key]
		var at := Vector2(d.at[0], d.at[1])
		var ll := proj.to_lat_lon(at.x, at.y)
		var k := LandmarkKit.new(key, {})
		var t := TrainParts.new(k, line, Vector3(at.x, line.raw.call(proj.to_local(snappedf(ll.x, 0.0000001), snappedf(ll.y, 0.0000001)).x, at.y), at.y))
		_site(k, t, key, d, notes)
		k.body.collision_layer = 1
		said.append("%s: %d cars, lat %.7f lon %.7f, %s" % [key, t.cars, ll.x, ll.y, k.save("res://world/landmarks/%s.scn" % key)])
		print(said[-1])
	var f := FileAccess.open(LORE, FileAccess.WRITE)
	f.store_string(JSON.stringify({"note": "D-227 written by tools/rail/build_trains.tscn from data/landmarks/railway_trains.json (words and places are changed there). Read by PlaceNote.", "notes": notes}, "\t") + "\n")
	f.close()
	print("%d notes, DONE" % notes.size())
	get_tree().quit()


func _site(k: LandmarkKit, t: TrainParts, key: String, d: Dictionary, notes: Dictionary) -> void:
	for tr: Dictionary in d.get("trains", []):
		t.train(tr)
	for s: Dictionary in d.get("strays", []):
		t.stray(s)
	for s: Dictionary in d.get("things", []):
		t.thing(s)
	for l: Dictionary in d.get("ladders", []):
		t.ladder(l)
	for id: String in d.get("climb_on", []):
		t.engine_steps(id)
	for s: Array in d.get("scorch", []):
		t.scorch(s)
	var ps := PropStream.new()
	ps.name = "Props"
	for p: Array in d.get("props", []):
		t.prop(ps, p)
	if not ps.props.is_empty():
		k.root.add_child(ps)
	var loot: Array = []
	for l: Dictionary in d.get("loot", []):
		var xf := t.place(l, 0.0)
		k.frame = Transform3D(xf.basis, xf.origin)
		var e := l.duplicate()
		e.pos = [0.0, 0.0, 0.0]
		e["yaw_deg"] = 0.0
		loot.append(e)
		Parts.loot(k, key, [e], 0.0)
		k.frame = Transform3D.IDENTITY
	var spawns: Array = []
	for s: Array in d.get("spawns", []):
		var p := t.on_ground(Vector2(s[2][0], s[2][1]))
		spawns.append([s[0], s[1], [p.x, p.y, p.z]])
	Parts.spawns(k, key, spawns, 0.0)
	var lights: Array = []
	for l: Dictionary in d.get("lights", []):
		var o := t.place(l, 0.0).origin
		var e := l.duplicate()
		e.pos = [o.x, o.y, o.z]
		lights.append(e)
	Parts.lights(k, lights)
	var signs: Array = []
	for s: Dictionary in d.get("signs", []):
		var xf := t.place(s, 0.0)
		var e := s.duplicate()
		e.pos = [xf.origin.x, xf.origin.y, xf.origin.z]
		e.yaw_deg = rad_to_deg(xf.basis.get_euler().y) + (float(s.yaw_deg) if not s.has("car") else 0.0)
		signs.append(e)
	Parts.signs(k, signs)
	for n: Dictionary in d.get("notes", []):
		var xf := t.place(n, float(n.get("yaw", 0.0)))
		notes[n.id] = {"place": key, "at": [snappedf(xf.origin.x, 0.001), snappedf(xf.origin.y, 0.001), snappedf(xf.origin.z, 0.001)], "yaw": snappedf(rad_to_deg(xf.basis.get_euler().y), 0.1), "look": n.look, "title": n.title, "text": n.text}
