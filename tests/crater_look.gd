# CraterLook - D-224 C: pictures of the bomb crater under the game's own sky, sun and exposure, with the real map cells round it when they are there.
# Job (--job=<json>): {"size": [w, h], "out": dir, "tier": "high", "cells": "res://... folder or empty", "far": [keys drawn as far shells], "near": [keys],
#   "shots": [{"name", "cam", "look" (metres from the crater's middle, y over the field; "up": n = n m over the ground there), "fov", "hour", "frames",
#   "actors": [{"enemy", "at": [x, z], "yaw", "clip"}], "fx": [[kind, ax, ay, az, bx, by, bz, seconds], ...], "spots": [[x, z], ...], "wait": s}]}
# Writes <out>/<name>.jpg and prints draw calls, primitives, video memory of every shot. Depends on: Atmosphere, DayNight, crater scene.
extends Node3D

const Y0 := -8.0   # the field there, roughly; the real height comes from the cells' index

var cam: Camera3D
var dn: DayNight
var crater: Node3D
var _actors: Array = []


func _ready() -> void:
	var job := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	ResourceLoader.set_abort_on_missing_resources(false)
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	add_child(sun)
	var at := Node.new()
	at.name = "Atmosphere"
	at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	dn = DayNight.new()
	dn.name = "DayNight"
	add_child(dn)
	Graphics.choice = str(job.get("tier", "high"))
	Graphics._apply()
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = float(job.get("view_m", Graphics.get_view_distance()))
	add_child(cam)
	cam.current = true
	get_window().size = Vector2i(320, 180)
	var lm: Dictionary = DataLoader.load_json("res://data/map/landmarks.json").bomb_crater
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var p := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon)).to_local(float(lm.lat), float(lm.lon))
	var y := 0.0
	var dir := str(job.get("cells", ""))
	var holder := Node3D.new()   # everything of the map is drawn with the crater's middle at 0, 0, 0
	add_child(holder)
	if dir != "":
		y = float(DataLoader.load_json(dir + "/index.json").landmarks.get("bomb_crater", Y0))
		for k: String in job.get("near", []):
			_cell(holder, "%s/cell_%s.scn" % [dir, k])
		for k: String in job.get("far", []):
			_cell(holder, "%s/cell_%s_far.scn" % [dir, k])
		for key: String in job.get("landmarks", []):
			var o: Dictionary = DataLoader.load_json("res://data/map/landmarks.json")[key]
			var n := (load(str(o.scene)) as PackedScene).instantiate() as Node3D
			var q := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon)).to_local(float(o.lat), float(o.lon))
			n.position = Vector3(q.x, float(DataLoader.load_json(dir + "/index.json").landmarks.get(key, y)), q.y)
			holder.add_child(n)
	else:
		_field(holder, p)
	holder.position = -Vector3(p.x, y, p.y)
	if str(job.get("without", "")) != "crater":
		crater = (load(str(lm.scene)) as PackedScene).instantiate() as Node3D
		crater.name = "bomb_crater"
		var lms := Node3D.new()
		lms.name = "Landmarks"
		add_child(lms)
		lms.add_child(crater)
		var outer := crater.get_node("Ground/Outer") as MeshInstance3D
		if outer.material_override == null:   # built where the map's own ground material was not there
			outer.material_override = StreetLooks.new().make_ground_material()
	DirAccess.make_dir_recursive_absolute(str(job.out))
	# a frame per new material in a small window first: many at once lock up the CPU renderer
	for i in 6:
		await get_tree().process_frame
	get_window().size = Vector2i(job.size[0], job.size[1])
	for s: Dictionary in job.shots:
		await _shot(s, job)
	get_tree().quit()


func _cell(holder: Node3D, path: String) -> void:
	if ResourceLoader.exists(path):
		holder.add_child((load(path) as PackedScene).instantiate())
	else:
		print("no cell ", path)


# Without cells: a level field with the crater's own squares left out.
func _field(holder: Node3D, p: Vector2) -> void:
	var shape := CraterShape.new(DataLoader.load_json("res://data/landmarks/bomb_crater.json"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-960, 960, 16):
		for x in range(-960, 960, 16):
			if shape.owns(x + 8, z + 8):
				continue
			for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(x + d.x * 16, z + d.y * 16) + p)
				st.set_color(Color.WHITE)
				st.add_vertex(Vector3(p.x + x + d.x * 16, 0, p.y + z + d.y * 16))
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = StreetLooks.new().make_ground_material()
	holder.add_child(mi)


func _place(v: Array, s: Dictionary, key: String) -> Vector3:
	var out := Vector3(v[0], v[1], v[2])
	if s.has(key) and crater:
		var f: Node = crater.get_node("CraterFight")
		out.y = f.ground(Vector2(out.x, out.z)) + float(s[key])
	return out


func _shot(s: Dictionary, job: Dictionary) -> void:
	dn.hour = float(s.get("hour", 14.5))
	cam.fov = float(s.get("fov", 75.0))
	cam.look_at_from_position(_place(s.cam, s, "up"), _place(s.look, s, "look_up"))
	for a: Node in _actors:
		a.queue_free()
	_actors.clear()
	for a: Dictionary in s.get("actors", []):
		_actor(a)
	for i in 3:
		await get_tree().process_frame
	var fight: Node = crater.get_node("CraterFight") if crater else null
	for e: Array in s.get("fx", []):
		fight._fx(e[0], Vector3(e[1], e[2], e[3]), Vector3(e[4], e[5], e[6]), e[7], 0)
	if s.has("spots"):
		var pts := PackedVector2Array()
		for q: Array in s.spots:
			pts.append(Vector2(q[0], q[1]))
		fight._erupt(pts, 1.7)
	var n := int(s.get("frames", 12)) + int(float(s.get("wait", 0.0)) * 20.0)
	for i in n:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg("%s/%s.jpg" % [job.out, s.name], 0.9)
	print("%s: %d draw calls, %.2f M primitives, %.0f MB video" % [s.name, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])


func _actor(a: Dictionary) -> void:
	var def := EnemyDB.get_enemy(str(a.enemy))
	var body := CharacterAnimator.new()
	add_child(body)
	_actors.append(body)
	body.set_model(str(def.models[int(a.get("index", 0))]))
	body.scale = Vector3.ONE * float(def.get("scale", 1.0))
	var f: Node = crater.get_node("CraterFight")
	body.position = Vector3(a.at[0], f.ground(Vector2(a.at[0], a.at[1])), a.at[1])
	body.rotation.y = deg_to_rad(float(a.get("yaw", 0.0)))
	var look := ZombieLook.dress(body)
	ZombieLook.vary(look, int(a.get("seed", 3)), def.get("tint", []))
	ZombieLook.glow(look, float(a.get("glow", def.get("glow", 0.0))))
	if str(a.enemy) == "the_yield":
		f.get_node("Looks").dress_body(body)
	if a.has("clip"):
		body.one_shot(str(a.clip), float(a.get("clip_s", 2.0)))
