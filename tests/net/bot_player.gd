# BotPlayer - the player body with scripted input instead of a keyboard (headless has no captured mouse); D-221 N, tests only.
# Depends on: player.gd. Used by: NetYard.
extends "res://scripts/player/player.gd"

var bot_move := Vector2.ZERO
var bot_flags := 0
var bot_turn := 0.0   # rad/s


func _read_local_move() -> Vector2:
	yaw = wrapf(yaw + bot_turn * get_physics_process_delta_time(), -PI, PI)
	return bot_move


func _read_local_flags() -> int:
	return bot_flags | WeaponHolder.slot_flags(selected_slot)
