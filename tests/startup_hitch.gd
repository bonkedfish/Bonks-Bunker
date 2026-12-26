# StartupHitch - measures the real start: main scene -> Play offline -> loading screen -> the first 40 s in the world
# (standing, then a slow 360 look and a short walk), then the inventory opened three times. Every frame logs its
# length, process / physics / render CPU / GPU times, shader pipelines compiled that frame and map cells added; frames
# over 25 ms are listed with what happened in them. Results: tests/_look/startup_hitch.txt.
# Depends on: scenes/main.tscn, LoadingScreen, WorldStreamer (cell_loaded), InventoryUI (group inventory_ui).
extends Node

const OUT := "res://tests/_look/startup_hitch.txt"
const Probe := preload("res://tests/probe_timer.gd")

var lines: PackedStringArray = []
var main: Node
var _t0 := 0
var _phase := "menu"
var _cells := 0
var _pipe_last := 0
var _rows: Array = []  # [t, ms, proc, phys, rcpu, gpu, pipes, cells, phase]
var _vp_rid: RID
var _added: Dictionary = {}  # class / scene name -> nodes added to the tree this frame
var _last_us := 0
var _probes: Array = []  # Probe nodes in processing order; probe i measures the nodes after it up to probe i+1
var _cost: Dictionary = {}  # label -> ms this frame
var _first_probe: Node
var _pf_us := 0  # when this frame's process_frame signal fired (coroutines resume after it)
var _end_us := 0  # when this script's _process ran last frame (end of node processing)
var _a_us := 0  # deferred stamp queued at the end of node processing (runs in the next frame's flush)
var _b_us := 0  # deferred stamp queued by _a (runs after everything else in that flush)
var _c_us := 0  # the last process_frame handler (connected one-shot each frame): pf -> c = signal handlers
var _dumped := 0
var _d_us := 0  # a deferred call queued by _c: c -> d = the process-step deferred-call flush


func _ready() -> void:
	process_priority = 1000000  # after everything else: the probes already hold this frame's stamps
	Graphics.choice = "high"
	Graphics._apply()
	main = load("res://scenes/main.tscn").instantiate()
	get_parent().add_child.call_deferred(main)
	await get_tree().create_timer(1.5).timeout
	_vp_rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp_rid, true)
	_pipe_last = _pipes()
	get_tree().node_added.connect(_on_added)
	get_tree().process_frame.connect(func() -> void: _pf_us = Time.get_ticks_usec())
	_t0 = Time.get_ticks_msec()
	_last_us = Time.get_ticks_usec()
	_place_probes(main)
	main.world_picker.choose_new("zz startup hitch")
	_phase = "loading"
	var te := Time.get_ticks_usec()
	main.menu.play_offline.emit()
	lines.append("Play pressed: the press itself blocked %.0f ms" % ((Time.get_ticks_usec() - te) / 1000.0))
	var streamer: Node = null
	while streamer == null:
		await get_tree().process_frame
		streamer = get_tree().get_first_node_in_group("world_streamer")
	streamer.cell_loaded.connect(func(_c: Vector2i) -> void: _cells += 1)
	var t_load := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_load < 4000 or main.get_node_or_null("Loading") != null:
		await get_tree().process_frame
		if Time.get_ticks_msec() - t_load > 60000:
			break
	lines.append("loading screen gone after %.1f s" % ((Time.get_ticks_msec() - _t0) / 1000.0))
	var cr := main.get_node_or_null("UI/Creator")
	if cr:
		lines.append("character creator: open %s, prepare %d ms" % [cr.visible, int(cr.prepare_ms)])
		_phase = "creator"  # a player looking at the creator for a few seconds before pressing OK
		await _wait(4.0)
		lines.append("character creator after 4 s: worst prepare frame %d ms, worst single fit %d ms, prepared %s" % [int(cr.prepare_ms), int(cr.fit_ms), cr.prepared])
		if cr.visible:
			cr.submit("Bonk")
	var me: Node = get_tree().get_first_node_in_group("local_player")
	if me:
		me.health.invulnerable = true
	_phase = "stand"
	await _wait(10.0)
	_phase = "look360"
	var t := 0.0
	while t < 6.0 and me:
		await get_tree().process_frame
		t += get_process_delta_time()
		me.rotate_y(get_process_delta_time() * TAU / 6.0)
	_phase = "walk"
	if me:
		Input.action_press("move_forward")
	await _wait(12.0)
	Input.action_release("move_forward")
	_phase = "stand2"
	await _wait(8.0)
	var enc := get_tree().get_first_node_in_group("encounters")
	for id: String in ["stranded_driver", "drunk", "gambler"]:
		_phase = "enc_" + id
		var t_enc := Time.get_ticks_usec()
		var slot: int = enc.debug_force(id, me)
		lines.append("encounter %s opened in %.0f ms (slot %d)" % [id, (Time.get_ticks_usec() - t_enc) / 1000.0, slot])
		await _wait(1.5)
		if slot >= 0:
			enc.host_close(slot)
		await _wait(0.5)
	var inv := get_tree().get_first_node_in_group("inventory_ui")
	for i in 2:
		_phase = "inv_few_open_%d" % (i + 1)
		inv.open()
		await _wait(1.5)
		_phase = "inv_few_close_%d" % (i + 1)
		inv.close()
		await _wait(1.0)
	var all: Dictionary = DataLoader.load_json("res://data/items/items.json")  # now a full pack: every item
	for id: String in all:
		if all[id] is Dictionary and (all[id] as Dictionary).has("category"):
			me.inventory.host_add(id, 1)
	me.inventory.host_add("bottle_cap", 150)
	await _wait(0.5)
	for i in 3:
		_phase = "inv_open_%d" % (i + 1)
		inv.open()
		await _wait(1.5)
		_phase = "inv_close_%d" % (i + 1)
		inv.close()
		await _wait(1.5)
	_report()


