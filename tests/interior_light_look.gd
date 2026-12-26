# InteriorLightLook — D-171 interior lighting in five interiors (bonk_house, bonk_bunker, kearney_high, chillers_hq,
# brix) by day (14:00) and at night (22:30): one shot each from a room view, perf in each by day. The run's tag is
# "before" until tests/_look/interior_light_tag.txt says "before done", then "after" (run once on the old build,
# once on the new); the after run adds the flashlight on at night in bonk_house and checks the lamp-shadow cap. The
# bunker's and the school's origin views land outside, so the after run looks down their biggest found room instead.
# Results: tests/_look/interior_light_<tag>.txt; interior_light_<landmark>_<day|night>_<tag>.png.
# Depends on: tests/look_bench.gd, InteriorLook, Flashlight (after), Graphics.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const TAG_FILE := "res://tests/_look/interior_light_tag.txt"
const SPOTS := ["bonk_house", "bonk_bunker", "kearney_high", "chillers_hq", "brix"]

var b: Node


func _ready() -> void:
	var tag := "before"
	if FileAccess.file_exists(TAG_FILE) and FileAccess.get_file_as_string(TAG_FILE).strip_edges() == "before done":
		tag = "after"
	b = Bench.new()
	add_child(b)
	await b.start("zz interior light", "interior_light")
	for key: String in SPOTS:
		var lm := get_tree().root.find_child(key, true, false) as Node3D
		if lm == null:
			b.lines.append("%s: not found" % key)
			continue
		await b.go(lm.global_transform * Vector3(0, 0.2, 0))
		await get_tree().create_timer(2.0).timeout
		var v: Array = b._room_view(lm)
		if tag == "after" and key in ["bonk_bunker", "kearney_high"]:  # the origin view lands outside: use a found room
			for c in lm.get_children():
				if c is InteriorLook and not (c as InteriorLook).rooms.is_empty():
					var r: AABB = (c as InteriorLook).rooms[0]
					var ax := Vector3(r.size.x * 0.45, 0, 0) if r.size.x > r.size.z else Vector3(0, 0, r.size.z * 0.45)
					var mid := Vector3(r.get_center().x, r.position.y + 1.6, r.get_center().z)
					v = [lm.global_transform * (mid - ax), lm.global_transform * (mid + ax + Vector3.DOWN * 0.3)]
		b.hour(14.0)
		await b.shot("%s_day_%s" % [key, tag], v[0], v[1], 4.0)
		await b.perf("%s day (%s)" % [key, tag])
		b.hour(22.5)
		await b.shot("%s_night_%s" % [key, tag], v[0], v[1], 4.0)
		if tag == "after":
			var il: Node = null
			for c in lm.get_children():
				if c is InteriorLook:
					il = c
			if il:
				var casting := 0
				for lamp: Light3D in il._lamps:
					casting += 1 if lamp.shadow_enabled else 0
				b.lines.append("%s: rooms %d, probes %d, lamps %d, casting shadows %d" % [key, il.rooms.size(), il.probes.size(), il._lamps.size(), casting])
				b.check(casting <= int(Graphics.setting("light_shadows", 0)), "%s: lamp shadows within the tier cap" % key)
			if key == "bonk_house":
				var torch: Node = b.me.get_node_or_null("Flashlight")
				b.check(torch != null, "the player has a flashlight")
				if torch:
					torch._head = b.cam
					torch.on = true
					await b.shot("%s_night_flashlight" % key, v[0], v[1], 2.0)
					await b.perf("bonk_house night, flashlight on")
					torch.on = false
	b.hour(14.0)
	if tag == "before":
		var f := FileAccess.open(TAG_FILE, FileAccess.WRITE)
		f.store_string("before done")
		f.close()
	b.finish("interior_light_%s.txt" % tag)
