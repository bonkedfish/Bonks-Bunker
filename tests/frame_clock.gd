# FrameClock - D-221 F: cuts every frame into parts by the clock. Two helper nodes run first and last in the tree's order, so the time
# between them is the scripts; RenderingServer's pre / post draw signals give the CPU side of drawing. Used by tests/frame_bench.gd.
#   measure(frames) -> one paragraph.  gpu_ms(frames) -> average GPU time.  start_log(ms) / stop_log() -> all frames over ms with their parts.
# Depends on: nothing in the game.
extends Node


class Edge extends Node:
	var on_process: Callable
	var on_physics: Callable

	func _process(_d: float) -> void:
		on_process.call()

	func _physics_process(_d: float) -> void:
		on_physics.call()


const PARTS := ["physics scripts", "physics engine", "frame scripts", "between", "drawing (CPU)"]

var parts := [0.0, 0.0, 0.0, 0.0, 0.0]  # ms of the frame that is running
var ticks := 0
var _p0 := 0
var _p1 := 0
var _d0 := 0
var _d1 := 0
var _r0 := 0
var _last := 0
var _list: Array = []  # [frame ms, parts..., gpu ms, ticks]
var _collecting := false
var _limit := 0.0
var _log := PackedStringArray()
var _logging := false
var _t0 := 0
var _pipes := 0
var _vram := 0.0
var _nodes := 0


func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var first := Edge.new()
	first.process_priority = -1000000
	first.process_physics_priority = -1000000
	first.on_physics = func() -> void:
		_undrawn()
		_p0 = Time.get_ticks_usec()
		if ticks > 0:
			parts[1] += (_p0 - _p1) / 1000.0
		ticks += 1
	first.on_process = func() -> void:
		_undrawn()
		_d0 = Time.get_ticks_usec()
		if ticks > 0:
			parts[1] += (_d0 - _p1) / 1000.0
	add_child(first)
	var last := Edge.new()
	last.process_priority = 2000000
	last.process_physics_priority = 2000000
	last.on_physics = func() -> void:
		_p1 = Time.get_ticks_usec()
		parts[0] += (_p1 - _p0) / 1000.0
	last.on_process = func() -> void:
		_d1 = Time.get_ticks_usec()
		parts[2] = (_d1 - _d0) / 1000.0
	add_child(last)
	RenderingServer.frame_pre_draw.connect(func() -> void:
		_r0 = Time.get_ticks_usec()
		parts[3] = (_r0 - _d1) / 1000.0)
	RenderingServer.frame_post_draw.connect(_end)


func _pipelines() -> int:
	var n := 0
	for m in [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += int(Performance.get_monitor(m))
	return n


# A frame that was not drawn (headless, minimized) ends where the next one begins.
func _undrawn() -> void:
	if _d1 > 0:
		_r0 = Time.get_ticks_usec()
		_end()


func _end() -> void:
	_d1 = 0
	var now := Time.get_ticks_usec()
	parts[4] = (now - _r0) / 1000.0
	var ms := (now - _last) / 1000.0
	_last = now
	if _collecting:
		_list.append([ms] + parts + [RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), ticks])
	if _logging:
		_list.append([ms] + parts + [0.0, ticks])
		var pipes := _pipelines()
		var vram := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
		var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if ms > _limit and _log.size() < 60:
			var t := PackedStringArray()
			for i in PARTS.size():
				if parts[i] > 1.0:
					t.append("%s %.1f" % [PARTS[i], parts[i]])
			_log.append("  %.1f s: %.1f ms (%s), %d ticks, %d pipelines compiled, video memory %+.1f MB, %+d nodes" % [(now - _t0) / 1000000.0, ms, ", ".join(t), ticks, pipes - _pipes, vram - _vram, nodes - _nodes])
		_pipes = pipes
		_vram = vram
		_nodes = nodes
	parts = [0.0, 0.0, 0.0, 0.0, 0.0]
	ticks = 0


func measure(frames: int) -> String:
	_list.clear()
	await get_tree().process_frame
	await get_tree().process_frame
	_collecting = true
	while _list.size() < frames:
		await get_tree().process_frame
	_collecting = false
	return summary() + "\n        %d draw calls, %d k triangles, %d MB video memory, %d MB RAM, %d nodes" % [int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
		int(OS.get_static_memory_usage() / 1048576.0), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))]


func summary() -> String:
	var ms := PackedFloat32Array()
	var sum := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var o20 := 0
	var o33 := 0
	for r: Array in _list:
		ms.append(r[0])
		o20 += int(r[0] > 20.0)
		o33 += int(r[0] > 33.4)
		for i in 8:
			sum[i] += float(r[i])
	ms.sort()
	var n := maxi(ms.size(), 1)
	var t := PackedStringArray()
	for i in PARTS.size():
		t.append("%s %.2f" % [PARTS[i], sum[i + 1] / n])
	return "FRAME   average %.2f ms, 95 %% %.2f, 99 %% %.2f, worst %.2f; %d of %d over 20 ms, %d over 33 ms\n        %s; GPU %.2f; %.2f physics ticks a frame" % [
		sum[0] / n, ms[int((n - 1) * 0.95)], ms[int((n - 1) * 0.99)], ms[n - 1], o20, n, o33, ", ".join(t), sum[6] / n, sum[7] / n]


func gpu_ms(frames: int) -> float:
	for i in 12:
		await get_tree().process_frame
	var s := 0.0
	for i in frames:
		await get_tree().process_frame
		s += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	return s / frames


func start_log(limit_ms: float) -> void:
	_limit = limit_ms
	_log.clear()
	_list.clear()
	_t0 = Time.get_ticks_usec()
	_last = _t0
	_logging = true


func since_log() -> float:
	return (Time.get_ticks_usec() - _t0) / 1000000.0


func stop_log() -> String:
	_logging = false
	return summary() + "\n" + "\n".join(_log)
