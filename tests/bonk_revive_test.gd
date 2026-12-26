# BonkReviveTest — D-133: Bonk revives a downed player. Offline world: the player is knocked down 6 m from Bonk ->
# he runs over and gets them up (well before they bleed out); then Bonk himself is downed and the player goes down
# again -> he must NOT revive (he's down). Results: tests/_look/bonk_revive_result.txt (ends with the failure count).
# Depends on: scenes/main.tscn, Bonk (group "bonk"), Player (life / health).
extends Node

var _log := PackedStringArray()
var _fails := 0


func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	main.world_picker.choose_new("zz revive")
	main.menu.play_offline.emit()
	await get_tree().create_timer(5.0).timeout
	var creator := get_tree().get_first_node_in_group("name_prompt")
	if creator and creator.visible:
		creator.submit("Tester")
	await get_tree().create_timer(0.5).timeout
	var me: Node3D = get_tree().get_first_node_in_group("local_player")
	get_tree().get_first_node_in_group("quests").host_set_flags({"companion_bonk": 1, "with_bonk": 1, "away_bonk": 1})  # D-217 he travels with you
	var bonk: Node3D = get_tree().get_first_node_in_group("bonk")
	bonk.global_position = me.global_position + me.global_basis.x * 6.0
	await get_tree().create_timer(1.0).timeout
	me.health.apply_damage(9999.0, -1)
	await get_tree().create_timer(0.3).timeout
	_check(me.life.is_downed(), "player knocked down (bleed-out %.0f s)" % me.life.net_bleed_left)
	var t := 0.0
	while me.life.is_downed() and t < 15.0:
		await get_tree().create_timer(0.25).timeout
		t += 0.25
	_check(not me.life.is_downed() and not me.health.is_dead(), "Bonk revived the player in %.1f s (6 m away)" % t)
	bonk.health.apply_damage(9999.0, -1)
	await get_tree().create_timer(0.3).timeout
	me.health.apply_damage(9999.0, -1)
	await get_tree().create_timer(6.0).timeout
	_check(me.life.is_downed() and bonk.life.is_downed(), "a downed Bonk doesn't revive anyone")
	_log.append("%d failure(s)" % _fails)
	var f := FileAccess.open("res://tests/_look/bonk_revive_result.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	SaveStore.delete(main.saves.world_slug)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	_log.append(("PASS " if ok else "FAIL ") + what)
	print("REVIVE: " + _log[-1])
