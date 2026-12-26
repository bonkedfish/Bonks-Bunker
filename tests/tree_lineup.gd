# TreeLineup - D-219: photographs assets/nature/trees/ under the game's own sky and sun, no map needed: rows of every tree, bushes,
# stumps and fallen wood, close looks, and one tree in all three LODs side by side. Pictures: tests/_look/trees_*.png (or --out=<dir>),
# only some: --shots=name,name. Depends on: TreePlanter, Atmosphere, DayNight, assets/nature/trees.
extends Node3D

const GROUPS := [["elm", "ash", "maple", "cottonwood", "honey_locust", "willow"], ["bur_oak", "hackberry", "catalpa", "russian_olive", "siberian_elm", "leafy"],
	["spruce", "pine", "cedar", "bare"]]
const HEIGHT := {"elm": 15, "ash": 12, "maple": 13, "cottonwood": 20, "honey_locust": 11, "willow": 10, "bur_oak": 16, "hackberry": 12, "catalpa": 11,
	"russian_olive": 7, "siberian_elm": 13, "leafy": 10, "spruce": 12, "pine": 16, "cedar": 6, "bare": 10}
const BUSHES := {"bush_round": 1.7, "juniper": 0.9, "lilac": 2.4, "dogwood": 1.8, "boxwood": 1.1}

var cam: Camera3D
var out := "res://tests/_look"
var only: PackedStringArray = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--shots="):
			only = a.trim_prefix("--shots=").split(",")
	var we := WorldEnvironment.new(); we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(we)
	var sun := DirectionalLight3D.new(); sun.name = "Sun"; sun.shadow_enabled = true
	add_child(sun)
	var at := Node.new(); at.name = "Atmosphere"; at.set_script(load("res://scripts/world/atmosphere.gd"))
	add_child(at)
	var dn := DayNight.new(); dn.name = "DayNight"; add_child(dn)
	dn.set_meta("h", 15.0)
	Graphics.choice = "high"; Graphics._apply()
	cam = Camera3D.new(); add_child(cam); cam.current = true; cam.far = 700.0
	var g := MeshInstance3D.new(); g.mesh = PlaneMesh.new(); (g.mesh as PlaneMesh).size = Vector2(1200, 1200)
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.3, 0.29, 0.17); gm.roughness = 1.0; g.material_override = gm; add_child(g)
	var plants: Array = []
	for r in GROUPS.size():
		var x := -60.0
		for id: String in GROUPS[r]:
			for v in (2 if r < 2 else 4 if id != "bare" else 3):
				_put(plants, id, v, Vector3(x, 0, -200.0 * r), float(HEIGHT[id]))
				x += float(HEIGHT[id]) * (0.95 if not id in ["cedar", "spruce", "pine"] else 0.65)
	var bx := 200.0
	for id: String in BUSHES:
		for v in 3:
			_put(plants, id, v, Vector3(bx, 0, 0), BUSHES[id])
			bx += 1.6 + float(BUSHES[id]) * 0.6
	bx = 200.0
	for id: String in ["stump", "dead_trunk", "branch"]:
		for v in int(TreePlanter.info().species[id].variants):
			_put(plants, id, v, Vector3(bx, 0, -40), 2.5 if id == "branch" else 1.0)
			bx += 2.2 if id == "stump" else 5.5
	for k in 3:  # the same elm near / mid / card, side by side so that none hides another
		_put(plants, "elm", 0, Vector3(500 + k * 60, 0, -[30.0, 80.0, 150.0][k]), 15.0)
	TreePlanter.plant(self, plants)
	get_window().size = Vector2i(960, 480)
	for i in 6:
		await get_tree().process_frame
	for r in 3:
		await _shot("row%d" % r, Vector3(-10 if r < 2 else -20, 5, -200.0 * r + 62), Vector3(-10 if r < 2 else -20, 7.5, -200.0 * r), 66)
	await _shot("near_a", Vector3(-54, 1.7, 14), Vector3(-60, 7, 0), 70)
	await _shot("near_b", Vector3(-46, 1.7, -189), Vector3(-60, 6, -200), 70)
	await _shot("near_c", Vector3(-54, 1.7, -391), Vector3(-60, 4, -400), 70)
	await _shot("up", Vector3(-59, 1.7, 2.5), Vector3(-62, 12, -2), 80)
	await _shot("street", Vector3(-73, 1.7, 21), Vector3(-10, 6, -6), 75)
	await _shot("trunk", Vector3(-58.6, 1.6, 2.2), Vector3(-60, 1.0, 0), 60)
	await _shot("bushes", Vector3(210, 1.7, 6), Vector3(210, 0.8, 0), 80)
	await _shot("bush_close", Vector3(203, 1.6, 3), Vector3(202, 0.8, 0), 60)
	await _shot("wood", Vector3(212, 1.7, -31), Vector3(214, 0.3, -40), 75)
	await _shot("stump", Vector3(200.8, 1.5, -38.2), Vector3(200.5, 0.4, -40), 60)
	we.environment.fog_enabled = false  # judged without haze
	we.environment.volumetric_fog_enabled = false
	for k in 3:
		var d: float = [30.0, 80.0, 150.0][k]
		await _shot("lod_%d" % k, Vector3(500 + k * 60, 5, 0), Vector3(500 + k * 60, 7.5, -d), rad_to_deg(2.0 * atan(9.0 / d)))
	print("LINEUP done")
	get_tree().quit()


func _put(list: Array, id: String, v: int, p: Vector3, h: float) -> void:
	list.append([id, v, Transform3D(Basis(Vector3.UP, v * 1.3).scaled(Vector3.ONE * h), p), TreePlanter.shade(p)])


func _shot(shot_name: String, from: Vector3, to: Vector3, fov: float) -> void:
	if not only.is_empty() and not shot_name in only:
		return
	cam.fov = fov
	cam.look_at_from_position(from, to)
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/trees_%s.png" % [out, shot_name])
	print("SHOT %s draws %d tris %d" % [shot_name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
