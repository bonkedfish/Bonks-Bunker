# PlaceNote - D-226 something to read in a place: a sheet of paper, a clipboard, a terminal, a tape recorder, a board on the wall. E on it (group "sport_spots") asks the host, who checks
# range and sets the note's quest flag if it has one; the reader alone sees the words (NoteReader window). The words live in data/lore/notes.json by note_id:
#   {place, at, yaw, look, title, text, flag? (quest flag set by reading), requires? (flag list: before that it says "before"), before?, sound?}
# so stories change without building anything again. Put into the landmarks by PlaceNotes.
# Depends on: DataLoader, QuestDirector (group "quests"), QuestRules, NoteReader (group "note_reader"), GymLook (materials), Sfx.
class_name PlaceNote
extends StaticBody3D

const PATH := "res://data/lore/notes.json"
const HOTELS := ["crowne", "campus", "atrium", "roadside", "club"]  # D-226 O: data/lore/hotels_<name>.json, written with the hotels' plans
const MORE := ["res://data/lore/lincolnway.json", "res://data/lore/bricks.json", "res://data/lore/college.json"]  # D-227 other files of the same shape
const RAILWAY := "res://data/lore/railway.json"  # D-227 T: written with the trains (tools/rail/build_trains.gd)
const REACH := 3.8
const SIZE := {"paper": Vector3(0.30, 0.10, 0.36), "clipboard": Vector3(0.32, 0.12, 0.40), "terminal": Vector3(0.5, 0.5, 0.5), "tape": Vector3(0.34, 0.2, 0.26), "wall": Vector3(0.62, 0.62, 0.14), "none": Vector3(0.7, 0.7, 0.3)}

@export var note_id := ""
@export var look := "paper"

static var _notes := {}
static var _meshes := {}


static func notes() -> Dictionary:
	if _notes.is_empty():
		_notes = DataLoader.load_json(PATH).get("notes", {}) if FileAccess.file_exists(PATH) else {}
		for h: String in HOTELS:
			var file := "res://data/lore/hotels_%s.json" % h
			if FileAccess.file_exists(file):
				_notes.merge(DataLoader.load_json(file).get("notes", {}))
		for file: String in MORE:
			if FileAccess.file_exists(file):
				_notes.merge(DataLoader.load_json(file).get("notes", {}))
		if FileAccess.file_exists(RAILWAY):
			_notes.merge(DataLoader.load_json(RAILWAY).get("notes", {}))
	return _notes


static func make(id: String) -> PlaceNote:
	var d: Dictionary = notes()[id]
	var n := PlaceNote.new()
	n.name = "Note_" + id
	n.note_id = id
	n.look = str(d.get("look", "paper"))
	n.position = Vector3(d.at[0], d.at[1], d.at[2])
	n.rotation.y = deg_to_rad(float(d.get("yaw", 0.0)))
	return n


func _ready() -> void:
	add_to_group("no_merge")
	add_to_group("sport_spots")
	add_to_group("place_notes")
	collision_layer = 8  # interactable, not in anybody's way
	collision_mask = 0
	set_meta("target", self)
	set_meta("index", 0)
	var n: Dictionary = notes().get(note_id, {})
	set_meta("display_name", "%s: %s" % [{"terminal": "Use", "tape": "Play"}.get(look, "Read"), str(n.get("title", "a note"))])
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = SIZE.get(look, SIZE.paper)
	cs.shape = b
	cs.position.y = 0.0 if look in ["wall", "none"] else b.size.y * 0.5
	add_child(cs)
	if look != "none":
		var mi := MeshInstance3D.new()
		if not _meshes.has(look):
			_meshes[look] = _draw()
		mi.mesh = _meshes[look]
		mi.visibility_range_end = 24.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


@rpc("any_peer", "call_local", "reliable")
func request_use(_index: int) -> void:
	if not multiplayer.is_server():
		return
	var peer := multiplayer.get_remote_sender_id()
	peer = peer if peer != 0 else 1
	for p in get_tree().get_nodes_in_group("players"):
		if int(p.get("peer_id")) != peer or p.health.is_dead() or p.global_position.distance_to(global_position) > REACH:
			continue
		var n: Dictionary = notes().get(note_id, {})
		var quests := get_tree().get_first_node_in_group("quests")
		var ready_now: bool = quests == null or QuestRules.requires_met(n.get("requires"), quests.flags)
		_open.rpc_id(peer, ready_now)
		if ready_now and quests and str(n.get("flag", "")) != "":
			quests.host_set_flag(str(n.flag))


