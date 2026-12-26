# FallTest - D-220: fall damage. The rule by numbers, then a real player body dropped from several heights onto a flat floor through
# Player._simulate as the host does (and into a pool). Writes tests/_look/fall_test.txt, last line "N failure(s)". Headless is fine.
# Depends on: scenes/player.tscn, MovementRules, NetClock, data/tuning/player_movement.json.
extends Node3D

var p: CharacterBody3D
var fails := 0
var lines := PackedStringArray()


func ok(what: String, good: bool) -> void:
	fails += 0 if good else 1
	lines.append(("PASS " if good else "FAIL ") + what)


func _ready() -> void:
	_box(Vector3(200, 1, 200), Vector3(0, -0.5, 0), 1)
	_box(Vector3(10, 0.1, 10), Vector3(50, 3.0, 0), 32)  # a water surface 3 m over the floor
	var clock := Node.new()
	clock.set_script(load("res://scripts/net/net_clock.gd"))
	add_child(clock)
	p = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	p.name = "1"
	add_child(p)
	for i in 3:
		await get_tree().physics_frame
	p.set_physics_process(false)
	var t: Dictionary = p.tuning
	var at := func(m: float) -> float: return MovementRules.fall_damage(sqrt(2.0 * 9.8 * m), 9.8, 100.0, t)
	ok("a jump costs nothing (%.1f)" % at.call(1.1), at.call(1.1) == 0.0)
	ok("4.9 m costs nothing", at.call(4.9) == 0.0)
	ok("10 m costs about half (%.0f)" % at.call(10.0), absf(at.call(10.0) - 54.0) < 1.0)
	ok("15 m and more is deadly", at.call(15.1) == 100.0 and at.call(37.0) == 100.0)
	await _drop(1.0, 0.0, 0.0)
	await _drop(4.5, 0.0, 0.0)
	await _drop(8.0, 25.0, 45.0)
	await _drop(12.0, 60.0, 85.0)
	await _drop(37.0, 100.0, 100.0)
	p.health.resist = 0.8
	await _drop(37.0, 100.0, 100.0)
	ok("armor is given back", is_equal_approx(p.health.resist, 0.8))
	p.health.resist = 0.0
	await _drop(20.0, 0.0, 0.0, 50.0)
	lines.append("%d failure(s)" % fails)
	print("\n".join(lines))
	DirAccess.make_dir_recursive_absolute("res://tests/_look")
	var f := FileAccess.open("res://tests/_look/fall_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	get_tree().quit()


func _drop(m: float, low: float, high: float, x := 0.0) -> void:
	p.health.reset()
	p.life.host_set_alive()
	p.global_position = Vector3(x, m, 0)
	p.velocity = Vector3.ZERO
	for i in 300:
		await get_tree().physics_frame
		p._simulate(Vector2.ZERO, 0, 0.0, 0.0)
	var lost: float = p.health.max_health - p.health.current
	ok("%.1f m%s: lost %.0f (%.0f-%.0f), %s" % [m, " into water" if x > 0.0 else "", lost, low, high,
		"down" if p.life.net_state != LifeState.ALIVE else "standing"], lost >= low and lost <= high)


func _box(size: Vector3, at: Vector3, layer: int) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.collision_layer = layer
	b.position = at
	b.add_child(c)
	add_child(b)
