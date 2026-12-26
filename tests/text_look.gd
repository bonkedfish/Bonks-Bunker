# TextLook - D-197 shots of the rebuilt Big Apple (real layout), the Gottschalk Tower + Cope Amphitheater (LiDAR
# rebuilds) and the new signs (downtown bars, Chillers, Merryman), with a perf line each. Views are in each
# landmark's own frame: [shot, landmark node, camera [x, y, z], target [x, y, z]]. Results:
# tests/_look/text_look_result.txt, shots text_look_<shot>.png. User arg --only=<prefix> runs the matching shots. Depends on: tests/look_bench.gd.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const VIEWS := [
	["ba_front", "big_apple", [-12.5, 1.7, -72.0], [-12.5, 4.5, -46.0]],
	["ba_bar", "big_apple", [-38.0, 1.8, -23.0], [-56.0, 0.6, -38.0]],
	["ba_jurassic", "big_apple", [43.5, 1.8, -1.0], [58.0, 0.4, 8.0]],
	["ba_ballocity", "big_apple", [53.5, 1.8, 30.0], [60.0, 2.0, 17.0]],
	["ba_duckpin", "big_apple", [-29.6, 1.8, 46.2], [-29.6, 0.4, 33.0]],
	["ba_karts", "big_apple", [116.0, 2.5, 15.0], [140.0, 0.3, -15.0]],
	["ba_kart_bldg", "big_apple", [95.0, 1.8, -2.0], [112.3, 4.5, -2.0]],
	["tower_ground", "yanney_tower", [-6.0, 1.7, 30.0], [0.0, 12.0, 0.0]],
	["tower_deck", "yanney_tower", [-4.6, 20.0, 2.5], [4.0, 18.0, -4.0]],
	["tower_far", "yanney_tower", [45.0, 28.0, 45.0], [0.0, 12.0, 0.0]],
	["amph_lawn", "yanney_amphitheater", [-18.3, 4.3, -29.9], [0.0, 3.0, 0.0]],
	["amph_side", "yanney_amphitheater", [26.0, 3.0, -12.0], [0.0, 3.0, 0.0]],
	["brix", "brix", [0.0, 1.7, -26.0], [0.0, 4.5, -11.0]],
	["the_other_side", "the_other_side", [0.0, 1.7, -27.0], [0.0, 4.5, -12.0]],
	["gillies", "gillies", [0.0, 1.7, -28.0], [0.0, 4.5, -13.0]],
	["copperfields", "copperfields", [0.0, 1.7, -26.0], [0.0, 4.5, -11.0]],
	["chillers", "chillers_hq", [0.0, 1.7, 40.0], [0.0, 3.8, 21.5]],
	["merryman", "merryman", [23.0, 1.7, 46.0], [23.0, 4.0, 25.0]],
]

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz text look", "text_look")
	b.hour(15.0)
	b.weather("clear", true)
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	for v: Array in VIEWS:
		if only != "" and not str(v[0]).begins_with(only):
			continue
		var lm := get_tree().root.find_child(str(v[1]), true, false) as Node3D
		var c: Array = v[2]
		var t: Array = v[3]
		if lm == null:
			await b.go(Vector3.ZERO)
		var xf := lm.global_transform if lm else Transform3D.IDENTITY
		var cam := xf * Vector3(c[0], c[1], c[2])
		var target := xf * Vector3(t[0], t[1], t[2])
		await b.go(cam)
		await get_tree().create_timer(5.0).timeout  # cells, landmark, props and sign mounts settle
		if lm == null:
			lm = get_tree().root.find_child(str(v[1]), true, false) as Node3D
			if lm == null:
				b.lines.append("%s: landmark %s not found" % [v[0], v[1]])
				continue
			cam = lm.global_transform * Vector3(c[0], c[1], c[2])
			target = lm.global_transform * Vector3(t[0], t[1], t[2])
			await b.go(cam)
			await get_tree().create_timer(4.0).timeout
		await b.shot(str(v[0]), cam, target, 2.0)
		await b.perf(str(v[0]))
	b.finish("text_look_result.txt")
