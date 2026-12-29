# SafeZones — the places hostiles stay away from (D-101): the disc golf courses, the country club course and the
# Drop Zone, plus buffer_m around each (data/tuning/safe_zones.json). Every peer has it (main.gd adds "SafeZones",
# group "safe_zones"); only the host's AI asks it anything. Landmark zones follow the landmark's placed transform,
# found lazily (landmarks load after Main) and re-looked-up at most every few seconds until found.
# D-221: a zone may have its own "buffer_m", and "weapons_away" = {"line", "y": [low, high]}: whoever stands in its rect has the
# weapons put away (Player.weapons_away, every kind; the host asks for every player, so it can't be got round).
# D-224: a zone with "vendors": true stands for every vendor's stand (VendorDB), so a stand that moves takes its zone along. John Pork is on the courses.
# D-227 a zone may have "except": rects inside it that are not safe (no buffer): the members' house on the golf course. quiet(pos) still holds there: no street zombies.
# D-227: a zone with "requires" (quest flag list) counts only while the flags hold.
# API: contains(pos) -> bool, quiet(pos) -> bool, exit_point(pos) -> a spot just outside the zone pos is in (pos itself if none), weapons_line(pos, grow_m) -> what
# the house says about weapons there ("" = keep them).
# Depends on: SafeZoneRules, DataLoader, VendorDB, data/tuning/safe_zones.json, data/discgolf/courses.json, landmark nodes.
class_name SafeZones
extends Node

const PATH := "res://data/tuning/safe_zones.json"
const COURSES_PATH := "res://data/discgolf/courses.json"
const LOOKUP_MS := 3000

var _buffer := 60.0
var _zones: Array = []  # [{rect: Rect2, landmark: String, xf_inv: Transform3D, ready: bool}]
var _next_lookup := 0
var _quests: Node


func _ready() -> void:
	add_to_group("safe_zones")
	var data := DataLoader.load_json(PATH)
	var courses := DataLoader.load_json(COURSES_PATH)
	_buffer = float(data.get("buffer_m", 60.0))
	for z: Dictionary in data.get("zones", []):
		if z.has("course"):
			var b: Array = courses.get(str(z.course), {}).get("bounds", [])
			if b.size() == 4:  # map coords: no landmark transform needed
				_zones.append({"rect": Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1]), "landmark": "",
					"xf_inv": Transform3D.IDENTITY, "ready": true, "buffer": float(z.get("buffer_m", _buffer)), "away": {}})
		elif z.get("vendors", false):
			for id: String in VendorDB.ids():
				var v := VendorDB.get_vendor(id)
				if v.has("stand") and v.has("at"):
					_zones.append({"rect": Rect2(float(v.at[0]) - 1.5, float(v.at[1]) - 1.5, 3.0, 3.0), "landmark": str(v.landmark),
						"xf_inv": Transform3D.IDENTITY, "ready": false, "buffer": float(z.get("buffer_m", _buffer)), "away": {}})
		elif z.has("landmark") and (z.get("rect", []) as Array).size() == 4:
			var r: Array = z.rect
			_zones.append({"rect": Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]), "landmark": str(z.landmark),
				"xf_inv": Transform3D.IDENTITY, "ready": false, "buffer": float(z.get("buffer_m", _buffer)), "away": z.get("weapons_away", {}), "only_weapons": bool(z.get("only_weapons", false)),
				"requires": z.get("requires"), "except": (z.get("except", []) as Array).map(func(q: Array) -> Rect2: return Rect2(q[0], q[1], float(q[2]) - float(q[0]), float(q[3]) - float(q[1])))})


func contains(pos: Vector3) -> bool:
	return _zone_at(pos) >= 0


# D-227 as contains(), the exceptions included: nothing wanders in from the street.
func quiet(pos: Vector3) -> bool:
	return _zone_at(pos, true) >= 0


func exit_point(pos: Vector3) -> Vector3:
	var i := _zone_at(pos)
	if i < 0:
		return pos
	var z: Dictionary = _zones[i]
	var local: Vector3 = z.xf_inv * pos
	var out := SafeZoneRules.exit_point(Vector2(local.x, local.z), z.rect, float(z.buffer))
	for q: Rect2 in z.get("except", []):  # D-227 a member goes back to his house, not across the whole course
		var home := SafeZoneRules.into(Vector2(local.x, local.z), q)
		if home.distance_to(Vector2(local.x, local.z)) < out.distance_to(Vector2(local.x, local.z)):
			out = home
	return z.xf_inv.affine_inverse() * Vector3(out.x, local.y, out.y)


# D-221 grow_m: how far past the walls it still counts (someone already inside: no flicker on the doorstep).
func weapons_line(pos: Vector3, grow_m := 0.0) -> String:
	_resolve()
	for z: Dictionary in _zones:
		if (z.away as Dictionary).is_empty() or not z.ready:
			continue
		var l: Vector3 = z.xf_inv * pos
		var y: Array = z.away.y
		if l.y > float(y[0]) and l.y < float(y[1]) and (z.rect as Rect2).grow(grow_m).has_point(Vector2(l.x, l.z)):
			return str(z.away.line)
	return ""


func _zone_at(pos: Vector3, whole := false) -> int:
	_resolve()
	for i in _zones.size():
		var z: Dictionary = _zones[i]
		if not z.ready or z.get("only_weapons", false) or not _now(z):  # D-227 only_weapons: a house that only wants no weapons, not a safe one
			continue
		var local: Vector3 = z.xf_inv * pos
		if SafeZoneRules.inside(Vector2(local.x, local.z), z.rect, float(z.buffer)):
			if not whole and z.has("except") and SafeZoneRules.in_any(Vector2(local.x, local.z), z.except):
				continue
			return i
	return -1


# D-227 a zone may wait for quest flags ("requires"): the college's shops once they are cleared.
func _now(z: Dictionary) -> bool:
	if z.get("requires") == null:
		return true
	if _quests == null:
		_quests = get_tree().get_first_node_in_group("quests")
	return _quests != null and QuestRules.requires_met(z.requires, _quests.flags)


func _resolve() -> void:
	if Time.get_ticks_msec() < _next_lookup:
		return
	var missing := false
	for z: Dictionary in _zones:
		if z.ready:
			continue
		# D-221 straight to the loader's child: a search through the whole tree every few seconds was a hitch
		var lm := get_parent().get_node_or_null("Landmarks/" + str(z.landmark)) as Node3D
		if lm:
			z.xf_inv = lm.global_transform.affine_inverse()
			z.ready = true
		else:
			missing = true
	_next_lookup = Time.get_ticks_msec() + (LOOKUP_MS if missing else 1 << 30)
