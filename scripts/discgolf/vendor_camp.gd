# VendorCamp — John Pork's concession stand at the start of a disc golf course (D-082, rebuilt D-222), built by DiscCourse from the
# course's "camp" {at, face} in data/discgolf/courses.json. Front is local -Z (turned to look at `face`). The stand itself (canopy, counter,
# roller, coolers, smoker, signs, their collision and the night lights) is StandLooks "john_pork", drawn by tools/vendors/stand_john_pork.gd and
# shared by both courses. Here: John Pork (ResidentNpc "john_pork") behind the counter; the text of the course records board on the right (a Label3D in
# group "record_boards", meta course_id, text from DiscGolfDirector.records via DiscRecordsRules); a MeepoDock on the left.
# Depends on: StandLooks, DiscRecordsRules, DiscGolfDirector (group "disc_golf": records), MeepoDock, scenes/resident_npc.tscn.
class_name VendorCamp
extends Node3D

const NPC_SCENE := preload("res://scenes/resident_npc.tscn")
const BOARD_SIZE := Vector2(2.3, 1.7)

var course_id := ""
var board: Label3D


# Builds everything for `course` (id `id`). Returns the collision RIDs (course rays skip them).
func build(id: String, course: Dictionary) -> Array[RID]:
	course_id = id
	var stand := StandLooks.new("john_pork")
	add_child(stand)
	board = _label("", 30, Color(0.95, 0.93, 0.82), "marker")
	board.pixel_size = 0.0021
	# Text hangs down from the panel's top-left corner as seen from the front (turned round, so its +X is camp -X).
	board.position = Vector3(2.75 + BOARD_SIZE.x * 0.5 - 0.1, 0.55 + BOARD_SIZE.y - 0.08, -0.76)
	board.rotation.y = PI
	board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	board.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	board.visibility_range_end = 25.0
	board.add_to_group("record_boards")
	board.set_meta("course_id", id)
	add_child(board)
	var dg := get_tree().get_first_node_in_group("disc_golf") if is_inside_tree() else null
	board.text = DiscRecordsRules.board_text(dg.records.get(id, {}) if dg else {}, course)
	var npc: Node3D = NPC_SCENE.instantiate()
	npc.name = "JohnPork"  # fixed names: the talk request and the dock's RPCs go by node path (D-091)
	npc.set("npc_id", "john_pork")
	npc.position = Vector3(0, 0, -0.1)
	npc.rotation.y = 0.0
	add_child(npc)
	(npc.get_node("Nameplate") as Node3D).position.y = 2.05  # below the awning
	var dock := MeepoDock.new()
	dock.name = "Dock"
	dock.position = Vector3(-2.75, 0, -0.5)
	add_child(dock)
	return [stand.body.get_rid(), dock.get_rid(), (npc as CollisionObject3D).get_rid()]  # the ground snap ray skips them all


func _label(text: String, font_size: int, col: Color, font_id := "") -> Label3D:
	var l := Label3D.new()
	l.font = SignMaker.font(font_id)
	l.text = text
	l.font_size = font_size
	l.pixel_size = 0.004
	l.modulate = col
	l.outline_size = 8
	l.outline_modulate = Color(0, 0, 0, 0.9)
	return l
