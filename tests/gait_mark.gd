# Stands in for a player in gait strips and tests (D-214): just enough of one to be looked at and reached for.
extends Node3D

class Life:
	var hurt := 0.0

	func is_dead() -> bool:
		return false

	func apply_damage(d: float, _peer: int) -> void:
		hurt += d

var hit_radius := 0.35
var net_yaw := 0.0
var health := Life.new()
