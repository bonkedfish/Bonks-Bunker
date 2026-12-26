# HordeLook — D-155 zombie-driven motion (offline host): a few zombies crowding a house's front door slam it open
# (the door swings in, the doorway goes dark, a noise), a crowd round a glass pane breaks it, round a shelf tips it;
# the slammed door is in the save. Before / after shots of the door.
# Results: tests/_look/horde_result.txt (ends with the failure count); horde_*.png.
# Depends on: tests/look_bench.gd, HordeMotion, PhysPropDirector, ZombieDirector (its pool), the D-155 cell bake.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node
var hm: Node
var pp: Node
var zd: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz horde", "horde")
	b.hour(11.0)
	hm = get_tree().get_first_node_in_group("horde_motion")
	pp = get_tree().get_first_node_in_group("phys_props")
	zd = get_tree().get_first_node_in_group("zombie_director")
	b.check(hm != null and zd != null, "HordeMotion and the zombie pool are there")
	if hm == null or zd == null:
		b.finish("horde_result.txt")
		return
	await b.spot("street")
	await get_tree().create_timer(1.0).timeout
	b.lines.append("doors known near home: %d" % hm._doors.size())
	var id := _nearest_door()
	if id >= 0:
		var d: Array = hm._doors[id]
		var hinge: Vector3 = d[0]
		var out: Vector3 = d[5]
		var mid := hinge + Basis(Vector3.UP, float(d[1])) * Vector3(float(d[2]) * 0.5, 1.0, 0.0)
		var cam := mid + out * 5.0 + Vector3.UP * 0.6
		await b.shot("door_before", cam, mid)
		var slams0: int = hm.slams
		var front := mid + out * 0.8 + Vector3.DOWN * 1.0
		for k in 4:
			_zombie_at(front + Basis(Vector3.UP, float(d[1])) * Vector3(-0.6 + 0.4 * k, 0.0, 0.3 * (k % 2)))
		b.me.global_position = cam + out * 25.0  # far enough that they don't come for the player at once
		await get_tree().create_timer(0.8).timeout
		b.check(hm.slams == slams0 + 1 and hm._slammed.has(id), "four zombies at the door slammed it open")
		_clear_zombies()
		await b.shot("door_after", cam, mid, 1.0)
		var saved: Dictionary = hm.host_save_state()
		b.check(str(id) in Array(saved.slammed), "the slammed door is in the save state")
	else:
		b.check(false, "a house door near home")
	if pp:
		await b.spot("downtown")  # the storefronts with panes and shelves
		await get_tree().create_timer(1.0).timeout
		for kind in ["glass_pane", "shelf"]:
			var sid := _nearest_spot(kind)
			if sid < 0:
				b.lines.append("no %s spot in the loaded cells" % kind)
				continue
			var spot_at: Vector3 = (pp._spots[sid][1] as Transform3D).origin
			await b.go(spot_at + Vector3(0, 1.0, 12.0))
			var pid := sid if pp._bodies.has(sid) else _nearest_prop(kind)
			if pid < 0:
				b.check(false, "a %s body came up near the player" % kind)
				continue
			var body: RigidBody3D = pp._bodies[pid]
			var at := body.global_position
			await b.shot(kind + "_before", at + Vector3(3.0, 1.5, 3.0), at)
			var breaks0: int = pp.breaks
			for k in 4:
				_zombie_at(at + Vector3(cos(k * 1.2) * 1.0, -0.8, sin(k * 1.2) * 1.0 + 0.8))
			await get_tree().create_timer(2.0).timeout
			if kind == "glass_pane":
				b.check(pp.breaks > breaks0, "a crowd round the pane broke it")
			else:
				var up := body.global_basis.y.dot(Vector3.UP) if is_instance_valid(body) else 0.0
				b.check(up < 0.7, "a crowd round the shelf tipped it (up %.2f)" % up)
			await b.shot(kind + "_after", at + Vector3(3.0, 1.5, 3.0), at, 0.5)
			_clear_zombies()
	b.finish("horde_result.txt")


func _zombie_at(p: Vector3) -> void:
	for z in zd._pool:
		if not z.net_active:
			z.activate(p)
			return


func _clear_zombies() -> void:
	for z in zd._pool:
		if z.net_active:
			z.deactivate()


func _nearest_door() -> int:
	var best := -1
	var at: Vector3 = b.me.global_position
	for id: int in hm._doors:
		if hm._slammed.has(id):
			continue
		var p: Vector3 = hm._doors[id][0]
		if best < 0 or p.distance_to(at) < (hm._doors[best][0] as Vector3).distance_to(at):
			best = id
	return best


func _nearest_spot(kind: String) -> int:
	var best := -1
	var at: Vector3 = b.me.global_position
	for id: int in pp._spots:
		if str(pp._spots[id][0]) != kind or pp._broken.has(id):
			continue
		var p: Vector3 = (pp._spots[id][1] as Transform3D).origin
		if best < 0 or p.distance_to(at) < (pp._spots[best][1] as Transform3D).origin.distance_to(at):
			best = id
	return best


func _nearest_prop(kind: String) -> int:
	var best := -1
	var at: Vector3 = b.me.global_position
	for id: int in pp._bodies:
		if str(pp._spots[id][0]) != kind:
			continue
		var p: Vector3 = (pp._bodies[id] as Node3D).global_position
		if best < 0 or p.distance_to(at) < (pp._bodies[best] as Node3D).global_position.distance_to(at):
			best = id
	return best
