# CarStreetLook - D-225: pictures of the cars where they stand in the finished cells, without the game running (sun, sky, the cells round the spot).
# User args: --cells=<15_8,...> cells to load, --out=<dir>, --tag=, --shots=<n> car groups to look at, --high = also one from above, --dir=<cells folder>, --at=<x,z;x,z> look at these map points instead, --size=<w>x<h>.
# Prints draw calls and triangles of every picture. Depends on: map cells, tests/car_showroom.gd (light).
extends "res://tests/car_showroom.gd"


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var wh := str(_args.get("size", "1280x720")).split("x")
	get_window().size = Vector2i(int(wh[0]), int(wh[1]))
	stage()
	get_child(get_child_count() - 1).queue_free()  # the asphalt floor
	(get_child(1) as DirectionalLight3D).directional_shadow_max_distance = 90.0
	var cars: Array[Node3D] = []
	for c: String in str(_args.cells).split(","):
		var root := (load("%s/cell_%s.scn" % [_args.get("dir", "res://world/generated/cells"), c]) as PackedScene).instantiate() as Node3D
		add_child(root)
		for m in root.find_children("car_*", "MultiMeshInstance3D", true, false):
			if not str(m.name).get_slice("_", 1) in ["mid", "far", "shade"]:
				cars.append(m)
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	cam.fov = 60.0
	if _args.has("at"):  # the same pictures before and after
		var i := 0
		for w: String in str(_args.at).split(";"):
			var q := w.split_floats(",")
			var at := Vector3(q[0], q[2] if q.size() > 2 else 0.0, q[1])
			cam.position = at + Vector3(11.0, 5.0, 11.0)
			cam.look_at(at)
			await _shot("%sat_%d" % [_args.get("tag", ""), i], at)
			i += 1
		get_tree().quit()
		return
	var left := cars.duplicate()
	for i in int(_args.get("shots", 4)):
		if left.is_empty():
			break
		var best: Node3D = left[0]
		var many := -1
		for a: Node3D in left:
			var k := left.filter(func(o: Node3D) -> bool: return _at(o).distance_to(_at(a)) < 16.0).size()
			if k > many:
				many = k
				best = a
		var at := _at(best)
		left = left.filter(func(o: Node3D) -> bool: return _at(o).distance_to(at) > 30.0)
		var a := 0.0
		var room := -1.0
		for k in 12:  # not inside another car
			var c := at + Vector3(cos(k * 0.5236) * 9.5, 0, sin(k * 0.5236) * 9.5)
			var free := 99.0
			for o in cars:
				free = minf(free, _at(o).distance_to(c) if _at(o).distance_to(at) > 0.5 else 99.0)
			if free > room + 0.5:
				room = free
				a = k * 0.5236
		cam.position = at + Vector3(cos(a) * 9.5, 1.9, sin(a) * 9.5)
		cam.look_at(at + Vector3(0, 0.6, 0))
		await _shot("%s%s_%d" % [_args.get("tag", ""), str(_args.cells).get_slice(",", 0), i], at)
		if _args.has("high"):
			cam.position = at + Vector3(cos(a) * 26.0, 24.0, sin(a) * 26.0)
			cam.look_at(at)
			await _shot("%s%s_%d_high" % [_args.get("tag", ""), str(_args.cells).get_slice(",", 0), i], at)
	get_tree().quit()


func _at(n: Node3D) -> Vector3:
	var mm := (n as MultiMeshInstance3D).multimesh
	var b := mm.buffer
	return n.position + (n.basis * Vector3(b[3], b[7], b[11]) if b.size() >= 12 else Vector3.ZERO)


func _shot(name_: String, at: Vector3) -> void:
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_args.get("out", "res://tests/_look"), name_])
	var vp := get_viewport().get_viewport_rid()
	var info := func(t: int, what: int) -> int: return RenderingServer.viewport_get_render_info(vp, t, what)
	print("K:%s at %s draws %d tris %d shadow draws %d" % [name_, at, info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])
