# InteriorTexLook - D-205 photo-textured interiors + the bunker's real bunk beds: shots inside Bonk's bunker (both bunks,
# the main room), Bonk's house and a few kit landmarks, with a perf line each. Shots tests/_look/itex_<name>.png;
# results tests/_look/interior_tex_result.txt. Depends on: tests/look_bench.gd, BunkBed, SurfaceTextures.
extends Node

const Bench := preload("res://tests/look_bench.gd")
const SITES := ["bonk_house", "kenwood", "kearney_high", "merryman", "big_apple"]

var b: Node


func _ready() -> void:
	b = Bench.new()
	add_child(b)
	await b.start("zz interior tex", "itex")
	b.hour(13.0)
	var bunker := get_tree().root.find_child("bonk_bunker", true, false) as Node3D
	if bunker:
		var x := bunker.global_transform
		await b.go(x * Vector3(0, -3.0, 0))
		var beds := bunker.find_children("BunkBed*", "Node3D", true, false)
		b.check(beds.size() == 2 and beds.all(func(n: Node) -> bool: return n.get_node_or_null("Mesh") != null),
			"bunker: %d bunk bed models" % beds.size())
		var merged := 0
		var textured := 0
		for mi in bunker.find_children("Merged*", "MeshInstance3D", true, false):
			merged += 1
			var m := (mi as MeshInstance3D).material_override as BaseMaterial3D
			if m and m.albedo_texture:
				textured += 1
		for mi: MeshInstance3D in bunker.find_children("*", "MeshInstance3D", true, false):
			if not mi.is_visible_in_tree() or mi.mesh == null:
				continue
			var mat := mi.material_override if mi.material_override else (mi.get_active_material(0) if mi.mesh.get_surface_count() > 0 else null)
			var base := mat as BaseMaterial3D
			var sz := mi.get_aabb().size
			if sz.x * sz.z > 0.2 or (base and base.albedo_color.v > 0.85):
				b.lines.append("  mesh %s (%s) size %s mat %s id '%s' color %s tex %s" % [mi.get_path().get_concatenated_names().right(60),
					mi.get_parent().name, sz.snapped(Vector3.ONE * 0.1), mat.get_class() if mat else "-",
					str(mat.resource_scene_unique_id) if mat else "", base.albedo_color if base else "-", base.albedo_texture != null if base else "-"])
		b.check(textured >= 1, "bunker: %d of %d merged surfaces photo-textured" % [textured, merged])
		await _shot("bunker_bunk_a", x * Vector3(-3.6, -2.35, -1.4), x * Vector3(-5.9, -3.3, -3.6))
		await _shot("bunker_bunk_b", x * Vector3(-3.4, -2.6, 1.6), x * Vector3(-5.9, -3.2, 3.6))
		await _shot("bunker_bunk_close", x * Vector3(-4.3, -3.0, -2.3), x * Vector3(-5.6, -3.4, -3.6))
		await _shot("bunker_room", x * Vector3(4.5, -2.4, 3.5), x * Vector3(-3.0, -3.3, -2.0))
		await b.perf("bunker")
	for s: String in SITES:
		var lm := get_tree().root.find_child(s, true, false) as Node3D
		if lm == null:
			b.lines.append("%s: not found" % s)
			continue
		await b.go(lm.global_transform * Vector3(0, 0.2, 0))
		await get_tree().create_timer(2.0).timeout
		var v: Array = b._room_view(lm)
		await b.shot(s, v[0], v[1], 3.0)
		await b.perf(s)
	b.finish("interior_tex_result.txt")


func _shot(file: String, from: Vector3, to: Vector3) -> void:
	b.look(from, to)
	b.me.global_position = from + Vector3(0, -1.5, 0)  # the player stands under the camera (no body in the shot)
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/_look/itex_%s.png" % file))
	b.lines.append("shot itex_%s.png" % file)
