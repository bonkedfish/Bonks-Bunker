# BakeImpostors - D-219: photographs every tree of assets/nature/trees/trees.json from 4 sides, colour + alpha and normals as the camera
# sees them, 256 px a tile, 16 x 16, into /tmp/tree_far_big.png and _n_big.png; then tools/trees/shrink_impostors.py makes the game's
# tree_far.png / tree_far_n.png of them. Needs a real renderer (not headless). Run after build_trees.tscn, import once more
# at the end. Depends on: shaders/tree_bake.gdshader.
extends Node

const DIR := "res://assets/nature/trees"
const BIG := 256


func _ready() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/trees.json"))
	var grid := int(info.grid)
	var card := float(info.card_m)
	get_window().size = Vector2i(64, 64)
	var vp := SubViewport.new()  # all trees side by side in one picture, tile by tile
	vp.size = Vector2i(BIG, BIG) * grid
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	vp.add_child(env)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = card * grid
	cam.position = Vector3(card * grid * 0.5, -card * grid * 0.5, 5)
	vp.add_child(cam)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/tree_bake.gdshader")
	for k: String in ["cards", "cards_n", "bark", "bark_n"]:
		mat.set_shader_parameter(k, load("%s/%s.png" % [DIR, {"cards": "tree_cards", "cards_n": "tree_cards_n"}.get(k, k)]))
	for id: String in info.species:
		var sp: Dictionary = info.species[id]
		if int(sp.tile) < 0:
			continue
		for v in int(sp.variants):
			for side in 4:
				var tile := int(sp.tile) + v * 4 + side
				var mi := MeshInstance3D.new()
				mi.mesh = load("%s/%s_%d.res" % [DIR, id, v])
				mi.material_override = mat
				mi.rotation.y = -side * PI * 0.5
				mi.position = Vector3((tile % grid + 0.5) * card, -(tile / grid + 1.0) * card + 0.07, 0)
				vp.add_child(mi)
	for what in 2:
		mat.set_shader_parameter("what", what)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.save_png(["/tmp/tree_far_big.png", "/tmp/tree_far_n_big.png"][what])
		print("picture ", what, " ", Time.get_ticks_msec())
	print("IMPOSTORS done")
	get_tree().quit()
