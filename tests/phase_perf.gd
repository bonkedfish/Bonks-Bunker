# PhasePerf - the per-phase performance report the user asked for (2026-12-08 session): draw calls, primitives,
# video memory, GPU / CPU render and frame time at three fixed spots - a street, inside a building (bonk_house) and
# the middle of the map - by day, on the high tier, with a screenshot of each. Appends one block, stamped with the
# time, to tests/_look/phase_perf.txt (so a run per phase builds the history); shots phase_perf_<spot>.png.
# Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz phase perf", "phase_perf")
	b.hour(14.0)
	var out := PackedStringArray(["== " + Time.get_datetime_string_from_system()])
	for s: String in ["street", "interior", "mid"]:
		var v: Array = await b.spot(s)
		await b.shot(s, v[0], v[1], 3.0)
		await b.perf(s)
		out.append(b.lines[-1])
	var old := ""
	if FileAccess.file_exists("res://tests/_look/phase_perf.txt"):
		old = FileAccess.get_file_as_string("res://tests/_look/phase_perf.txt") + "\n"
	var f := FileAccess.open("res://tests/_look/phase_perf.txt", FileAccess.WRITE)
	f.store_string(old + "\n".join(out))
	f.close()
	b.finish("phase_perf_result.txt")
