# ViaductLook - D-227: pictures of the overpasses from built map cells with the game's own sky and light (no game running). Job file (--job=<path>, json):
# {"size": [w, h], "out": dir, "cells": "res://<folder>", "shots": [{"name", "cam": [x, y, z], "look": [x, y, z], "fov", "hour"}]}: map coordinates; y counts from the
# ground there (a ray down through the terrain) when "above": true. Cells within 1 of the camera and the target are near ones, the rest of the folder far shells.
# Landmarks of data/map/landmarks.json stand where index.json says. Writes draw calls and triangles of every shot to <out>/numbers.txt. Depends on: Atmosphere, DayNight, Graphics.
extends Node3D

var cam := Camera3D.new()
var dn: DayNight
var _hour := 15.0
var _near := {}
var _far := {}
var _grid: CellGrid
var _dir := ""
var _out := PackedStringArray()


func _ready() -> void:
	ResourceLoader.set_abort_on_missing_resources(false)
	var we := WorldEnvironment.new(); we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(we)
	var sun := DirectionalLight3D.new(); sun.name = "Sun"; sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)
	var at := Node.new(); at.name = "Atmosphere"; at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	dn = DayNight.new(); dn.name = "DayNight"; add_child(dn)
	Graphics.choice = "high"; Graphics._apply()
	add_child(cam); cam.current = true; cam.far = 2500.0
	var job := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	get_window().size = Vector2i(job.size[0], job.size[1])
	DirAccess.make_dir_recursive_absolute(job.out)
	_dir = job.cells
	_grid = CellGrid.from_config(DataLoader.load_json("res://data/map/import_config.json"))
	var index := DataLoader.load_json(_dir + "/index.json")
	var proj := MapProjection.new(40.6825183, -99.1036165)
	var marks := DataLoader.load_json("res://data/map/landmarks.json")
	for f in DirAccess.get_files_at(_dir):
		if f.ends_with("_far.scn"):
			var n := (load(_dir + "/" + f) as PackedScene).instantiate()
			_far[f.trim_suffix("_far.scn").trim_prefix("cell_")] = n
			add_child(n)
	for k: String in marks:
		var p := proj.to_local(float(marks[k].lat), float(marks[k].lon))
		if (index.landmarks as Dictionary).has(k) and _far.has(_grid.key(_grid.cell_of(Vector3(p.x, 0, p.y)))) and ResourceLoader.exists(str(marks[k].scene)):
			var ps := load(str(marks[k].scene)) as PackedScene
			var n := ps.instantiate() as Node3D if ps else null
			if n:
				n.position = Vector3(p.x, float(index.landmarks[k]), p.y)
				n.rotation.y = deg_to_rad(float(marks[k].get("rotation_deg", 0.0)))
				add_child(n)
	for s: Dictionary in job.shots:
		await _shot(s, job.out)
	var f := FileAccess.open(str(job.out) + "/numbers.txt", FileAccess.WRITE)
	f.store_string("\n".join(_out) + "\n")
	f.close()
	print("\n".join(_out))
	get_tree().quit()


func _process(_dt: float) -> void:
	if dn:
		dn.hour = _hour


func _shot(s: Dictionary, out: String) -> void:
	_hour = float(s.get("hour", 15.0))
	var eye := Vector3(s.cam[0], s.cam[1], s.cam[2])
	var to := Vector3(s.look[0], s.look[1], s.look[2])
	for p: Vector3 in [eye, to]:
		var c := _grid.cell_of(p)
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var key := _grid.key(c + Vector2i(dx, dz))
				if not _near.has(key) and ResourceLoader.exists("%s/cell_%s.scn" % [_dir, key]):
					_near[key] = (load("%s/cell_%s.scn" % [_dir, key]) as PackedScene).instantiate()
					add_child(_near[key])
	for key: String in _far:
		_far[key].visible = bool(s.get("far_only", false)) or not _near.has(key)
	for key: String in _near:
		_near[key].visible = not bool(s.get("far_only", false))
	await get_tree().physics_frame
	await get_tree().physics_frame
	if s.get("above", false):
		eye.y += _ground(eye)
		to.y += _ground(to)
	cam.position = eye
	cam.look_at(to)
	cam.fov = float(s.get("fov", 65.0))
	for i in 14:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, s.name])
	_out.append("%s: %d draws, %d k triangles" % [s.name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])


# The lowest solid ground there: below any deck.
func _ground(p: Vector3) -> float:
	var skip: Array[RID] = []
	for n in get_tree().root.find_children("Bridges", "StaticBody3D", true, false):
		skip.append((n as StaticBody3D).get_rid())
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 200, p.z), Vector3(p.x, -200, p.z), 1, skip)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit else 0.0
