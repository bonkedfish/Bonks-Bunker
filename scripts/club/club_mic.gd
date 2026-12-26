# ClubMic - D-216 the DJ on the microphone: calls the new number and its star, thanks her when it ends, shouts now and then into a
# drop. A normal caption for everybody in the room, never over a conversation or another caption, at most one every gap_s.
# Lines: data/crowd/chatter_club.json "mic". Depends on: ClubSet, SubtitleUI (group "subtitles").
class_name ClubMic
extends RefCounted

var said := PackedStringArray()   # tests
var _d: Dictionary
var _wait := 6.0
var _due := ""
var _due_s := 0.0
var _i := {}
var _rng := RandomNumberGenerator.new()


func _init(d: Dictionary) -> void:
	_d = d
	_rng.randomize()


# what: "start" | "end" | "drop"; it is dropped if there is no quiet moment within a few seconds.
func call_out(what: String) -> void:
	if what == "drop" and _rng.randf() > 0.4:
		return
	_due = what
	_due_s = 5.0


func tick(delta: float, tree: SceneTree, at: Vector3, heard: bool, song: String, star: int) -> void:
	_wait -= delta
	if _due == "":
		return
	_due_s -= delta
	if _due_s <= 0.0 or not heard:
		_due = ""
		return
	if _wait > 0.0 and _due != "end":
		return
	var ui := tree.get_first_node_in_group("subtitles")
	if ui and (bool(ui.choosing) or ui._pending or ui._root.visible):
		return
	var list: Array = _d[_due]
	var k: int = _i.get(_due, _rng.randi() % list.size())
	_i[_due] = k + 1
	var names: Array = _d.dancers
	var text := str(list[k % list.size()]).replace("{song}", song).replace("{dancer}", str(names[star % names.size()]))
	_due = ""
	_wait = float(_d.gap_s)
	said.append(text)
	if ui:
		ui.show_bark(str(_d.name), text, at, 30.0)
