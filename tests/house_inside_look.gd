# HouseInsideLook - D-224: pictures of the insides of open houses in real, saved cells, under the game's own light: one per room, from the corner that
# sees most of it, plus the way in from outside. Job (--job=<json>): {"cell": res path, "size": [w, h], "out": dir, "houses": [index], "rooms": [kinds] or [] = all,
# "hour": 13, "outside": true, "stand_ins": true = plain boxes for the models that are not on this machine}. Depends on: Atmosphere, DayNight, scripts/world/house_rooms.gd.
extends Node3D

var dn: DayNight


func _ready() -> void:
	var we := WorldEnvironment.new(); we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(we)
	var sun := DirectionalLight3D.new(); sun.name = "Sun"; sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	var at := Node.new(); at.name = "Atmosphere"; at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	dn = DayNight.new(); dn.name = "DayNight"; add_child(dn)
	Graphics.choice = "high"; Graphics._apply()
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.near = 0.05; cam.far = 300.0
	var job := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	ResourceLoader.set_abort_on_missing_resources(false)
	DirAccess.make_dir_recursive_absolute(str(job.out))
	get_window().size = Vector2i(96, 54)
	dn.set_meta("h", float(job.get("hour", 13.0)))
	var cell := (load(job.cell) as PackedScene).instantiate() as Node3D
	for h: String in ["Vegetation", "Decals", "PowerLines", "PowerLinesFar"]:
		if cell.has_node(h):
			cell.get_node(h).free()
	add_child(cell)
	var open := cell.get_node("OpenHouses")
	print("SHOT %d open houses" % open.houses.size())
	for i: int in job.houses:
		if i >= open.houses.size():
			continue
		var h: Dictionary = open.houses[i]
		var t: Transform3D = h.at
		var box: AABB = h.box
		cam.global_position = t * (box.get_center() + Vector3.UP * 0.5)
		for k in 80:
			await get_tree().process_frame
		for k in 40:
			if open._live.has(i) and open._live[i].node != null and open._live[i].node.get_node("Props")._next >= open._live[i].node.get_node("Props").props.size():
				break
			await get_tree().create_timer(0.2).timeout
		if job.get("stand_ins", false) and open._live.has(i) and open._live[i].node != null:
			_stand_ins(open._live[i].node.get_node("Props"))
		InteriorLook._rank_probes(cam.global_position)
		for k in 150:   # each light probe takes some frames until it works
			await get_tree().process_frame
		get_window().size = Vector2i(job.size[0], job.size[1])
		var n := 0
		for r: Array in h.rooms:
			n += 1
			if not job.rooms.is_empty() and not r[0] in job.rooms:
				continue
			var b: AABB = r[1]
			var best := Vector3.ZERO
			var far := -1.0
			var look := Vector3.ZERO
			for c: Array in [[0, 0], [1, 0], [1, 1], [0, 1], [0.1, 0.5], [0.9, 0.5], [0.5, 0.1], [0.5, 0.9]]:   # the corner from which the farthest corner is in free sight
				var p := t * Vector3(lerpf(b.position.x, b.end.x, 0.08 + 0.84 * c[0]), b.position.y + 1.65, lerpf(b.position.z, b.end.z, 0.08 + 0.84 * c[1]))
				var q := t * Vector3(lerpf(b.position.x, b.end.x, 0.9 - 0.8 * c[0]), b.position.y + 0.8, lerpf(b.position.z, b.end.z, 0.9 - 0.8 * c[1]))
				var ps := PhysicsShapeQueryParameters3D.new()
				var ball := SphereShape3D.new()
				ball.radius = 0.22
				ps.shape = ball
				ps.transform.origin = p
				if not get_world_3d().direct_space_state.intersect_shape(ps, 1).is_empty():
					continue
				var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, q, 1))
				var d := p.distance_to(q) if hit.is_empty() else p.distance_to(hit.position)
				if d > far:
					far = d
					best = p
					look = q
			cam.fov = 80.0
			cam.look_at_from_position(best, look)
			await _shot(job, "h%d_%02d_%s" % [i, n, r[0]])
		if job.get("outside", true):
			var o := t.basis.z
			var c := t * Vector3(box.get_center().x, 0.0, box.end.z)
			cam.fov = 70.0
			for s: Array in [["near", 7.0, 2.0], ["far", 14.0, 5.0]]:
				var p := c + o * float(s[1]) + t.basis.x * float(s[2])
				cam.look_at_from_position(p + Vector3.UP * 1.7, c + Vector3.UP * 1.6)
				await _shot(job, "h%d_00_%s" % [i, s[0]])
		get_window().size = Vector2i(96, 54)
	get_tree().quit()


# The place and size of every model that is missing here, as a plain box.
func _stand_ins(stream: Node3D) -> void:
	var by_path := {}
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/prop_catalog.json")).models
	for id: String in all:
		by_path[str(all[id].path)] = all[id]
	var n := 0
	for p: Array in stream.props:
		if ResourceLoader.exists(p[0]) or not by_path.has(p[0]):
			continue
		var c: Dictionary = by_path[p[0]]
		var base := float(c.get("base", 1.0))
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(c.size[0], c.size[1], c.size[2]) / base
		mi.mesh = b
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.36, 0.27, 0.18).lightened(0.25 * float(hash(p[0]) % 100) / 100.0)
		mi.material_override = m
		stream.add_child(mi)
		mi.transform = (p[1] as Transform3D).translated_local(Vector3(c.centre[0], float(c.centre[1]) + float(c.size[1]) * 0.5, c.centre[2]) / base)   # centre: of its underside
		n += 1
	print("SHOT %d of %d models stand in as boxes" % [n, stream.props.size()])


func _shot(job: Dictionary, name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(job.out).path_join(name + ".png"))
	print("SHOT %s draws %d tris %d" % [name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


func _process(_d: float) -> void:
	if dn:
		dn.hour = float(dn.get_meta("h", 13.0))
