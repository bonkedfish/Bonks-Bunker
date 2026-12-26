# BuildTrees - D-219: work file of grow_trees.py (/tmp/grown_trees, or --in=) -> assets/nature/trees/: <id>_<variant>.res (near) and
# <id>_<variant>_mid.res, their shared materials mat_*.tres far_card / far_only.res (one quad for impostors)
# and trees.json (variants a species, impostor tile numbers).
# Run after grow_trees.py, then bake_impostors.tscn. Headless is fine. Depends on: TreeMesh, shaders/tree.gdshader.
extends Node

const DIR := "res://assets/nature/trees"
const NEEDLE := ["spruce", "pine", "cedar", "juniper"]

var mats := {}


func _ready() -> void:
	var path := "/tmp/grown_trees"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--in="):
			path = a.trim_prefix("--in=")
	var shapes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/tree_shapes.json")).species
	var info := {"species": {}, "tile_px": 128, "views": 4, "grid": 16, "card_m": 1.28}
	var tile := 0
	var bytes := 0
	for t: Dictionary in TreeMesh.read(path):
		var id: String = t.id
		var kind := str(shapes[id].get("kind", "bush" if str(shapes[id].get("form", "")) == "bush" else "tree"))
		for part: String in ["near", "mid"]:
			var file := "%s/%s_%d%s.res" % [DIR, id, t.variant, "_mid" if part == "mid" else ""]
			var m: ArrayMesh = t[part]
			m.surface_set_material(0, _mat(kind, part, id in NEEDLE))
			ResourceSaver.save(m, file, ResourceSaver.FLAG_COMPRESS)
			bytes += m.surface_get_array_len(0) * 40
		if not info.species.has(id):
			info.species[id] = {"kind": kind, "variants": 0, "tile": tile if kind == "tree" else -1}
		info.species[id].variants += 1
		if kind == "tree":
			tile += 4
	var f := FileAccess.open(DIR + "/trees.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(info, "\t"))
	f.close()
	for far_only in [false, true]:  # the card all far trees share: x -0.5..0.5, y 0..1
		var q := ArrayMesh.new()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0)])
		a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
		a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 0, 3, 2])
		q.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/tree_far.gdshader")
		m.set_shader_parameter("atlas", load(DIR + "/tree_far.png"))
		m.set_shader_parameter("atlas_n", load(DIR + "/tree_far_n.png"))
		m.set_shader_parameter("far_only", far_only)
		q.surface_set_material(0, m)
		q.custom_aabb = AABB(Vector3(-0.7, -0.1, -0.7), Vector3(1.4, 1.35, 1.4))
		ResourceSaver.save(q, DIR + ("/far_only.res" if far_only else "/far_card.res"))
	print("BUILD_TREES done: %d species, %d impostor tiles, about %.0f MB of vertices" % [info.species.size(), tile, bytes / 1048576.0])
	get_tree().quit()


func _mat(kind: String, part: String, needle: bool) -> ShaderMaterial:
	var id := "mat_%s_%s%s" % [kind, part, "_needle" if needle else ""]
	if mats.has(id):
		return mats[id]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/tree.gdshader")
	m.set_shader_parameter("cards", load(DIR + "/tree_cards.png"))
	m.set_shader_parameter("cards_n", load(DIR + "/tree_cards_n.png"))
	m.set_shader_parameter("bark", load(DIR + "/bark.png"))
	m.set_shader_parameter("bark_n", load(DIR + "/bark_n.png"))
	m.set_shader_parameter("deciduous", not needle)
	m.set_shader_parameter("part", {"tree_near": 0, "tree_mid": 1, "bush_near": 4, "bush_mid": 2, "ground_near": 4, "ground_mid": 2}[kind + "_" + part])
	if kind != "tree":
		m.set_shader_parameter("push_r", 0.95 if kind == "bush" else 0.0)
		m.set_shader_parameter("sway_m", 0.1 if kind == "bush" else 0.0)
		m.set_shader_parameter("limb_sway_m", 0.25 if kind == "bush" else 0.0)
	ResourceSaver.save(m, "%s/%s.tres" % [DIR, id])
	m.take_over_path("%s/%s.tres" % [DIR, id])
	mats[id] = m
	return m
