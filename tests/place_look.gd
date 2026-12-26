# PlaceLook - D-216: shots of a hand-built landmark from inside or outside, under the game's own sky, sun and exposure, with a fake local
# player so tables and people build themselves. Job (--job=<json>): {"scene": "res://world/landmarks/x.scn", "size": [w, h], "out": dir, "warm": frames,
# "shots": [{"name", "cam": [x, y, z], "look": [x, y, z], "fov", "hour", "frames", "hide": [node names]}], "people": true}
# Run: studio.sh <project> <job> with STUDIO_SCENE=res://tests/place_look.tscn. Depends on: Atmosphere, DayNight.
extends Node3D

var cam: Camera3D
var dn: DayNight
var sun: DirectionalLight3D


class Me extends Node3D:
	var peer_id := 1
	var net_name := "Me"
	var health := Health2.new()
	var inventory := Inv.new()
	class Health2 extends RefCounted:
		func is_dead() -> bool: return false
	class Inv extends RefCounted:
		func count(_id: String) -> int: return 200
		func host_remove(_id: String, n: int) -> int: return n
		func host_add(_id: String, _n: int) -> void: pass


func _ready() -> void:
	var we := WorldEnvironment.new(); we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(we)
	sun = DirectionalLight3D.new(); sun.name = "Sun"; sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	var at := Node.new(); at.name = "Atmosphere"; at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	dn = DayNight.new(); dn.name = "DayNight"; add_child(dn)
	Graphics.choice = "high"; Graphics._apply()
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(300, 300); g.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.36, 0.33, 0.24); g.material_override = gm; g.position.y = -0.03; add_child(g)
	cam = Camera3D.new(); add_child(cam); cam.current = true; cam.near = 0.05
	var me := Me.new()
	var job := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			job = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--job=")))
	if bool(job.get("people", false)):  # the tables' own people and crowd: slow on the CPU renderer
		me.add_to_group("players"); me.add_to_group("local_player")
	add_child(me)
	for j: Dictionary in job.get("jobs", [job]):  # D-218: several places in one run
		await _place(j, me)
	get_tree().quit()


func _place(job: Dictionary, me: Node3D) -> void:
	get_window().size = Vector2i(job.size[0], job.size[1])
	DirAccess.make_dir_recursive_absolute(str(job.out))
	var lm := (load(str(job.scene)) as PackedScene).instantiate() as Node3D
	lm.name = str(job.get("key", "casino"))
	for n: String in job.get("without", []):  # people build themselves later, many materials at once
		if lm.has_node(n):
			lm.get_node(n).free()
	add_child(me)
	add_child(lm)
	for lid in lm.find_children("Ceiling_*", "StaticBody3D", false, false) if bool(job.get("probes", false)) else []:  # D-218: the rooms' probes as InteriorLook makes them
		var bx := ((lid.get_child(0) as CollisionShape3D).shape as BoxShape3D).size
		var y0 := float(lid.get_meta("floor_y"))
		var rp := ReflectionProbe.new()
		rp.interior = true
		rp.size = Vector3(bx.x + 0.3, (lid as Node3D).position.y - y0 + 0.3, bx.z + 0.3)
		rp.position = Vector3((lid as Node3D).position.x, (y0 + (lid as Node3D).position.y) * 0.5, (lid as Node3D).position.z)
		rp.ambient_mode = ReflectionProbe.AMBIENT_COLOR
		rp.ambient_color = Color(0.2, 0.19, 0.17)
		rp.intensity = 0.85
		rp.blend_distance = 0.1
		rp.max_distance = 40.0
		lm.add_child(rp)
	var first := true
	for s: Dictionary in job.shots:
		dn.set_meta("h", float(s.get("hour", 12.5)))
		cam.fov = float(s.get("fov", 75.0))
		cam.look_at_from_position(Vector3(s.cam[0], s.cam[1], s.cam[2]), Vector3(s.look[0], s.look[1], s.look[2]))
		me.position = Vector3(s.cam[0], 0.12, s.cam[2])
		for n: String in s.get("hide", []):
			for x in lm.find_children(n, "Node3D", true, false):
				(x as Node3D).visible = false
		if first:  # show the place piece by piece in a tiny window: many new materials in one frame lock up the CPU renderer
			var kids: Array = lm.find_children("*", "VisualInstance3D", true, false).filter(func(n: Node) -> bool: return (n as Node3D).visible)
			for n: Node3D in kids:
				n.visible = false
			get_window().size = Vector2i(96, 54)
			for ps in lm.find_children("*", "Node3D", true, false):
				if ps is PropStream:
					for w in 200:
						if (ps as PropStream)._next >= (ps as PropStream).props.size():
							break
						await get_tree().process_frame
						OS.delay_msec(30)
			sun.shadow_enabled = false
			var seen := {}
			var lamps: Array = kids.filter(func(n: Node) -> bool: return n is Light3D)
			for n: Node3D in kids:  # D-218: one frame per new material (also inside a landmark built of rooms), the other meshes of it come free
				if n is Light3D:
					continue
				var mt: Material = (n as MeshInstance3D).material_override if n is MeshInstance3D else null
				n.visible = true
				if not seen.has(mt):
					seen[mt] = true
					await get_tree().process_frame
			await get_tree().process_frame
			for i in lamps.size():
				lamps[i].visible = true
				if i % 40 == 0:
					await get_tree().process_frame
			sun.shadow_enabled = true
			await get_tree().process_frame
			print("shown at %d ms" % Time.get_ticks_msec())
			get_window().size = Vector2i(job.size[0], job.size[1])
		for i in int(job.get("warm", 6)) if first else int(s.get("frames", 4)):
			await get_tree().process_frame
		first = false
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(job.out).path_join(str(s.name) + ".png"))
		print("SHOT %s draws %d tris %d  %d ms" % [s.name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Time.get_ticks_msec()])
	lm.queue_free()
	await get_tree().process_frame


func _process(_delta: float) -> void:
	dn.hour = dn.get_meta("h", 12.5)
