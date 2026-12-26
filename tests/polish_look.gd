# PolishLook — D-165 soft light fades in and out of buildings (InteriorFade), LOD fades instead of pops (smooth_lod),
# soft contact shadows in sunlight (SSAO light affect). "before" = the three off (exposure 1, fade modes disabled,
# light affect 0), "after" = the tier's values, on the same views. Checks: indoors the exposure eases up over
# interior_fade_s and back down outside; cell geometry with a draw distance fades (SELF) on high; contact_shadows set.
# Perf at street / country / mid, before and after. Results: tests/_look/polish_result.txt; polish_<view>_<phase>.png.
# Depends on: tests/look_bench.gd, Atmosphere, InteriorFade, Graphics.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz polish", "polish")
	b.hour(13.0)
	var atmos := get_tree().root.find_child("Atmosphere", true, false)
	var fade: Node = atmos.get_node("InteriorFade")
	var env := (get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment).environment
	var affect := env.ssao_light_affect
	b.check(affect > 0.0, "contact shadows on (ssao_light_affect %.2f)" % affect)
	# interior fade: step inside, watch the exposure ease up, step out again
	var room: Array = await b.spot("interior")
	atmos.exposure_mult = 1.0  # as if just stepping in from the street (spot() already waited inside)
	await get_tree().create_timer(0.3).timeout
	var early := float(atmos.exposure_mult)
	await b.shot("interior_early", room[0], room[1], 0.05)
	await get_tree().create_timer(2.0).timeout
	var settled := float(atmos.exposure_mult)
	await b.shot("interior_settled", room[0], room[1], 0.05)
	b.check(bool(fade.indoors) and settled > early and settled > 1.25, "indoors: exposure eases up (%.2f -> %.2f)" % [early, settled])
	var v: Array = await b.spot("street")
	await get_tree().create_timer(2.5).timeout
	b.check(is_equal_approx(float(atmos.exposure_mult), 1.0), "outside again: exposure back to 1 (%.2f)" % float(atmos.exposure_mult))
	var faded := 0
	var ranged := 0
	for cell: Node in b.streamer.near_loaded.values():
		for g: Node in cell.find_children("*", "GeometryInstance3D", true, false):
			var gi := g as GeometryInstance3D
			if gi.visibility_range_end > 0.0:
				ranged += 1
				faded += int(gi.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF)
	b.check(ranged > 0 and faded == ranged, "smooth LOD: %d / %d ranged nodes fade" % [faded, ranged])
	var close: Array = [v[0] + Vector3(0, -0.5, 0), v[0] + (v[1] - v[0]).normalized() * 6.0 + Vector3(0, -1.6, 0)]
	for phase: String in ["before", "after"]:
		_toggle(env, phase == "after", affect)
		await b.shot("contact_%s" % phase, close[0], close[1], 1.0)
		await b.shot("street_%s" % phase, v[0], v[1], 1.0)
		for spot: String in ["street", "country", "mid"]:
			await b.spot(spot)
			_toggle(env, phase == "after", affect)
			await b.perf("%s %s (high)" % [spot, phase])
	b.finish("polish_result.txt")


func _toggle(env: Environment, on: bool, affect: float) -> void:
	env.ssao_light_affect = affect if on else 0.0
	for cell: Node in b.streamer.near_loaded.values():
		for g: Node in cell.find_children("*", "GeometryInstance3D", true, false):
			var gi := g as GeometryInstance3D
			if gi.visibility_range_end > 0.0:
				gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF if on else GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
