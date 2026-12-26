# PropGallery — session 12-11 job 3: every loot container kind, before / after. One real LootContainer per kind
# (scenes/loot_container.tscn, a name and size used in the landmarks) stands against a wall under a lamp; shots
# prop_gallery_<tag>.png (closed) and, after only, prop_gallery_after_open.png (set_open as LootUI does) and
# prop_gallery_old_code.png (the same row redrawn with the old flat box, same camera). Also: draw
# calls for the closed row, and 8 lockers with different ids - how many distinct meshes / paints they get.
# Results: tests/_look/prop_gallery_<tag>.txt (tag file tests/_look/prop_gallery_tag.txt: "before done" -> after).
# Depends on: scenes/loot_container.tscn (LootContainer, ContainerMesh after).
extends Node3D

const TAG_FILE := "res://tests/_look/prop_gallery_tag.txt"
const KINDS := [["Kitchen Fridge", Vector3(1.0, 1.9, 0.75)], ["Office Safe", Vector3(0.7, 1.0, 0.7)],
	["Maintenance Toolbox", Vector3(0.8, 0.5, 0.5)], ["Vending Machine", Vector3(1.0, 1.9, 1.0)],
	["Student Lockers", Vector3(1.4, 1.9, 0.5)], ["Gift Shop Shelf", Vector3(1.6, 1.8, 0.5)],
	["Office Desk", Vector3(1.4, 0.8, 0.7)], ["Supply Crate", Vector3(1.0, 0.8, 1.0)],
	["Dumpster", Vector3(1.8, 1.3, 1.1)], ["Tent Duffel", Vector3(0.9, 0.5, 0.5)],
	["Medicine Cabinet", Vector3(1.0, 1.6, 0.5)], ["Footlocker", Vector3(0.9, 0.5, 0.5)]]

var tag := "before"
var lines := PackedStringArray()


func _ready() -> void:
	if FileAccess.file_exists(TAG_FILE) and FileAccess.get_file_as_string(TAG_FILE).strip_edges() == "before done":
		tag = "after"
	get_window().size = Vector2i(1600, 720)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.25, 0.26, 0.28)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.35, 0.35, 0.38)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 200, 0)
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 3.0, 2.5)
	lamp.omni_range = 14.0
	lamp.light_energy = 2.0
	add_child(lamp)
	_box(Vector3(0, -0.05, 0), Vector3(30, 0.1, 10), Color(0.4, 0.38, 0.35))
	_box(Vector3(0, 1.5, -0.8), Vector3(30, 3, 0.2), Color(0.55, 0.53, 0.48))  # wall behind every container
	var row: Array = []
	var x := -11.0
	for k: Array in KINDS:
		var sz: Vector3 = k[1]
		var c := _container(str(k[0]), sz, "gallery_%d" % row.size(), Vector3(x + sz.x * 0.5, 0, -0.7 + sz.z * 0.5 + 0.02))
		row.append(c)
		x += sz.x + 0.45
	var lockers: Array = []
	for i in 8:
		lockers.append(_container("Locker", Vector3(0.5, 1.8, 0.5), "locker_%d" % i, Vector3(-11.0 + i * 0.7, 0, 4.0)))
	var cam := Camera3D.new()
	cam.fov = 52.0
	add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 3.0, 13.5), Vector3(0.0, 0.9, 0))
	cam.current = true
	for f in 20:
		await get_tree().physics_frame
	await _shot("prop_gallery_%s" % tag)
	lines.append("draw calls (whole view): %d" % RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var meshes := {}
	var paints := {}
	for c: Node in lockers:
		var m := c.get_node("Mesh") as MeshInstance3D
		meshes[m.mesh.get_instance_id()] = true
		if tag == "after":
			paints[str(m.get_instance_shader_parameter("paint")) + str(snappedf(float(m.get_instance_shader_parameter("wear")), 0.01))] = true
	lines.append("8 lockers: %d distinct meshes, %d distinct paint / wear" % [meshes.size(), paints.size()])
	if tag == "after":
		for c: Node in row:
			lines.append("%s -> %s, %d moving parts" % [c.display_name, load("res://scripts/visual/container_mesh.gd").kind_for(c.display_name), c._parts.size()])
			c.set_open(true)
		for f in 40:
			await get_tree().process_frame
		await _shot("prop_gallery_after_open")
		for c: Node in row + lockers:  # the same row as the old code drew it (its _ready, verbatim), for a same-camera before
			var m := c.get_node("Mesh") as MeshInstance3D
			for ch in m.get_children():
				ch.queue_free()
			var box := BoxMesh.new()
			box.size = c.size
			var mat := StandardMaterial3D.new()
			mat.albedo_color = c.color
			mat.roughness = 0.85
			box.material = mat
			m.mesh = box
			m.rotation = Vector3.ZERO
			m.position = Vector3(0, c.size.y * 0.5, 0)
		for f in 5:
			await get_tree().process_frame
		await _shot("prop_gallery_old_code")
	var f2 := FileAccess.open("res://tests/_look/prop_gallery_%s.txt" % tag, FileAccess.WRITE)
	f2.store_string("\n".join(lines))
	f2.close()
	if tag == "before":
		var t := FileAccess.open(TAG_FILE, FileAccess.WRITE)
		t.store_string("before done")
		t.close()
	get_tree().quit()


func _container(nm: String, sz: Vector3, id: String, at: Vector3) -> Node:
	var c: Node = load("res://scenes/loot_container.tscn").instantiate()
	c.container_id = id
	c.display_name = nm
	c.size = sz
	c.position = at
	add_child(c)
	return c


func _shot(name_: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tests/_look/%s.png" % name_)


func _box(at: Vector3, size: Vector3, c: Color) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	bm.material = m
	mi.mesh = bm
	sb.add_child(mi)
	sb.position = at
	add_child(sb)
