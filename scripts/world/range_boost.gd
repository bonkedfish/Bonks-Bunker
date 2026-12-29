# RangeBoost - D-221: things at the roadside (shrubs, bins, mailboxes, fences, signs: drawn up to 50-140 m) are drawn from farther away while the local player
# rides fast, so they no longer appear a second before he passes them. Goes through the loaded cells a few hundred nodes per frame when he
# speeds up or slows down; cells that come in meanwhile get it as they are added. How much: streaming.json "ride_ranges" per graphics tier.
# Used by WorldStreamer. Depends on: Graphics (tier).
class_name RangeBoost
extends RefCounted

const FROM_M := 50.0
const TO_M := 140.0
const PER_FRAME := 250
const FAST := 13.0
const SLOW := 6.0

var factor := 1.0  # what every cell should have now
var _cfg: Dictionary = {}
var _todo: Array = []  # nodes to set
var _has: Dictionary = {}  # cell node -> factor it has


func setup(cfg: Dictionary) -> void:
	_cfg = cfg.get("ride_ranges", {})


# speed of the local player in m/s, cells: Vector2i -> Node3D
func update(speed: float, cells: Dictionary) -> void:
	var want := factor
	if speed > FAST:
		want = float(_cfg.get(Graphics.tier, 1.0))
	elif speed < SLOW:
		want = 1.0
	if want == factor:
		return
	factor = want
	_has.clear()  # -1: look at every cell again, also one that was being done
	_todo.clear()
	for c: Vector2i in cells:
		_has[cells[c]] = -1.0


func add_cell(cell: Node) -> void:
	_has[cell] = 1.0


func work() -> void:
	if _todo.is_empty():
		for n: Variant in _has.keys():
			if not is_instance_valid(n):
				_has.erase(n)
				return
			if _has[n] != factor:
				_has[n] = factor
				_todo = (n as Node).find_children("*", "GeometryInstance3D", true, false)
				return
		return
	_step()


func _step() -> void:
	for i in mini(PER_FRAME, _todo.size()):
		var item: Variant = _todo.pop_back()
		if not is_instance_valid(item):
			continue
		var g := item as GeometryInstance3D
		var was: float = g.get_meta("range_m", g.visibility_range_end)
		if was >= FROM_M and was <= TO_M:
			g.set_meta("range_m", was)
			g.visibility_range_end = was if factor == 1.0 else was * factor
