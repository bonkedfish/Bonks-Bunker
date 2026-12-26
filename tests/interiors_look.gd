# InteriorsLook — D-144 interiors: the runtime overlay on bonk_house (rooms found from its ceilings, baked probes,
# sunbeams through the openings, peeling paint, the merged mess mesh, dead / flickering lights) before (overlay
# off, the house as built) / after; the SSAO tier option. Perf in the interior before / after, then the street and
# the middle of the map. Results: tests/_look/interiors_result.txt (ends with the failure count); interiors_*.png.
# Depends on: tests/look_bench.gd, InteriorLook, Graphics.
extends Node

const Bench := preload("res://tests/look_bench.gd")

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz interiors", "interiors")
	b.hour(15.5)
	var room: Array = await b.spot("interior")
	await get_tree().create_timer(2.0).timeout
	var house := get_tree().root.find_child("bonk_house", true, false)
	var il: InteriorLook = null
	for c in house.get_children():
		if c is InteriorLook:
			il = c
	b.check(il != null, "bonk_house has its InteriorLook overlay")
	if il == null:
		b.finish("interiors_result.txt")
		return
	var decals := 0
	for c in il.get_children():
		if c is Decal:
			decals += 1
	b.lines.append("rooms %d, probes %d, sunbeams %d, peel decals %d, mess mesh %s, lights dead %d / flickering %d"
		% [il.rooms.size(), il.probes.size(), il.shafts.size(), decals, il.mess != null, il.dead, il._flick.size()])
	b.check(il.rooms.size() > 0, "rooms found from the ceilings")
	b.check(il.probes.size() == il.rooms.size(), "one baked probe per room on high")
	b.check(il.mess != null, "one merged mess mesh")
	var lit := 0
	for mi in il.shafts:
		if mi.visible:
			lit += 1
	b.lines.append("sunbeams lit at %.1f h: %d" % [15.5, lit])
	il.set_overlay(false)
	await b.shot("room_before", room[0], room[1])
	var back := [room[0], room[0] + (room[0] - room[1])]
	await b.shot("room2_before", back[0], back[1])
	var i0: Dictionary = await b.perf("interior before (high)")
	il.set_overlay(true)
	il._turn_in = 0.0
	await b.shot("room_after", room[0], room[1])
	await b.shot("room2_after", back[0], back[1])
	var i1: Dictionary = await b.perf("interior after (high)")
	b.lines.append("interior cost: GPU %+.2f ms, %+d draw calls, %+.0f MB" % [float(i1.gpu) - float(i0.gpu), int(i1.dc) - int(i0.dc), float(i1.vram_mb) - float(i0.vram_mb)])
	b.check(float(i1.gpu) - float(i0.gpu) < 1.0, "interior overlay costs under 1 ms of GPU")
	b.hour(21.5)
	await b.shot("room_night", room[0], room[1], 3.0)
	b.hour(15.5)

	var st: Array = await b.spot("street")
	await b.perf("street (high)")
	var mid: Array = await b.spot("mid")
	await b.perf("mid-map (high)")
	for t: String in ["low", "medium", "high"]:
		var tier: Dictionary = GraphicsRules.load_data().tiers[t]
		b.lines.append("tier %s: ssao %s (%s), interior_probes %s" % [t, tier.ssao, tier.ssao_quality, tier.interior_probes])
	b.check(bool(GraphicsRules.load_data().tiers.medium.ssao) and not bool(GraphicsRules.load_data().tiers.low.interior_probes),
		"SSAO is a tier option from medium up; low has no probes")
	Graphics.choice = "medium"
	Graphics._apply()
	await b.spot("interior")
	await b.shot("room_medium", room[0], room[1])
	await b.perf("interior (medium, SSAO very low)")
	b.finish("interiors_result.txt")
