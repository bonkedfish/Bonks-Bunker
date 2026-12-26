# Purpose (D-170): contact sheet of the downloaded hats / goggles / hair GLBs (and, for multi-part files, each part)
# from the front (+Z), side (+X) and top, so their orientation, units and useful parts can be read before fitting.
# Writes res://tests/_look/wear_preview_<view>.png. Depends on: the GLBs (imported).
extends Node3D

const FILES := ["res://assets/characters/wear/beanie/knit_hat_grey_beanie.glb",
	"res://assets/characters/wear/cap/simple_baseball_cap.glb",
	"res://assets/characters/wear/cowboy_hat/leather_cowboy_hat.glb",
	"res://assets/characters/wear/goggles/aviation_goggles_revised.glb",
	"res://assets/characters/wear/hard_hat/hard_hat_scan_medpoly.glb",
	"res://assets/characters/hair_cards/long/long_reddish_hair_for_game.glb",
	"res://assets/characters/hair_cards/ponytail/ponytail_hair_for_character.glb"]
const SPLIT := ["knit_hat", "long_reddish"]  # show each mesh of these on its own too


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	add_child(sun)
	var items: Array = []  # [label, Node3D]
	for f: String in FILES:
		var ps := load(f) as PackedScene
		if ps == null:
			continue
		items.append([f.get_file().get_basename(), ps.instantiate()])
		if SPLIT.any(func(s: String) -> bool: return f.contains(s)):
			var whole: Node3D = ps.instantiate()
			for mi: MeshInstance3D in whole.find_children("*", "MeshInstance3D", true, false):
				var solo := MeshInstance3D.new()
				solo.mesh = mi.mesh
				for s in mi.mesh.get_surface_count():
					solo.set_surface_override_material(s, mi.get_active_material(s))
				var holder := Node3D.new()
				holder.add_child(solo)
				solo.transform = mi.global_transform if mi.is_inside_tree() else _xf_to(mi, whole)
				items.append(["  " + str(mi.name), holder])
			whole.free()
	var cols := 4
	for i in items.size():
		var label: String = items[i][0]
		var n: Node3D = items[i][1]
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.add_child(n)
		var box := _bounds(n)
		var s := 0.3 / maxf(maxf(box.size.x, box.size.y), maxf(box.size.z, 0.001))
		n.scale = Vector3.ONE * s
		n.position = -box.get_center() * s
		pivot.position = Vector3((i % cols) * 0.5, -(i / cols) * 0.5, 0)
		var l := Label3D.new()
		l.text = "%s\n%.2f x %.2f x %.2f" % [label, box.size.x, box.size.y, box.size.z]
		l.font_size = 18
		l.pixel_size = 0.0008
		l.position = pivot.position + Vector3(0, -0.2, 0.2)
		add_child(l)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.5 * ceil(items.size() / float(cols)) + 0.3
	add_child(cam)
	var mid := Vector3((cols - 1) * 0.25, -(ceil(items.size() / float(cols)) - 1) * 0.25, 0)
	for view: String in ["front", "side", "top"]:
		var off: Vector3 = {"front": Vector3(0, 0, 3), "side": Vector3(3, 0, 0), "top": Vector3(0, 3, 0.001)}[view]
		if view == "front":
			cam.transform = Transform3D(Basis.looking_at(-off), mid + off)
		else:  # side / top: turn every item instead, so the grid stays readable
			for c in get_children():
				if c is Node3D and c.get_child_count() > 0 and not (c is Camera3D):
					(c as Node3D).rotation = Vector3(0, -PI / 2, 0) if view == "side" else Vector3(PI / 2, 0, 0)
			cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0, -1)), mid + Vector3(0, 0, 3))
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://tests/_look/wear_preview_%s.png" % view)
	get_tree().quit()


func _xf_to(mi: Node3D, root: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = mi
	while n != null and n != root:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


func _bounds(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b := _xf_to(mi, n) * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
