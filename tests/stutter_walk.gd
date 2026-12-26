# StutterWalk - D-191: the user saw lag and stutters. Runs at sprint speed (7 m/s) along fixed routes - the home
# street into bonk_house and out, then home toward downtown (brix), then through Kenwood - moving the player and the
# camera every frame (the world streamer, PropStream and the probe cap all react as in play), and logs every frame
# over 33 ms with what was going on, plus per-route counts. Results: tests/_look/stutter_walk_result.txt.
# Depends on: tests/look_bench.gd, PropStream, InteriorLook.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const SPEED := 7.0

var b: Node
var _spikes := 0
var _frames := 0
var _worst := 0.0


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz stutter walk", "stutter_walk")
	b.hour(14.0)
	var house := get_tree().root.find_child("bonk_house", true, false) as Node3D
	var brix := get_tree().root.find_child("brix", true, false) as Node3D
	var kenwood := get_tree().root.find_child("kenwood", true, false) as Node3D
	var st: Array = await b.spot("street")
	await get_tree().create_timer(3.0).timeout
	await _run("street -> into bonk_house -> out", [st[0], house.global_position, st[1]])
	var toward: Vector3 = (brix.global_position - (st[1] as Vector3)) * Vector3(1, 0, 1)
	await _run("home -> 700 m toward downtown", [st[1], (st[1] as Vector3) + toward.normalized() * 700.0])
	var k := kenwood.global_position
	await b.go(k + Vector3(-40, 2, 0))
	await _run("through Kenwood", [k + Vector3(-40, 0, 0), k, k + Vector3(40, 0, 0)])
	b.finish("stutter_walk_result.txt")


func _run(label: String, pts: Array) -> void:
	_spikes = 0
	_frames = 0
	_worst = 0.0
	var t0 := Time.get_ticks_msec()
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var z: Vector3 = pts[i + 1]
		var d := Vector3(z.x - a.x, 0, z.z - a.z)
		var dist := d.length()
		var walked := 0.0
		while walked < dist:
			var dt := get_process_delta_time()
			walked += SPEED * minf(dt, 0.05)
			var p := a + d.normalized() * minf(walked, dist)
			p.y = b.ground_y(p) + 1.7
			b.look(p, p + d.normalized() * 10.0 + Vector3.DOWN * 0.5)
			await get_tree().process_frame
			var ms := get_process_delta_time() * 1000.0
			_frames += 1
			_worst = maxf(_worst, ms)
			if ms > 33.0:
				_spikes += 1
				if _spikes <= 25:
					b.lines.append("  %s: %.0f ms at %.1f s (%s)" % [label, ms, (Time.get_ticks_msec() - t0) / 1000.0, _what()])
	b.lines.append("ROUTE %s: %d frames, %d over 33 ms, worst %.0f ms, %.1f s" % [label, _frames, _spikes, _worst, (Time.get_ticks_msec() - t0) / 1000.0])


func _what() -> String:
	var live := 0
	var loading := 0
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if n is PropStream:
			live += (n as PropStream).live_count()
			if (n as PropStream)._wanted and (n as PropStream)._next < (n as PropStream).props.size():
				loading += 1
	var rid := get_viewport().get_viewport_rid()
	return "props built %d, streams loading %d, objects %d | process %.0f, physics %.0f, navigation %.0f, render CPU %.0f, GPU %.0f ms" % [live, loading,
		Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000.0,
		RenderingServer.viewport_get_measured_render_time_cpu(rid), RenderingServer.viewport_get_measured_render_time_gpu(rid)]
