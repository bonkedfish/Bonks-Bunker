# PerfAblate — D-172 which render option costs what: at the bench's interior and street spots, perf with
# everything on (high), then SMAA off, then auto exposure off, then lamp / flashlight shadow atlas off.
# Results: tests/_look/perf_ablate.txt. Depends on: tests/look_bench.gd, Graphics.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz perf ablate", "perf_ablate")
	b.hour(14.0)
	var we := get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	for s: String in ["interior", "street"]:
		await b.spot(s)
		await get_tree().create_timer(3.0).timeout
		await b.perf("%s all on" % s)
		get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		await b.perf("%s SMAA off" % s)
		get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
		var ca := we.camera_attributes
		we.camera_attributes = null
		await b.perf("%s auto exposure off" % s)
		we.camera_attributes = ca
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		await b.perf("%s MSAA off" % s)
		get_viewport().msaa_3d = Viewport.MSAA_2X
		get_viewport().positional_shadow_atlas_size = 0
		await b.perf("%s lamp shadow atlas off" % s)
		get_viewport().positional_shadow_atlas_size = 4096
		we.environment.ssao_enabled = false
		await b.perf("%s SSAO off" % s)
		we.environment.ssao_enabled = true
	b.finish("perf_ablate.txt")
