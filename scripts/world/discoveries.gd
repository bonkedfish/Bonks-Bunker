# Discoveries — D-208 Fallout-style map discovery ("Discoveries" under Main, group "discoveries"): which named places
# (MapPlaces) the group has found. Host: every check_s it looks for any player within a place's radius; a new find
# goes to every peer (reliable) with a "Discovered: <name>" note, late joiners get the whole list, and the list is
# saved in the world (SaveDirector key "discoveries"). A new world starts with known_at_start. WorldMapUI and
# Minimap draw only known() places (plus "always" geography). Depends on: MapPlaces, players (group "players"),
# HUD (group "hud", show_toast).
class_name Discoveries
extends Node

const CHECK_S := 0.5

var found: Dictionary = {}   # place id -> true (every peer)
var _left := 0.0


func _ready() -> void:
	add_to_group("discoveries")
	for id: String in MapPlaces.known_at_start():
		found[id] = true
	multiplayer.peer_connected.connect(_on_peer)


func known(id: String) -> bool:
	return found.has(id)


func _process(delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = CHECK_S
	var players := get_tree().get_nodes_in_group("players")
	if players.is_empty():
		return
	for p: Dictionary in MapPlaces.list():
		if bool(p.always) or found.has(p.id):
			continue
		var r2 := float(p.radius) * float(p.radius)
		for pl: Node in players:
			var at: Vector3 = (pl as Node3D).global_position
			if Vector2(at.x - float(p.x), at.z - float(p.z)).length_squared() <= r2:
				_discovered.rpc(str(p.id))
				break


@rpc("authority", "call_local", "reliable")
func _discovered(id: String) -> void:
	if found.has(id):
		return
	found[id] = true
	for p: Dictionary in MapPlaces.list():
		if str(p.id) == id:
			var hud := get_tree().get_first_node_in_group("hud")
			if hud:
				hud.show_toast("Discovered: %s" % str(p.name).trim_suffix(" (raiders)"), 3.0)
			break


@rpc("authority", "call_remote", "reliable")
func _sync(ids: Array) -> void:
	for id: Variant in ids:
		found[str(id)] = true


func _on_peer(peer: int) -> void:
	if multiplayer.is_server():
		_sync.rpc_id(peer, found.keys())


# SaveDirector (host).
func host_save_state() -> Dictionary:
	return {"ids": found.keys()}


func host_load_state(saved: Variant) -> void:
	if not (saved is Dictionary) or not (saved as Dictionary).has("ids"):
		return  # a world from before D-208: keep the starting set (it will fill in as you walk around)
	found.clear()
	for id: String in MapPlaces.known_at_start():
		found[id] = true
	for id: Variant in (saved as Dictionary).ids:
		found[str(id)] = true
	if multiplayer.has_multiplayer_peer():
		_sync.rpc(found.keys())
