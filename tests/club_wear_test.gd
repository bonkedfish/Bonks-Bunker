# ClubWearTest - D-217 the light wear of Sweet Sensations: its settings are checked, the built room carries it, strength 0 is the club as it
# was. With a screen (not --headless) it also draws each worn material at strength 0 next to LandmarkKit's plain one and compares pixels.
# Writes tests/_look/club_wear_test.txt ("N failure(s)"). Depends on: ClubWear, world/landmarks/sweet_sensations.scn.
extends Node3D

var _bad := 0
var _log := PackedStringArray()


func _check(ok: bool, what: String) -> void:
	_bad += 0 if ok else 1
	_log.append(("ok    " if ok else "FAIL  ") + what)


func _ready() -> void:
	var cfg := DataLoader.load_json("res://data/club/sweet_sensations.json")
	var w := ClubWear.read(cfg)
	_check(float(w.strength) >= 0.0 and w.ground.size() == cfg.wear.ground.size() and w.balcony.size() == cfg.wear.balcony.size()
		and w.dead_bulbs.size() == cfg.wear.dead_bulbs.size(), "the club's wear settings are all valid")
	print("(three errors about bad settings should follow)")
	_check(float(ClubWear.read({"wear": {"strength": "much"}}).strength) == 0.0, "a word as strength = no wear")
	_check(float(ClubWear.read({"wear": {"strength": 7}}).strength) == 0.0, "strength 7 = no wear")
	_check(ClubWear.read({"wear": {"strength": 1, "ground": [[1, 2, 3]]}}).ground.is_empty(), "half a line is left out")
	_check(float(ClubWear.read({}).strength) == 0.0, "no settings = no wear")
	var room := (load("res://world/landmarks/sweet_sensations.scn") as PackedScene).instantiate()
	var marks := room.get_node_or_null("Mesh_club_marks") as MeshInstance3D
	_check(marks != null, "the room has its marks (rebuilt landmark)")
	var worn := ClubWear._materials(room)
	_check(worn.size() >= 16, "worn materials in the room: %d" % worn.size())
	ClubWear.dress(room, w)
	_check(worn.all(func(m: ShaderMaterial) -> bool: return is_equal_approx(float(m.get_shader_parameter("wear")), float(w.strength))), "strength reaches all of them")
	ClubWear.show_strength(room, 0.0)
	_check(marks != null and not marks.visible, "strength 0 hides the marks")
	if DisplayServer.get_name() != "headless":
		await _same_look(room)
	ClubWear.show_strength(room, float(w.strength))
	room.free()
	_log.append("%d failure(s)" % _bad)
	print("\n".join(_log))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/club_wear_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


# A ball and a box of every worn material under a white and a coloured lamp, then the same with the plain material.
func _same_look(room: Node) -> void:
	get_window().size = Vector2i(320, 180)
	var cam := Camera3D.new(); add_child(cam)
	cam.look_at_from_position(Vector3(0.5, 1.4, 3.0), Vector3(0, 0.4, 0))
	for l: Array in [[Vector3(2, 2, 2), Color.WHITE], [Vector3(-2, 1, 1), Color(1, 0.3, 0.6)]]:
		var o := OmniLight3D.new(); o.position = l[0]; o.light_color = l[1]; o.light_energy = 2.0; add_child(o)
	var shapes: Array[MeshInstance3D] = []
	for mesh: Mesh in [SphereMesh.new(), BoxMesh.new()]:
		var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.position.x = -0.7 + shapes.size() * 1.4; mi.rotation.y = 0.5
		add_child(mi); shapes.append(mi)
	var defs: Dictionary = DataLoader.load_json("res://data/landmarks/downtown_bars.json").materials
	for id: String in ["club_black", "club_velvet", "club_brass", "club_stone", "club_carpet", "club_carpet_red", "club_wall", "club_facade"]:
		var plain := ORMMaterial3D.new()  # as LandmarkKit._material makes it
		var c: Array = defs[id].color
		plain.cull_mode = BaseMaterial3D.CULL_DISABLED
		plain.albedo_color = Color(c[0], c[1], c[2])
		if defs[id].has("texture"):
			var dir := "res://assets/textures/%s" % defs[id].texture
			plain.albedo_texture = load(dir + "/albedo.jpg")
			plain.normal_enabled = true
			plain.normal_texture = load(dir + "/normal.jpg")
			plain.orm_texture = load(dir + "/arm.jpg")
			plain.uv1_triplanar = true
			plain.uv1_world_triplanar = true
			plain.uv1_scale = Vector3.ONE / float(defs[id].tile_m)
		var pics: Array[Image] = []
		for m: Material in [plain, (room.get_node("Mesh_" + id) as MeshInstance3D).material_override]:
			for mi in shapes:
				mi.material_override = m
			for i in 4:
				await RenderingServer.frame_post_draw
			pics.append(get_viewport().get_texture().get_image())
		var most := 0
		var sum := 0
		var n := 0
		for y in range(0, 180, 2):
			for x in range(0, 320, 2):
				var a := pics[0].get_pixel(x, y); var b := pics[1].get_pixel(x, y)
				var d := maxi(absi(a.r8 - b.r8), maxi(absi(a.g8 - b.g8), absi(a.b8 - b.b8)))
				most = maxi(most, d)
				sum += d
				n += 1
		_check(float(sum) / n < 0.1, "%s at strength 0 looks like the plain one (mean pixel difference %.3f, largest %d, of 255)" % [id, float(sum) / n, most])
