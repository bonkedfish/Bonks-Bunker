# BonkStillProbe - D-214: Bonk following a player who then stands still by the street: his state, clip and speeds ten times a
# second for 12 s. Fails if he shows a walk / run clip while he has not moved for a second. Writes tests/_look/bonk_still.txt.
# Depends on: tests/look_bench.gd, Bonk.
extends Node

const Bench := preload("res://tests/look_bench.gd")


func _ready() -> void:
	var b: Node = Bench.new()
	add_child(b)
	await b.start("zz bonk", "bstill")
	b.hour(15.5)
	await b.spot("street")
	var k: Node = null
	for n: Node in get_tree().root.find_children("*", "CharacterBody3D", true, false):
		if n.get_script() and str(n.get_script().resource_path).ends_with("companion.gd"):
			k = n
	var last: Vector3 = k.global_position
	var still := 0.0
	var bad := 0
	for i in 120:
		await get_tree().create_timer(0.1).timeout
		var a: CharacterAnimator = k.body
		var moved: float = Vector2(k.global_position.x - last.x, k.global_position.z - last.z).length()
		last = k.global_position
		still = still + 0.1 if moved < 0.01 else 0.0
		if still > 1.0 and a._current in ["walk", "jog", "run"]:
			bad += 1
		if i % 3 == 0:
			b.lines.append("%.1f pos %s moved %.3f vel %s floor %s wall %s | state %s move %s fast %s leader %.1f | clip %s playing %s speed %.2f cruise %.2f way %.2f at %.2f" % [i * 0.1,
				k.global_position.snappedf(0.01), moved, k.velocity.snappedf(0.01), k.is_on_floor(), k.is_on_wall(), k.brain.state, k.brain.wants_move, k.brain.move_fast,
				k.global_position.distance_to(b.me.global_position), a._current, a._player.is_playing(), a._speed, a._cruise, a._way, a._player.current_animation_position])
	b.check(bad == 0, "Bonk stands when he stands (%d of 120 looks wrong)" % bad)
	b.finish("bonk_still.txt")
