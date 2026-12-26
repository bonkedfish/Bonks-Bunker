# ActivityLockTest - D-202 no weapons during games: the local player joins each kind of activity that takes a seat
# with E (futsal, pool, a casino table, the pickleball court), and while in it the gun is put away (viewmodel hidden,
# WeaponHolder net_mesh "" so others see empty hands), 1 / 2 / 3 don't switch, fire / aim do nothing; after leaving
# the gun comes back. Results: tests/_look/activity_lock_result.txt. Depends on: tests/look_bench.gd, the activity
# nodes (group "activities").
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz activity lock", "activity_lock")
	var me: Node = b.me
	me.camera.make_current()
	var done := {}
	var acts := get_tree().get_nodes_in_group("activities").duplicate()
	b.lines.append("activities loaded at start: %d" % acts.size())
	for a: Node in acts:
		if not is_instance_valid(a) or not a.has_method("request_use"):
			continue
		var cls := (a.get_script() as Script).get_global_name()
		if done.has(cls):
			continue
		await b.go((a as Node3D).global_position + Vector3(0, 3, 6))
		await get_tree().create_timer(1.5).timeout
		var spot: Node3D = null
		for sp in get_tree().get_nodes_in_group("sport_spots"):
			if sp.get_meta("target", null) == a:
				spot = sp
				break
		if spot == null:
			b.lines.append("%s: no E spot found" % cls)
			continue
		done[cls] = true
		var idx := int(spot.get_meta("index", 0))
		me.global_position = spot.global_position + Vector3(0, 0.2, 0)
		me.velocity = Vector3.ZERO
		await get_tree().create_timer(1.0).timeout
		var before := str(me.weapons.net_mesh)
		a.request_use.rpc_id(1, idx)
		await get_tree().create_timer(1.5).timeout
		var in_it: bool = a.has_player(int(me.peer_id))
		var slot0: int = me.selected_slot
		Input.action_press("weapon_2")
		await get_tree().process_frame
		await get_tree().process_frame
		Input.action_release("weapon_2")
		await get_tree().create_timer(0.3).timeout
		b.check(in_it and me.busy_activity() and str(me.weapons.net_mesh) == "" and not me.viewmodel.visible and me.selected_slot == slot0,
			"%s: in it %s, busy %s, held '%s' (was '%s'), first-person gun shown %s, slot %d -> %d" % [cls, in_it, me.busy_activity(),
			me.weapons.net_mesh, before, me.viewmodel.visible, slot0, me.selected_slot])
		if a.has_player(int(me.peer_id)):
			a.request_use.rpc_id(1, idx)
		await get_tree().create_timer(1.5).timeout
		if a.has_player(int(me.peer_id)):  # golf and the Drop Zone games end by walking off
			me.global_position += Vector3(1500, 0, 0)  # off even the 18-hole course
			me.velocity = Vector3.ZERO
			await get_tree().create_timer(2.5).timeout
		b.check(not a.has_player(int(me.peer_id)) and str(me.weapons.net_mesh) == before, "%s: left, gun back ('%s')" % [cls, me.weapons.net_mesh])
	b.lines.append("activity kinds tried: %s" % str(done.keys()))
	b.finish("activity_lock_result.txt")