# A probe before each child of `parent` (and one after the last): the gap between probes = that child's subtree.
func _place_probes(parent: Node) -> void:
	_first_probe = Probe.new()
	_first_probe.process_priority = -1000000
	get_parent().add_child(_first_probe)
	for c in parent.get_children():
		var pr := Probe.new()
		pr.label = str(c.name)
		parent.add_child(pr)
		parent.move_child(pr, c.get_index())
		_probes.append(pr)
	var end := Probe.new()
	end.label = "(end)"
	parent.add_child(end)
	_probes.append(end)


func _probe_costs() -> String:
	var out: Array = []
	for i in _probes.size() - 1:
		var a: Node = _probes[i]
		var b: Node = _probes[i + 1]
		var ms: float = (b.stamp - a.stamp) / 1000.0
		if ms > 3.0:
			out.append([ms, a.label])
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var txt: PackedStringArray = []
	for o: Array in out.slice(0, 4):
		txt.append("%s %.0f" % [o[1], o[0]])
	var before: float = (_probes[0].stamp - _first_probe.stamp) / 1000.0
	if before > 3.0:
		txt.append("before Main %.0f" % before)
	var after: float = (Time.get_ticks_usec() - _probes[-1].stamp) / 1000.0
	if after > 3.0:
		txt.append("after Main %.0f" % after)
	if (_c_us - _pf_us) > 100000 and _dumped < 3:
		_dumped += 1
		var who: PackedStringArray = []
		for con: Dictionary in get_tree().process_frame.get_connections():
			var cb: Callable = con.callable
			var o: Object = cb.get_object()
			var sc: Script = o.get_script() if o else null
			who.append("%s.%s%s" % [o.get_class() if o else "?", cb.get_method(), (" [%s]" % sc.resource_path) if sc else ""])
		lines.append("process_frame handlers at %.2f s: %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, ", ".join(who)])
	txt.append("signal handlers %.0f, deferred flush %.0f, then to nodes %.0f" % [(_c_us - _pf_us) / 1000.0,
		(_d_us - _c_us) / 1000.0, (_first_probe.stamp - _d_us) / 1000.0])
	txt.append("tail (deferred calls + render + physics) %.0f" % ((_pf_us - _end_us) / 1000.0))
	return ", ".join(txt)


func _wait(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _pipes() -> int:
	var n := 0
	for m in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH,
			Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW,
			Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += int(Performance.get_monitor(m))
	return n


func _on_added(n: Node) -> void:
	var k := ""
	var sc := n.get_script() as Script
	if sc:
		k = str(sc.get_global_name())
		if k == "":
			k = sc.resource_path.get_file()
	elif n.scene_file_path != "":
		k = n.scene_file_path.get_file()
	else:
		k = n.get_class()
	_added[k] = int(_added.get(k, 0)) + 1


func _top_added() -> String:
	var keys := _added.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(_added[a]) > int(_added[b]))
	var out: PackedStringArray = []
	for k: String in keys.slice(0, 5):
		out.append("%s x%d" % [k, int(_added[k])])
	return ", ".join(out)


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var wall := (now - _last_us) / 1000.0
	_last_us = now
	if _t0 == 0 or _phase == "menu":
		_added.clear()
		return
	var p := _pipes()
	_rows.append([(Time.get_ticks_msec() - _t0) / 1000.0, delta * 1000.0,
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		RenderingServer.viewport_get_measured_render_time_cpu(_vp_rid) + RenderingServer.get_frame_setup_time_cpu(),
		RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid), p - _pipe_last, _cells, _phase, wall, _top_added(), _probe_costs()])
	_pipe_last = p
	_cells = 0
	_added.clear()
	_end_us = Time.get_ticks_usec()
	get_tree().process_frame.connect(_stamp_c, CONNECT_ONE_SHOT)


func _stamp_c() -> void:
	_c_us = Time.get_ticks_usec()
	_stamp_d.call_deferred()


func _stamp_d() -> void:
	_d_us = Time.get_ticks_usec()


func _report() -> void:
	var by: Dictionary = {}
	for r: Array in _rows:
		var ph: String = r[8]
		if not by.has(ph):
			by[ph] = {"n": 0, "over25": 0, "over50": 0, "worst": 0.0, "sum": 0.0, "pipes": 0, "cells": 0}
		var b: Dictionary = by[ph]
		b.n += 1
		b.sum += r[1]
		b.worst = maxf(b.worst, r[1])
		b.over25 += 1 if r[1] > 25.0 else 0
		b.over50 += 1 if r[1] > 50.0 else 0
		b.pipes += r[6]
		b.cells += r[7]
	lines.append("phase: frames, avg ms, worst ms, >25 ms, >50 ms, pipelines compiled, cells added")
	for ph: String in by:
		var b: Dictionary = by[ph]
		lines.append("  %-12s %5d  %5.1f  %6.1f  %3d  %3d  %5d  %3d" % [ph, b.n, b.sum / b.n, b.worst, b.over25, b.over50, b.pipes, b.cells])
	lines.append("frames over 25 ms (t s, ms, process, physics, render cpu, gpu, pipelines, cells, phase):")
	for r: Array in _rows:
		if r[1] > 25.0 or r[9] > 25.0:
			lines.append("  %6.2f %6.1f (wall %6.1f)  p %5.1f  ph %5.1f  r %5.1f  g %5.1f  pipes %3d  cells %d  %s | %s" % [r[0], r[1], r[9], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[10]])
			lines.append("           cost (ms): %s" % r[11])
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	get_tree().quit()
