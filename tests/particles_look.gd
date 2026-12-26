# ParticlesLook — D-145 ambient particles: drifting leaves in a breezy street, dusk insects, far-off smoke over the
# listed landmarks, cold-morning breath on a player, each before (AmbientParticles hidden) / after; the caps (amount
# x tier) and the low tier (none). Perf before / after in the street, an interior and the middle of the map.
# Results: tests/_look/particles_result.txt (ends with the failure count); particles_*.png.
# Depends on: tests/look_bench.gd, AmbientParticles, DayNightRules, Graphics.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node
var ap: AmbientParticles


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz particles", "particles")
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if n is AmbientParticles:
			ap = n
	b.check(ap != null, "WeatherDirector made AmbientParticles")
	if ap == null:
		b.finish("particles_result.txt")
		return
	var cfg := DataLoader.load_json("res://data/art/particles.json")
	b.check(ap.leaves.amount == int(cfg.leaves.amount) and ap.insects.amount == int(cfg.insects.amount),
		"caps: leaves %d, insects %d (x1 on high)" % [ap.leaves.amount, ap.insects.amount])
	b.lines.append("smoke columns %d, breath emitters %d" % [ap.smoke.size(), ap.breath.size()])
	b.check(ap.smoke.size() > 0 and ap.smoke.size() <= int(cfg.smoke.max_columns), "smoke columns at the listed landmarks, capped")
	var st: Array = await b.spot("street")
	b.hour(14.0)
	b.weather("clear", true)
	ap.visible = false
	await b.shot("street_before", st[0], st[1])
	var s0: Dictionary = await b.perf("street before (high)")
	ap.visible = true
	await get_tree().create_timer(6.0).timeout  # leaves fill the box
	await b.shot("street_after", st[0], st[1])
	var s1: Dictionary = await b.perf("street after (high)")
	b.lines.append("street cost: GPU %+.2f ms, %+d draw calls" % [float(s1.gpu) - float(s0.gpu), int(s1.dc) - int(s0.dc)])
	b.check(float(s1.gpu) - float(s0.gpu) < 1.0, "particles cost under 1 ms of GPU in the street")
	b.check(ap.leaves.emitting, "leaves drift in clear weather")

	var smoke_at: Vector3 = ap.smoke[0].global_position if not ap.smoke.is_empty() else st[1]
	var away := Vector3(1, 0, 0.4).normalized() * 300.0
	await b.go(smoke_at + away + Vector3.UP * 30.0)
	var eye := smoke_at + away
	eye.y = b.ground_y(eye) + 12.0
	await b.shot("smoke_far", eye, smoke_at + Vector3.UP * 35.0, 10.0)
	await b.go(st[0] + Vector3.UP * 30.0)

	var dusk := 19.5
	var dn := get_tree().get_first_node_in_group("daynight")
	for h in range(170, 220):
		if DayNightRules.dusk_factor(h / 10.0, dn.tuning) > 0.6:
			dusk = h / 10.0
			break
	b.hour(dusk)
	await get_tree().create_timer(1.0).timeout
	b.check(ap.insects.emitting, "insects out at dusk (%.1f h)" % dusk)
	var low := [st[0] + Vector3.DOWN * 0.4, st[0] + (st[1] - st[0]).normalized() * 5.0 + Vector3.UP * 0.3]  # against the sky
	await b.shot("dusk_insects", low[0], low[1], 4.0)

	b.hour(7.6)
	await get_tree().create_timer(4.0).timeout
	var me: Node3D = b.me
	me.global_position = st[0] + Vector3.DOWN * 1.7
	var face := me.global_position + Vector3.UP * 1.62
	var front := face - me.global_basis.z * 0.9 + me.global_basis.x * 0.6
	var bi := 0
	var players := get_tree().get_nodes_in_group("players")
	for i in mini(players.size(), ap.breath.size()):
		if players[i] == me:
			bi = i
	b.check(ap._breath_in[bi] > 0.0 or ap.breath[bi].emitting, "cold morning: breath puffs (player %d)" % bi)
	b.cam.make_current()
	b.cam.global_position = front
	b.cam.look_at(face - me.global_basis.z * 0.3)
	for i in 300:  # catch a puff
		await get_tree().process_frame
		if ap.breath[bi].emitting:
			break
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/particles_breath.png"))
	b.lines.append("shot particles_breath.png")
	b.hour(14.0)

	var room: Array = await b.spot("interior")
	ap.visible = false
	var i0: Dictionary = await b.perf("interior before (high)")
	ap.visible = true
	var i1: Dictionary = await b.perf("interior after (high)")
	b.lines.append("interior: GPU %+.2f ms" % (float(i1.gpu) - float(i0.gpu)))
	var mid: Array = await b.spot("mid")
	ap.visible = false
	var m0: Dictionary = await b.perf("mid-map before (high)")
	ap.visible = true
	await b.shot("mid_after", mid[0], mid[1])
	var m1: Dictionary = await b.perf("mid-map after (high)")
	b.lines.append("mid-map: GPU %+.2f ms" % (float(m1.gpu) - float(m0.gpu)))
	b.check(float(GraphicsRules.load_data().tiers.low.ambient_particles) == 0.0, "low tier: no ambient particles")
	b.finish("particles_result.txt")
