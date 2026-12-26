# ZombieHitLook — D-175 zombie hit reactions: a shambler and a brute stand in front of a house door facing the
# camera; each takes a 20 % hit (host) - shots before, 0.12 s after (knocked back) and 0.45 s after (sprung past
# upright), checks the flinch moved the Body, less for the bigger brute, and that the host staggers it.
# Results: tests/_look/zombie_hit_look.txt; zhit_<type>_<before|hit|follow>.png. Depends on: tests/look_bench.gd,
# ZombieDirector pool, Zombie.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz zombie hit", "zhit")
	b.hour(12.5)
	var ex: Dictionary = DataLoader.load_json("res://world/generated/cells/index.json").get("house_examples", {})
	var door: Array = ex.get("porch", ex.get("house", []))
	var dp := Vector3(door[0], door[1], door[2])
	var out := Vector3(door[3], 0, door[4]).normalized()
	await b.go(dp + out * 6.0 + Vector3.UP * 3.0)
	var zd: Node = get_tree().get_first_node_in_group("zombie_director")
	var peak := {}
	for i in 2:
		var kind: String = ["zombie_shambler", "zombie_brute"][i]
		var z: Node = zd._pool[i]
		z.net_enemy = kind
		var at: Vector3 = dp + out * 3.2
		at.y = b.ground_y(at)
		z.activate(at, atan2(-out.x, -out.z))
		z.frozen = true  # no AI, but visuals keep running
		var eye: Vector3 = at + out * 4.0 + out.cross(Vector3.UP).normalized() * 2.5 + Vector3.UP * 1.6
		var aim: Vector3 = at + Vector3.UP * 1.2
		await b.shot("%s_before" % kind, eye, aim, 1.0)
		z.health.apply_damage(z.health.max_health * 0.2, 1)
		var most := 0.0
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 120:
			await get_tree().process_frame
			most = maxf(most, z.body.fight.react.tilt.length())
		await b.shot("%s_hit" % kind, eye, aim, 0.0)
		b.check(z._stagger_left > 0.0, "%s: the host staggers it (%.2f s)" % [kind, z._stagger_left])
		var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 330:
			await get_tree().process_frame
			most = maxf(most, z.body.fight.react.tilt.length())
		await b.shot("%s_follow" % kind, eye, aim, 0.0)
		peak[kind] = most
		b.lines.append("%s: peak knock-back %.1f deg (size %.2f)" % [kind, rad_to_deg(most), z.size])
		b.check(most > deg_to_rad(2.0), "%s: the hit moved its body" % kind)
		z.deactivate()
	b.check(float(peak.get("zombie_brute", 1.0)) < float(peak.get("zombie_shambler", 0.0)), "the brute flinches less than a shambler")
	b.finish("zombie_hit_look.txt")
