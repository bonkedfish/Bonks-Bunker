# TreeLineup — photographs the baked D-098 species and plant meshes side by side (no map needed): trees at their
# mean height in a row (built fresh from TreeMesh), then the bushes and ground plants up close. Run after build_cells (it makes the meshes).
# D-130: trees and bushes are built through VegetationBuilder.species_meshes, so they come out textured (bark + leaf
# cards) when the card textures are baked; tree_lineup_mid.png shows the vertex-coloured mid-distance LOD row,
# tree_lineup_close.png an elm and a spruce up close. Logs triangles per tree and perf to tests/_look/tree_lineup.txt.
# Results: tests/_look/tree_lineup_trees.png, tree_lineup_mid.png, tree_lineup_close.png, tree_lineup_small.png.
# Depends on: TreeMesh, VegetationBuilder, data/art/vegetation.json (species, plants, out_dir), the baked plant meshes.
extends Node3D

const OUT_DIR := "res://tests/_look"

var _builder: VegetationBuilder
var _near: Array[MeshInstance3D] = []
var _mid: Array[MeshInstance3D] = []
var _log := PackedStringArray()


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var veg := DataLoader.load_json("res://data/art/vegetation.json")
	var dir := str(veg.out_dir)
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.24, 0.45, 0.76)
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	ground.mesh = pm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.45, 0.4, 0.3)
	ground.material_override = gmat
	add_child(ground)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	# trees: one row, labelled by order (elm, ash, maple, cottonwood, honey locust, willow, spruce, pine, cedar)
	_builder = VegetationBuilder.new()
	_builder.prepare_cards()
	_log.append("cards: %s" % ("textured" if not _builder._cards.is_empty() else "NOT BAKED - untextured"))
	var x := 0.0
	var small: Array = []
	var bushes: Array = []
	var spots := {}
	for id: String in veg.species:
		var sp: Dictionary = veg.species[id]
		if bool(sp.get("bush", false)):
			bushes.append(sp)
			continue
		var h := float(sp.height_m[0] + sp.height_m[1]) * 0.5
		x += h * 0.45
		_put_built(id, sp, Vector3(x, 0, 0), h)  # built fresh from the current TreeMesh, so shape edits show without a re-bake
		spots[id] = [x, h]
		x += h * 0.45 + 2.0
	for id: String in veg.plants:
		var p: Dictionary = veg.plants[id]
		small.append(["%s/plant_%s_%%d.res" % [dir, id], float(p.height_m[0] + p.height_m[1]) * 0.5, int(p.variants)])
	cam.position = Vector3(x * 0.5, 9.0, x * 0.62)
	cam.look_at(Vector3(x * 0.5, 7.0, 0))
	await _shot("tree_lineup_trees.png")
	_perf("row of trees")
	for mi: MeshInstance3D in _near:
		mi.visible = false
	for mi: MeshInstance3D in _mid:
		mi.visible = true
	await _shot("tree_lineup_mid.png")
	_perf("row, mid LOD")
	for mi: MeshInstance3D in _near:
		mi.visible = true
	for mi: MeshInstance3D in _mid:
		mi.visible = false
	var elm: Array = spots.get("elm", [x * 0.2, 15.0])
	cam.position = Vector3(elm[0] + 4.0, 2.2, 13.0)
	cam.look_at(Vector3(elm[0] + 8.0, elm[1] * 0.55, 0))
	await _shot("tree_lineup_close.png")
	_perf("close-up")
	# small things: a row at z = 40
	var sx := 0.0
	for sp: Dictionary in bushes:
		for v in int(sp.variants):
			var h := float(sp.height_m[0] + sp.height_m[1]) * 0.5
			_put_built("", sp, Vector3(sx, 0, 40), h, v)
			sx += maxf(1.2, h * 1.2)
		sx += 1.0
	for s: Array in small:
		for v in s[2]:
			_put(str(s[0]) % v, Vector3(sx, 0, 40), s[1])
			sx += maxf(1.2, s[1] * 1.2)
		sx += 1.0
	cam.position = Vector3(sx * 0.5, 2.2, 40 + sx * 0.55)
	cam.look_at(Vector3(sx * 0.5, 0.6, 40))
	await _shot("tree_lineup_small.png")
	var f := FileAccess.open(OUT_DIR + "/tree_lineup.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	get_tree().quit()


func _perf(what: String) -> void:
	_log.append("perf %s: %.1f ms frame, %d draw calls, %d primitives, %d MB video memory" % [what,
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)])


func _put(path: String, at: Vector3, height: float) -> void:
	if not ResourceLoader.exists(path):
		push_warning("TreeLineup: no mesh " + path)
		return
	var mi := MeshInstance3D.new()
	mi.mesh = load(path)
	mi.position = at
	var h := maxf(mi.mesh.get_aabb().size.y, 0.01)
	mi.scale = Vector3.ONE * height / h
	add_child(mi)


func _put_built(id: String, sp: Dictionary, at: Vector3, height: float, variant := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9898 + variant
	var r := float(sp.trunk_radius_m[0] + sp.trunk_radius_m[1]) * 0.5 / float(sp.height_m[1])
	var c: Array = sp.canopy_colors[variant % sp.canopy_colors.size()]
	var b: Array = sp.bark_color
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pair := _builder.species_meshes(rng, sp, r * 1.6, Color(b[0], b[1], b[2]), Color(c[0], c[1], c[2]), mat)
	for k in 2:
		var mesh: Mesh = pair[k]
		if mesh == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = at
		mi.scale = Vector3.ONE * height / maxf(mesh.get_aabb().size.y, 0.01)
		mi.visible = k == 0
		add_child(mi)
		(_near if k == 0 else _mid).append(mi)
	if id != "":
		var tris := 0
		for si in pair[0].get_surface_count():
			tris += pair[0].surface_get_array_len(si) / 3
		_log.append("%s: %d triangles textured, surfaces %s" % [id, tris, pair[0].get_meta("surfaces", ["vertex colour"])])


func _shot(file: String) -> void:
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT_DIR + "/" + file))
