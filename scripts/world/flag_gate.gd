# FlagGate - D-227 a gate the players do not open themselves: a plate on a rail that stands shut until the party's quest flags say so, then rolls aside for good. Node of a place's scene (plan
# key "nodes"), on every peer; the flags are synced and saved, so a joining player finds it as it is. The node stands at the middle of the gap, the plate runs along its x and rolls to -x.
# Its collider is only made in the game (group "landmark_loader"), so the cell builder's navmesh leaves the way open (as PlaceDoor).
# Depends on: QuestDirector (group "quests"), QuestRules, GymLook (materials, small meshes), SignMaker (fonts), Sfx.
class_name FlagGate
extends StaticBody3D

const ROLL_S := 3.2

@export var requires := ["sq_college_passed"]
@export var width := 3.2
@export var height := 2.6
@export var words := ""

static var solid_always := false  # tests

var open := false
var _quests: Node
var _shut_at := Vector3.ZERO
var _shape: CollisionShape3D


func _ready() -> void:
	add_to_group("no_merge")
	add_to_group("flag_gates")
	collision_layer = 1
	collision_mask = 0
	_shut_at = position
	_draw()
	if solid_always or get_tree().get_first_node_in_group("landmark_loader"):
		_shape = CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(width, height, 0.14)
		_shape.shape = b
		_shape.position.y = height * 0.5
		add_child(_shape)
	_look.call_deferred(true)


func _look(at_once := false) -> void:
	if _quests == null:
		_quests = get_tree().get_first_node_in_group("quests")
		if _quests == null:
			return
		_quests.flags_changed.connect(_look)
	var now := QuestRules.requires_met(requires, _quests.flags)
	if now == open:
		return
	open = now
	var goal := _shut_at + (basis * Vector3(-(width + 0.1), 0, 0) if open else Vector3.ZERO)
	if at_once:
		position = goal
		return
	Sfx.play_at("power_up", global_position + Vector3.UP, 0.5, -4.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(self, "position", goal, ROLL_S)


func _draw() -> void:
	var p := GymLook.Parts.new()
	var plate := GymLook.mat("w_metal", Color(0.40, 0.36, 0.32), 1.0, 0.7, 0.5, true)
	var bar := GymLook.mat("w_metal", Color(0.26, 0.25, 0.24), 0.8, 0.6, 0.5, true)
	var bead := GymLook.mat("", Color(0.50, 0.50, 0.52), 1.0, 0.35, 0.8)
	for i in 3:
		p.box(Vector3((i - 1) * width / 3.0, height * 0.5, 0), Vector3(width / 3.0 - 0.01, height, 0.05), plate)
	for y: float in [0.35, height * 0.5, height - 0.3]:
		p.box(Vector3(0, y, -0.05), Vector3(width, 0.10, 0.05), bar)
		p.box(Vector3(0, y + 0.02, 0.05), Vector3(width, 0.07, 0.04), bar)
	for x: float in [-width / 6.0, width / 6.0]:   # his last seam: a row of dimes, floor to top, on the far side
		for i in int(height / 0.05):
			p.box(Vector3(x, 0.03 + i * 0.05, -0.028), Vector3(0.045, 0.040, 0.012), bead, Vector3(0, 0, 8))
	for x: float in [-width * 0.4, width * 0.4]:
		p.tube(Vector3(x, 0.05, -0.04), Vector3(x, 0.05, 0.04), 0.06, bar, 10)
	var mi := MeshInstance3D.new()
	mi.mesh = p.mesh()
	mi.visibility_range_end = 70.0
	add_child(mi)
	if words != "":
		var l := Label3D.new()
		l.text = words
		l.font = SignMaker.font("marker")
		l.font_size = 64
		l.pixel_size = 0.0034
		l.outline_size = 0
		l.shaded = true
		l.double_sided = false
		l.modulate = Color(0.80, 0.76, 0.66)
		l.position = Vector3(0, height * 0.62, 0.074)
		l.visibility_range_end = 30.0
		add_child(l)
