# AccurateLook - D-196 LiDAR-measured sites: shots + perf over UNK main campus and the Big Apple block (rebuilt from
# data/accurate/*.json). Views are map coordinates (x east, z south); heights are above the ground under the target.
# Results: tests/_look/accurate_look_result.txt, shots accurate_look_<view>.png. Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")
# name, camera [x, z, height above ground], target [x, z, height above ground]
const VIEWS := [
	["unk_aerial", [760.0, -1760.0, 120.0], [560.0, -2080.0, 0.0]],
	["unk_quad", [600.0, -1990.0, 1.8], [560.0, -2060.0, 6.0]],
	["unk_copeland", [690.0, -2010.0, 1.8], [635.0, -2054.0, 8.0]],
	["unk_towers", [760.0, -2300.0, 1.8], [702.0, -2352.0, 14.0]],
	["unk_hsc", [330.0, -1820.0, 30.0], [263.0, -1877.0, 4.0]],
	["big_apple_lot", [1290.0, 470.0, 1.8], [1210.0, 520.0, 5.0]],
	["big_apple_aerial", [1350.0, 400.0, 90.0], [1250.0, 525.0, 0.0]],
]

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz accurate look", "accurate_look")
	b.hour(14.0)
	b.weather("clear", true)
	for v: Array in VIEWS:
		var c: Array = v[1]
		var t: Array = v[2]
		var target := Vector3(t[0], 0.0, t[1])
		await b.go(target + Vector3.UP * 60.0)  # stream the cells in first
		await get_tree().create_timer(4.0).timeout
		var cam := Vector3(c[0], 0.0, c[1])
		cam.y = b.ground_y(cam) + float(c[2])
		target.y = b.ground_y(target) + float(t[2])
		await b.shot(str(v[0]), cam, target, 3.0)
		await b.perf(str(v[0]))
	b.finish("accurate_look_result.txt")
