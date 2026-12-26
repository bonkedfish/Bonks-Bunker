# LightingLook — D-135 lighting and sky: sun/shadow quality by tier, soft morning fog, light shafts at low sun
# (volumetric on high only, and only while the sun is low), golden low sun, stars and moon at night. Screenshots the
# street at noon, in the morning fog (and toward the low sun), at dusk, and the night sky / moon; measures the street
# and the middle of the map at noon and at shaft time, shafts on vs off, and the medium / low tiers.
# Results: tests/_look/lighting_result.txt (ends with the failure count); light_*.png.
# Depends on: tests/look_bench.gd, Atmosphere, DayNight, Graphics, DayNightRules.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz lighting", "light")
	var atm: Node = b.main.get_node("Atmosphere")
	var sun: DirectionalLight3D = b.main.get_node("Sun")
	var env: Environment = (b.main.get_node("WorldEnvironment") as WorldEnvironment).environment
	var t: Dictionary = DataLoader.load_json("res://data/tuning/day_night.json")
	b.check(DayNightRules.morning_fog(6.9, t) > 0.95 and DayNightRules.morning_fog(12.0, t) == 0.0, "morning fog peaks at 06:54, gone by noon")
	b.check(DayNightRules.low_sun(7.0, t) == 1.0 and DayNightRules.low_sun(30.0, t) == 0.0 and DayNightRules.low_sun(-5.0, t) == 0.0,
		"light shafts only with a low sun (none at noon, none from the moon)")
	b.check(sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS and sun.directional_shadow_blend_splits,
		"high tier: 4 blended shadow cascades")

	var st: Array = await b.spot("street")
	b.hour(12.5)
	await b.shot("street_noon", st[0], st[1])
	b.check(not env.volumetric_fog_enabled, "no volumetric fog at noon (costs nothing)")
	var noon: Dictionary = await b.perf("street noon (high)")
	b.hour(7.15)
	await b.shot("street_morning", st[0], st[1])
	var to_sun := sun.global_transform.basis.z
	to_sun.y = 0.0
	await b.shot("street_toward_sun", st[0], st[0] + to_sun.normalized() * 60.0 + Vector3.UP * 4.0)
	b.check(env.volumetric_fog_enabled and env.fog_height_density > 0.05, "07:09: volumetric shafts on, morning ground fog up (height density %.3f)" % env.fog_height_density)
	var on: Dictionary = await b.perf("street 07:09 toward sun, shafts on (high)")
	atm._shafts = "scatter"
	atm.set_weather(0, 0, 0, 0)
	var off: Dictionary = await b.perf("street 07:09 toward sun, shafts off (scatter only)")
	await b.shot("street_toward_sun_no_shafts", st[0], st[0] + to_sun.normalized() * 60.0 + Vector3.UP * 4.0)
	b.lines.append("light shafts cost: GPU %+.2f ms" % (float(on.gpu) - float(off.gpu)))
	atm._on_tier()
	b.hour(19.15)
	await b.shot("street_dusk", st[0], st[0] - to_sun.normalized() * 60.0 + Vector3.UP * 3.0)
	b.hour(0.5)
	await b.shot("street_night", st[0], st[1])
	var to_moon := sun.global_transform.basis.z
	await b.shot("night_moon", st[0], st[0] + to_moon * 50.0)
	await b.shot("night_stars", st[0], st[0] + Vector3(10, 40, 5))
	await b.perf("street night (high)")

	var mid: Array = await b.spot("mid")
	b.hour(12.5)
	await b.shot("mid_noon", mid[0], mid[1])
	await b.perf("mid-map noon (high)")
	b.hour(7.15)
	await b.shot("mid_morning", mid[0], mid[1])
	await b.perf("mid-map 07:09 (high)")

	for tier: String in ["medium", "low"]:
		Graphics.choice = tier
		Graphics._apply()
		await b.go(st[0] + Vector3(0, 30, 0))
		b.look(st[0], st[0] + to_sun.normalized() * 60.0 + Vector3.UP * 4.0)
		await b.perf("street 07:09 toward sun (%s)" % tier)
		if tier == "low":
			b.check(not sun.shadow_enabled and not env.volumetric_fog_enabled, "low tier: no shadows and no volumetric fog, even in clear weather")
	await b.shot("street_morning_low", st[0], st[0] + to_sun.normalized() * 60.0 + Vector3.UP * 4.0)
	b.check(float(on.gpu) - float(noon.gpu) < 2.5, "a shaft morning costs under 2.5 ms more GPU than noon")
	b.finish("lighting_result.txt")
