# BuildBombCrater - D-224 C: builds the bomb crater (run this scene directly, no internet needed): data/landmarks/bomb_crater.json + the map's elevation and
# roads -> world/landmarks/bomb_crater.scn. It must stand in data/map/landmarks.json with the same place and the ground_holes it owns (checked here, --rects
# prints them). AFTER it: tools/map_import/carve_crater.tscn (finished map) or build_cells. User args: --rects, --flat (tests: a level field instead of the
# elevation file). Log: tests/_look/bomb_crater_build.txt. Depends on: tools/landmarks/crater/*, HeightField, TiffReader, RoadNet, RoadGrade, BridgeDecks.
extends Node

const DATA_PATH := "res://data/landmarks/bomb_crater.json"
const Crater := preload("res://tools/landmarks/crater/bomb_crater.gd")
const Field := preload("res://tools/landmarks/crater/crater_field.gd")


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	var d := DataLoader.load_json(DATA_PATH)
	var shape := CraterShape.new(d)
	var lm: Dictionary = DataLoader.load_json("res://data/map/landmarks.json").get("bomb_crater", {})
	var problems := Field.check(lm, shape)
	if args.has("--rects"):
		print(Field.rows_text(shape))
	var field: Callable = func(_x: float, _z: float) -> float: return 0.0
	if not args.has("--flat"):
		field = Field.natural(Vector2(d.map[0], d.map[1]))
	if not field.is_valid():
		problems.append("no elevation data")
	else:
		var c := Crater.new()
		var root: Node3D = c.build(d, field, Field.paint())
		_own(root, root)
		var packed := PackedScene.new()
		var err := packed.pack(root)
		if err == OK:
			err = ResourceSaver.save(packed, str(d.out_path), ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			problems.append("saving: " + error_string(err))
		var meshes := root.find_children("*", "MeshInstance3D", true, false).size()
		print("CRATER: %s, %d mesh nodes, %d wreck and camp triangles, %d collision shapes" % [c.g.stats, meshes, c.k.tris, c.body.get_child_count()])
		for part: String in c.frames:   # for data/quests: where things are, in the landmark's frame
			var xf: Transform3D = c.frames[part]
			print("  %s at %s, yaw %.0f" % [part, xf.origin.snapped(Vector3.ONE * 0.01), rad_to_deg(atan2(xf.basis.z.x, xf.basis.z.z))])
		root.free()
	var out := "%s\n%d failure(s), %.0f s" % ["\n".join(problems), problems.size(), (Time.get_ticks_msec() - t0) / 1000.0]
	print("CRATER: " + out)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/bomb_crater_build.txt", FileAccess.WRITE)
	f.store_string(out)
	f.close()
	get_tree().quit()


func _own(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		if c.scene_file_path == "":
			_own(c, owner_node)
