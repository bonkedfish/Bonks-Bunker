# ZombieStreetLook - D-214 zombies in the real street in front of Bonk's house: a crowd of 20 wanders, then hunts the
# (invulnerable) player, one is shot in the chest and leg, a dozen are killed with pistol / shotgun / bat blows and lie there; every step
# as pictures and with its cost (GPU, draw calls, frame). Also the frame spikes while they die. Results:
# tests/_look/zombie_street.txt, zstreet_*.png. Depends on: tests/look_bench.gd, ZombieDirector pool, Zombie, BloodFx.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const KINDS := ["zombie_shambler", "zombie_shambler", "zombie_shambler", "zombie_shambler", "zombie_shambler", "zombie_shambler",
	"zombie_shambler", "zombie_shambler", "zombie_shambler", "zombie_shambler", "zombie_runner", "zombie_spitter", "zombie_riot", "zombie_bloater",
	"zombie_shambler", "zombie_shambler", "zombie_shambler", "zombie_runner", "zombie_brute", "zombie_shambler"]

var b: Node
var crowd: Array[Node] = []
var _worst := 0.0


func _process(delta: float) -> void:
	_worst = maxf(_worst, delta * 1000.0)


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz zombie street", "zstreet")
	b.hour(15.5)
	var v: Array = await b.spot("street")
	var eye: Vector3 = v[0]
	var ahead: Vector3 = (v[1] - eye) * Vector3(1, 0, 1)
	ahead = ahead.normalized()
	var side := ahead.cross(Vector3.UP).normalized()
	await get_tree().create_timer(4.0).timeout
	b.me.global_position = Vector3(eye.x, b.ground_y(eye) + 0.1, eye.z) - ahead * 0.5
	await b.perf("street, no zombies")
	var zd: Node = get_tree().get_first_node_in_group("zombie_director")
	for i in KINDS.size():
		var z: Node = zd._pool[i]
		var at := eye + ahead * (7.0 + 1.9 * floorf(i / 4.0) + 0.6 * (i % 3)) + side * (1.9 * (i % 4 - 1.5) + 0.5 * (i % 2))
		at.y = b.ground_y(at) + 0.05
		z.net_enemy = KINDS[i]
		z.activate(at, atan2(ahead.x, ahead.z) + (i * 0.7))
		z.set_physics_process(true)
		crowd.append(z)
	_freeze(true)
	var look := eye + ahead * 9.0 + Vector3.DOWN * 0.7
	await b.shot("1_idle", eye, look, 2.0)
	await b.perf("20 zombies standing")
	for i in 4:  # the first row, close
		var z: Node = crowd[i]
		var face: Vector3 = z.global_position + Vector3.UP * z._height * 0.86
		await b.shot("2_close_%d" % i, face + (eye - face).normalized() * 1.9, face + Vector3.DOWN * 0.15, 0.4)
	_freeze(false)
	for z in crowd:
		z.hear(eye)
	for i in 5:
		await b.shot("3_hunt_%d" % i, eye, look, 0.5)
	await b.perf("20 zombies hunting")
	_freeze(true)
	await get_tree().create_timer(0.3).timeout
	var bf := BloodFx.of(get_tree())
	var one: Node = crowd[1]
	for part: Array in [["chest", 0.72], ["leg", 0.28], ["head", 0.93]]:
		var at: Vector3 = one.global_position + Vector3.UP * one._height * float(part[1])
		bf.note_shot(eye, at)
		one.health.apply_damage(one.health.max_health * 0.16, 1)
		await b.shot("4_hit_%s" % part[0], eye + (one.global_position - eye) * 0.45, one.global_position + Vector3.UP * 1.1, 0.12)
		await get_tree().create_timer(0.6).timeout
	_freeze(false)
	await get_tree().create_timer(0.4).timeout
	_worst = 0.0
	var killed := 0
	for i in range(0, 14):
		var z: Node = crowd[i]
		if z.health.is_dead():
			continue
		var at: Vector3 = z.global_position + Vector3.UP * z._height * [0.7, 0.92, 0.55][i % 3]
		if i % 4 == 3:
			bf.note_point(at)
		else:
			bf.note_shot(eye, at, "pellets" if i % 4 == 2 else "shot")
		z.health.down_once = false
		z.health.apply_damage(z.health.max_health * 3.0, 1)
		killed += 1
		if i in [0, 4, 8, 12]:
			await b.shot("5_fall_%d" % i, eye, look, 0.22)
		await get_tree().create_timer(0.35).timeout
	b.lines.append("%d killed over 5 s: longest frame %.1f ms (pictures included)" % [killed, _worst])
	_freeze(true)
	_worst = 0.0
	await get_tree().create_timer(4.0).timeout
	b.lines.append("4 s after: longest frame %.1f ms" % _worst)
	await b.shot("6_corpses", eye + Vector3.UP * 0.5, eye + ahead * 7.0 + Vector3.DOWN * 1.7, 0.3)
	await b.shot("6_corpses_side", eye + side * 5.0 + ahead * 6.0 + Vector3.UP * 0.8, eye + ahead * 9.0 + Vector3.DOWN * 1.7, 0.3)
	await b.perf("corpses in the street")
	var feet := crowd[16]
	await b.shot("7_feet", feet.global_position + Vector3(0.9, 0.45, 0.9), feet.global_position + Vector3.UP * 0.15, 0.3)
	b.check(killed >= 10, "a dozen killed")
	b.finish("zombie_street.txt")


func _freeze(on: bool) -> void:
	crowd[0].frozen = on  # static: every zombie
