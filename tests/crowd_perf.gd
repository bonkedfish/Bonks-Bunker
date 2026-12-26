# CrowdPerf — D-168/D-169 smoothness: six MakeHuman players (co-op max) built with random looks in front of the
# camera at the street spot, walking in circles / standing, vs the same view without them. Logs each body's build
# time (the hitch when a player joins), the CharacterAnimator.update cost per frame for all six, and bench perf.
# Results: tests/_look/crowd_result.txt, crowd_view.png. Depends on: tests/look_bench.gd, AppearanceRules.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node
var crowd: Array[CharacterAnimator] = []
var centres: Array[Vector3] = []
var t := 0.0
var upd := 0.0  # ms spent in CharacterAnimator.update since the last reset
var frames := 0


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz crowd", "crowd")
	b.hour(14.0)
	var v: Array = await b.spot("street")
	var eye: Vector3 = v[0]
	var fwd := ((v[1] as Vector3) - eye)
	fwd.y = 0.0
	fwd = fwd.normalized()
	await b.perf("street without players (high)")
	var rng := RandomNumberGenerator.new()
	rng.seed = 169
	for i in 6:
		var look := AppearanceRules.random_look(rng)
		var a := CharacterAnimator.new()
		add_child(a)
		var t0 := Time.get_ticks_usec()
		a.set_model(AppearanceRules.model_of(look), false, AppearanceRules.dress(look))
		b.lines.append("player %d build %.0f ms %s" % [i, (Time.get_ticks_usec() - t0) / 1000.0, JSON.stringify(look)])
		var c := eye + fwd * (4.0 + i * 1.6) + fwd.cross(Vector3.UP) * (float(i % 3) - 1.0) * 1.8
		c.y = b.ground_y(c)
		centres.append(c)
		a.global_position = c
		crowd.append(a)
	await b.shot("view", eye, eye + fwd * 8.0 + Vector3(0, -0.6, 0), 1.0)
	upd = 0.0
	frames = 0
	await b.perf("street with 6 players (high)")
	b.lines.append("CharacterAnimator.update for all 6: %.3f ms per frame" % (upd / maxi(frames, 1)))
	crowd.clear()
	b.finish("crowd_result.txt")


func _process(dt: float) -> void:
	t += dt
	for i in crowd.size():
		var a := crowd[i]
		if i % 2 == 0:  # half walk a 1.5 m circle at walking pace, half stand
			var ang := t * 4.5 / 1.5 + i
			a.global_position = centres[i] + Vector3(cos(ang), 0, sin(ang)) * 1.5
			a.rotation.y = -ang
		var u0 := Time.get_ticks_usec()
		a.update(dt, false, false, 100.0, false, false)
		upd += (Time.get_ticks_usec() - u0) / 1000.0
	frames += 1