@rpc("authority", "call_local", "reliable")
func _open(ready_now: bool) -> void:
	var n: Dictionary = notes().get(note_id, {})
	var ui := get_tree().get_first_node_in_group("note_reader")
	if ui:
		ui.open(self, str(n.get("title", "")), str(n.get("text", "")) if ready_now else str(n.get("before", "Nothing you can make sense of yet.")), look)
	Sfx.play_at(str(n.get("sound", "pa_click" if look in ["terminal", "tape"] else "prop_thud")), global_position, 1.3, -14.0)


func _draw() -> ArrayMesh:
	var p := GymLook.Parts.new()
	var paper := GymLook.mat("", Color(0.80, 0.76, 0.64), 1.0, 0.95)
	var ink := GymLook.mat("", Color(0.22, 0.21, 0.22), 1.0, 0.9)
	var dark := GymLook.mat("", Color(0.07, 0.07, 0.075), 1.0, 0.5, 0.2)
	match look:
		"terminal":
			var skin := GymLook.mat("", Color(0.62, 0.60, 0.52), 1.0, 0.55)
			var lit := StandardMaterial3D.new()
			lit.albedo_color = Color(0.02, 0.07, 0.04)
			lit.emission_enabled = true
			lit.emission = Color(0.12, 0.62, 0.30)
			lit.emission_energy_multiplier = 0.7
			p.box(Vector3(0, 0.24, 0.02), Vector3(0.40, 0.34, 0.34), skin)
			p.box(Vector3(0, 0.03, 0.02), Vector3(0.30, 0.06, 0.28), skin)
			p.box(Vector3(0, 0.25, -0.155), Vector3(0.33, 0.25, 0.012), dark)
			p.box(Vector3(0, 0.25, -0.163), Vector3(0.28, 0.20, 0.004), lit)
			p.box(Vector3(0, 0.018, -0.29), Vector3(0.42, 0.03, 0.15), skin)
			p.box(Vector3(0, 0.036, -0.29), Vector3(0.38, 0.008, 0.11), dark)
		"tape":
			p.box(Vector3(0, 0.035, 0), Vector3(0.26, 0.07, 0.17), dark)
			p.box(Vector3(0.06, 0.073, 0.02), Vector3(0.11, 0.006, 0.08), GymLook.mat("", Color(0.45, 0.46, 0.44), 1.0, 0.4, 0.5))
			for i in 4:
				p.box(Vector3(-0.09 + i * 0.035, 0.076, -0.065), Vector3(0.026, 0.014, 0.02), GymLook.mat("", Color(0.62, 0.14, 0.10), 1.0, 0.5) if i == 0 else paper)
		"clipboard":
			p.box(Vector3(0, 0.008, 0), Vector3(0.25, 0.010, 0.34), GymLook.mat("", Color(0.36, 0.22, 0.13), 1.0, 0.7))
			p.box(Vector3(0, 0.016, 0.005), Vector3(0.215, 0.006, 0.29), paper)
			p.box(Vector3(0, 0.022, 0.145), Vector3(0.10, 0.018, 0.035), GymLook.mat("", Color(0.6, 0.6, 0.6), 1.0, 0.35, 0.8))
			for i in 9:
				p.box(Vector3(-0.01 * float(i % 3), 0.0195, 0.10 - i * 0.025), Vector3(0.17 - 0.02 * float(i % 3), 0.0008, 0.004), ink)
		"wall":
			p.box(Vector3(0, 0, 0.008), Vector3(0.30, 0.40, 0.004), paper)
			p.box(Vector3(0, 0.185, 0.012), Vector3(0.025, 0.025, 0.012), GymLook.mat("", Color(0.65, 0.12, 0.10), 1.0, 0.4))
			for i in 11:
				p.box(Vector3(-0.008 * float(i % 4), 0.13 - i * 0.026, 0.0105), Vector3(0.23 - 0.016 * float(i % 4), 0.005, 0.0008), ink)
		_:
			p.box(Vector3(0, 0.004, 0), Vector3(0.21, 0.003, 0.29), paper, Vector3(0, 6, 0))
			p.box(Vector3(0.012, 0.008, 0.008), Vector3(0.21, 0.003, 0.29), paper, Vector3(0, -9, 0))
			for i in 9:
				p.box(Vector3(0.012 - 0.008 * float(i % 3), 0.0100, 0.105 - i * 0.024), Vector3(0.16 - 0.016 * float(i % 3), 0.0008, 0.004), ink, Vector3(0, -9, 0))
	return p.mesh()
