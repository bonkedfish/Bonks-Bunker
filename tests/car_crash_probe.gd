# CarCrashProbe — 12-12: the user's game crashed near car-heavy places (Centennial disc golf). Walks the player to
# centennial_dgc and around it, logging after each step (flushed at once, so a crash still leaves the last line):
# cars (car_* geometry) in the loaded near cells, nodes, objects, static / video memory, draw calls, frame time.
# Results: tests/_look/car_crash_probe_<tag>.txt (tag from tests/_look/car_crash_probe_tag.txt: "before done" -> after).
# Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const TAG_FILE := "res://tests/_look/car_crash_probe_tag.txt"

var b: Node
var tag := "before"
var path := ""


func _ready() -> void:
	if FileAccess.file_exists(TAG_FILE) and FileAccess.get_file_as_string(TAG_FILE).strip_edges() == "before done":
		tag = "after"
	path = "res://tests/_look/car_crash_probe_%s.txt" % tag
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.close()
	b = Bench.new()
	add_child(b)
	await b.start("zz car probe", "car_probe")
	b.hour(14.0)
	var lm := get_tree().root.find_child("centennial_dgc", true, false) as Node3D
	if lm == null:
		_log("no centennial_dgc landmark")
		b.finish("car_crash_probe_result.txt")
		return
	var c := lm.global_position
	var steps := [Vector3.ZERO, Vector3(150, 0, 0), Vector3(150, 0, 150), Vector3(0, 0, 150), Vector3(-150, 0, 150),
		Vector3(-150, 0, 0), Vector3(-150, 0, -150), Vector3(0, 0, -150), Vector3(150, 0, -150), Vector3.ZERO]
	var worst := 0.0
	for i in steps.size():
		var p: Vector3 = c + steps[i]
		p.y = b.ground_y(p) + 1.0
		var t0 := Time.get_ticks_msec()
		await b.go(p)
		b.look(p + Vector3.UP * 1.2, p + Vector3(30, 0, 30))
		var r: Dictionary = await b.perf("step %d" % i)
		worst = maxf(worst, r.frame)
		_log("step %d at %s (%.1f s): cars %d, nodes %d, objects %d, static %.0f MB, video %.0f MB, %d draw calls, %d k prims, frame %.1f ms" % [
			i, p.snapped(Vector3.ONE), (Time.get_ticks_msec() - t0) / 1000.0, _cars(), get_tree().get_node_count(),
			int(Performance.get_monitor(Performance.OBJECT_COUNT)), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			r.vram_mb, r.dc, r.prims_k, r.frame])
		if i == 0:
			await b.shot("centennial", p + Vector3.UP * 1.6, p + Vector3(30, 0, 30), 1.0)
	_log("done, worst frame %.1f ms" % worst)
	var tf := FileAccess.open(TAG_FILE, FileAccess.WRITE)
	tf.store_string("before done" if tag == "before" else "after done")
	tf.close()
	b.finish("car_crash_probe_result.txt")


func _cars() -> int:
	var n := 0
	for cell: Node in b.streamer.near_loaded.values():
		for g: Node in cell.find_children("*", "GeometryInstance3D", true, false):
			if str(g.name).begins_with("car_") or str(g.name).begins_with("Car"):
				n += (g as MultiMeshInstance3D).multimesh.instance_count if g is MultiMeshInstance3D else 1
	return n


func _log(s: String) -> void:
	print("CARPROBE: " + s)
	var f := FileAccess.open(path, FileAccess.READ_WRITE)
	f.seek_end()
	f.store_line(s)
	f.close()
