# CrowdChatter - D-216 what you overhear in the casino or the club: now and then one of the background people near you says a line, or
# two or three have a short exchange, shown as a normal caption (SubtitleUI.show_bark). Looks and words only, on your own
# screen, nothing sent. One line at a time, `every` s apart, never while a real conversation or caption is up, and nothing comes
# twice before the whole list was heard. Speakers are CrowdPersons (group "crowd") by their `kind`; they turn to each other
# and use their hands while talking. tell(event) brings a fitting line soon ("win", "lose", ...); facts about the player
# (armed, armor, still + what `more_facts` returns) open lines with "when". Data: data/crowd/chatter_*.json.
# Depends on: CrowdPerson, SubtitleUI (group "subtitles"), local player (inventory, weapons), GearRules.
class_name CrowdChatter
extends Node

var data: Dictionary = {}
var more_facts := Callable()     # -> Array of extra facts (Strings), asked before a line is picked
var log_lines := PackedStringArray()  # tests: what was said

var _next := 6.0
var _said := {}                  # line index -> true, until all that fit were said
var _event := ""
var _event_s := 0.0
var _turns: Array = []           # [[person, speaker name, text], ...] of a running exchange
var _turn_in := 0.0
var _near: Array[CrowdPerson] = []
var _still_s := 0.0
var _last := Vector3.INF
var _rng := RandomNumberGenerator.new()


func setup(path: String) -> void:
	data = DataLoader.load_json(path)
	_rng.randomize()
	_next = _rng.randf_range(4.0, 9.0)


# Something happened to the local player here: a line for it comes within a second or two (at most one every event_gap s).
func tell(event: String) -> void:
	_event = event
	_event_s = 5.0
	_next = minf(_next, _rng.randf_range(0.8, 1.8)) if _turns.is_empty() else _next


# Every frame while the local player is inside.
func tick(delta: float, me: Node3D) -> void:
	if not bool(data.get("on", false)):
		return
	if _last == Vector3.INF or me.global_position.distance_to(_last) > 1.2:
		_last = me.global_position
		_still_s = 0.0
	_still_s += delta
	_event_s -= delta
	if _event_s <= 0.0:
		_event = ""
	if not _turns.is_empty():
		_turn_in -= delta
		if _turn_in <= 0.0:
			_say_turn(me)
		return
	_next -= delta
	if _next <= 0.0:
		_next = 1.5  # nobody near, or a caption up: soon again
		if _quiet():
			_pick(me)


func _quiet() -> bool:
	var ui := get_tree().get_first_node_in_group("subtitles")
	return ui == null or not (bool(ui.choosing) or ui._pending or ui._root.visible)


func _pick(me: Node3D) -> void:
	_near.clear()
	var r := float(data.get("near_m", 5.0))
	for n in get_tree().get_nodes_in_group("crowd"):
		var p := n as CrowdPerson
		if p and p.ready_now and p.kind != "" and p.global_position.distance_to(me.global_position) < r:
			_near.append(p)
	if _near.is_empty():
		return
	var facts := _facts(me)
	var fit := []
	var due := []
	var lines: Array = data.lines
	for i in lines.size():
		var l: Dictionary = lines[i]
		var when := str(l.get("when", ""))
		if when != "" and when != _event and not facts.has(when):
			continue
		if _cast(l).is_empty():
			continue
		if when != "" and when == _event:
			due.append(i)
		elif not _said.has(i):
			fit.append(i)
			if when != "":
				fit.append(i)  # what they notice about you comes up a little more often
	var fresh := due.filter(func(i: int) -> bool: return not _said.has(i))
	var pool: Array = fresh if not fresh.is_empty() else (due if not due.is_empty() else fit)
	if pool.is_empty():
		_next = float(data.get("rest_s", 60.0)) * _rng.randf_range(0.7, 1.3)
		for i in lines.size():  # everything these people could say was said: a while of quiet, then they start over
			if not _cast(lines[i]).is_empty():
				_said.erase(i)
		return
	var pick: int = pool[_rng.randi() % pool.size()]
	_said[pick] = true
	_event = ""
	var l: Dictionary = lines[pick]
	var who := _cast(l)
	for t: Variant in l.get("talk", [[0, l.get("say", "")]]):
		var p: CrowdPerson = who[mini(int(t[0]), who.size() - 1)]
		_turns.append([p, _name(p), str(t[1]), who])
	_turn_in = 0.0
	var every: Array = data.get("every", [8, 20])
	_next = _rng.randf_range(float(every[0]), float(every[1]))


# The people for a line: "who" = kinds (one, or one per part of an exchange); all within earshot of each other. [] = not here.
func _cast(l: Dictionary) -> Array:
	var kinds: Array = l.who if l.who is Array else [l.who]
	var out: Array = []
	for k: Variant in kinds:
		var best: CrowdPerson = null
		var best_d := 4.0 if not out.is_empty() else INF
		for p in _near:
			if out.has(p) or not (str(k) == "any" and not p.staff or p.kind == str(k)):
				continue
			var d := (p.global_position.distance_to((out[0] as CrowdPerson).global_position) if not out.is_empty() else _rng.randf())
			if d < best_d:
				best_d = d
				best = p
		if best == null:
			return []
		out.append(best)
	return out


func _name(p: CrowdPerson) -> String:
	return p.speaker if p.speaker != "" else str((data.get("names", {}) as Dictionary).get(p.kind, "Somebody"))


func _say_turn(me: Node3D) -> void:
	var t: Array = _turns.pop_front()
	if not is_instance_valid(t[0]) or not (t[0] as CrowdPerson).ready_now or me.global_position.distance_to((t[0] as Node3D).global_position) > float(data.get("near_m", 5.0)) + 2.5:
		_turns.clear()  # they are gone, or you are
		return
	var p: CrowdPerson = t[0]
	var text := str(t[2])
	var seconds := maxf(3.0, text.length() * 0.05)
	var who: Array = t[3]
	var to := (me.global_position + Vector3(0, 1.55, 0)) if who.size() < 2 else Vector3.INF
	for o: CrowdPerson in who:
		if o != p and is_instance_valid(o):
			to = o.eyes()
			o.watch(p.eyes(), seconds + 0.5)
	p.say(seconds, to)
	log_lines.append("%s: %s" % [t[1], text])
	var ui := get_tree().get_first_node_in_group("subtitles")
	if ui:
		ui.show_bark(str(t[1]), text, p.global_position, float(data.get("near_m", 5.0)) + 2.5)
	_turn_in = seconds + 0.25


func _facts(me: Node) -> Array:
	var out := []
	if _still_s > float(data.get("still_s", 45.0)):
		out.append("still")
	if me.has_method("busy_activity") and not me.busy_activity():
		if str(me.weapons.net_mesh) != "" or (me.weapons_away() and str(me.weapons.weapon_in_slot(me.selected_slot).get("kind", "")) == "gun"):  # D-221 put away counts
			out.append("armed")
		if not (me._armor_pieces() as Array).is_empty():
			out.append("armor")
	if more_facts.is_valid():
		out.append_array(more_facts.call())
	return out
