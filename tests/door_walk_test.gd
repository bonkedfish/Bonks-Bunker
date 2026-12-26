# DoorWalkTest - D-216: a body of the player's size walks from the road through the front door of the casino and the club in the real
# game, straight on, and must end up inside. Result tests/_look/door_walk.txt. Depends on: tests/look_bench.gd, both landmarks.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const SPEED := 3.0

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz doors", "door")
	var casino := Vector3(-214.7, 0.0, -1830.3)
	await b.go(casino + Vector3(0, 150, -34))
	await b.go(casino + Vector3(8, b.ground_y(casino + Vector3(8, 0, -34)) + 1.0, -34))
	await get_tree().create_timer(5.0).timeout
	await _walk("casino", Transform3D(Basis.IDENTITY, casino), [Vector3(0, 0, -36), Vector3(0, 0, -14)])
	var club_at := Vector3(1874.0, 0.0, -1433.0)
	await b.go(club_at + Vector3(-25, 150, 0))
	await b.go(club_at + Vector3(-25, b.ground_y(club_at + Vector3(-25, 0, 0)) + 1.0, 0))
	await get_tree().create_timer(5.0).timeout
	var club := get_tree().get_first_node_in_group("club_floors") as Node3D
	await _walk("club", club.global_transform, [Vector3(0, 0, -24), Vector3(0, 0, -16), Vector3(0, 0, -12.6)])
	b.finish("door_walk.txt")


func _walk(label: String, place: Transform3D, way: Array) -> void:
	var body := CharacterBody3D.new()
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	shape.shape = cap
	shape.position.y = 0.9
	body.add_child(shape)
	body.collision_layer = 0
	body.collision_mask = 1
	body.floor_max_angle = deg_to_rad(46)
	b.main.add_child(body)
	var at: Vector3 = place * (way[0] as Vector3)
	at.y = b.ground_y(at) + 0.3
	body.global_position = at
	for i in range(1, way.size()):
		var to: Vector3 = place * (way[i] as Vector3)
		var left := 0.0
		for tick in 60 * 15:
			await get_tree().physics_frame
			var d := (to - body.global_position) * Vector3(1, 0, 1)
			left = d.length()
			if left < 0.3:
				break
			var v := d.normalized() * SPEED
			body.velocity = Vector3(v.x, body.velocity.y - 0.3 if not body.is_on_floor() else -0.5, v.z)
			body.move_and_slide()
		var what := []
		for k in body.get_slide_collision_count():
			var c := body.get_slide_collision(k)
			what.append("%s %.2f m up" % [(c.get_collider() as Node).name, c.get_position().y - body.global_position.y])
		b.check(left < 0.3, "%s: walked to %s (%.1f m short), stands at %s, touches %s" % [label, way[i], left, (place.affine_inverse() * body.global_position).snappedf(0.1), what])
	body.queue_free()
