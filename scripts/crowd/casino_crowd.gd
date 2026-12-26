# CasinoCrowd - D-216 the people of the Golden Loper who belong to no table: security, pit boss, a server on her round, barkeeper,
# guests at the bar and in the lounge, somebody dreaming in front of the wheel. Who and where: data/crowd/casino_people.json
# "room"; the server's round comes from data/landmarks/casino.json "walk_routes". Looks only, every peer has its own.
# With the place's CrowdChatter (data/crowd/chatter_casino.json).
# Made by ChipCage beside the tables (the landmark's own space). Depends on: CrowdStage, CrowdChatter, CasinoTable (cast), CasinoKit.
class_name CasinoCrowd
extends CrowdStage

const FLOOR_Y := 0.12
const WARM_M := 90.0

var _warm := false
var chatter := CrowdChatter.new()


func _ready() -> void:
	var data := CasinoTable.people_data()
	var room := DataLoader.load_json("res://data/landmarks/casino.json")
	chatter.name = "Chatter"
	chatter.add_to_group("casino_chatter")
	add_child(chatter)
	chatter.setup("res://data/crowd/chatter_casino.json")
	chatter.more_facts = _facts
	for r: Dictionary in data.room:
		var at := Vector3(r.at[0], FLOOR_Y, r.at[1])
		var pl := {"id": CasinoTable.who(str(r.id)), "act": str(r.act), "pos": at, "yaw": deg_to_rad(float(r.yaw) + 180.0),
			"seed": hash(str(r.at)), "near": float(r.near)}
		_details(pl, r)
		if r.has("stops"):  # gets up now and then and goes on to the next place
			var stops := [pl.duplicate()]
			(stops[0] as Dictionary)["via"] = _points(r.get("via", []))
			for s: Dictionary in r.stops:
				var st := {"act": str(s.act), "pos": Vector3(s.at[0], FLOOR_Y, s.at[1]), "yaw": deg_to_rad(float(s.yaw) + 180.0), "via": _points(s.get("via", []))}
				_details(st, s)
				stops.append(st)
			pl["stops"] = stops
		if r.has("route"):
			var way := PackedVector3Array()
			for p: Array in (room.get("walk_routes", {}) as Dictionary).get(str(r.route), []):
				way.append(Vector3(p[0], FLOOR_Y, p[1]))
			if way.size() < 2:
				continue
			pl["route"] = way
		add(pl)


func _details(pl: Dictionary, r: Dictionary) -> void:
	for k: String in ["seat_h", "foot_h", "table_h", "table_ahead"]:
		if r.has(k):
			pl[k] = float(r[k])
	for k: String in ["kind", "speaker"]:
		if r.has(k):
			pl[k] = str(r[k])
	pl["staff"] = bool(r.get("staff", false))
	pl["chat"] = r.has("talk")
	if r.has("talk"):
		pl["talk_slot"] = int(r.talk[0])
		pl["talk_of"] = int(r.talk[1])
		pl["talk_seed"] = int(r.talk[2])
	if r.has("out"):
		pl["out"] = Vector3(r.out[0], 0, r.out[1])
	if r.has("to"):
		pl["gaze"] = Vector3(r.to[0], FLOOR_Y + float(r.get("gaze_h", 1.4)), r.to[1])


static func _points(list: Array) -> Array:
	return list.map(func(p: Array) -> Vector3: return Vector3(p[0], FLOOR_Y, p[1]))


# What the talk can pick up about the local player here (CrowdChatter "when").
func _facts() -> Array:
	var me := CasinoKit.local_player(get_tree())
	var out := []
	if CasinoKit.chips(me) == 0 and int(me.inventory.count("bottle_cap")) < 10:
		out.append("broke")
	if me.has_method("busy_activity") and me.busy_activity():
		out.append("seated")
	return out


func _process(delta: float) -> void:
	var me := CasinoKit.local_player(get_tree())
	if me == null:
		return
	var d: float = me.global_position.distance_to(global_position)
	if d < WARM_M and not _warm:  # on the way here: bodies are read in the background
		_warm = true
		for t in get_tree().get_nodes_in_group("casino_tables"):
			(t as CasinoTable).crowd.warm()
		warm()
	if d < 60.0:
		tick(me.global_position, delta)
	if d < 30.0:
		chatter.tick(delta, me)
