# PlaceDoorTest - D-224: the police station's armoury and cells as PlaceDoors: shut and solid in the game, locked without the key, open with it, too far away = nothing,
# a dead player opens nothing, the state goes into the save and comes back. "N failure(s)". Depends on: PlaceDoor, PlaceDoors, world/landmarks/places/police.scn.
extends Node3D

var fails := 0


class Who extends Node3D:
	var peer_id := 1
	var keys := {}
	var dead := false
	var health := self
	var inventory := self
	func is_dead() -> bool: return dead
	func count(id: String) -> int: return int(keys.get(id, 0))


func _ready() -> void:
	var loader := Node.new()
	loader.add_to_group("landmark_loader")
	add_child(loader)
	var keeper: Node = load("res://scripts/world/place_doors.gd").new()
	add_child(keeper)
	var n: Node3D = load("res://world/landmarks/places/police.scn").instantiate()
	add_child(n)
	await get_tree().physics_frame
	var doors := {}
	for d: PlaceDoor in get_tree().get_nodes_in_group("place_doors"):
		doors[d.door_id] = d
	_ok(doors.size() == 5, "five doors")
	var a: PlaceDoor = doors.get("police_armoury")
	var c: PlaceDoor = doors.get("police_cell_1")
	_ok(a != null and c != null, "armoury and cell 1")
	var who := Who.new()
	who.add_to_group("players")
	add_child(who)
	var mid := a.to_global(Vector3(a.width * 0.5, 1.0, -0.6))
	_ok(_blocked(mid), "a shut door is solid")
	who.global_position = a.global_position + Vector3(9, 0, 0)
	a.request_use(0)
	_ok(not a.unlocked, "too far away")
	who.global_position = a.global_position + Vector3(0.5, 0, -1)
	a.request_use(0)
	_ok(not a.unlocked and not a.open, "locked without the key")
	who.keys["key_armoury"] = 1
	who.dead = true
	a.request_use(0)
	_ok(not a.open, "the dead open nothing")
	who.dead = false
	a.request_use(0)
	_ok(a.unlocked and a.open, "the key opens it")
	await get_tree().create_timer(1.2).timeout
	await get_tree().physics_frame
	_ok(not _blocked(mid), "the way is free")
	who.global_position = c.global_position + Vector3(0.5, 0, -1)
	c.request_use(0)
	_ok(c.open, "a cell needs no key")
	var saved: Dictionary = keeper.host_save_state()
	saved = JSON.parse_string(JSON.stringify(saved))
	c.request_use(0)
	a._set_state(false, false, true)
	keeper.host_load_state(saved)
	_ok(a.open and a.unlocked and c.open, "both open again from the save")
	print("%d failure(s)" % fails)
	get_tree().quit(1 if fails else 0)


func _blocked(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3(0, 0, 1.2), 1)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _ok(good: bool, what: String) -> void:
	print(("PASS " if good else "FAIL ") + what)
	fails += 0 if good else 1
