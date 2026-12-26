# ItemModel - D-202 a 3D model for any inventory item, for the Sons of the Forest style inventory mat: weapons use
# their real .glb (data/weapons/weapon_anims.json "model") laid on their side; everything else is a small stand-in
# built from primitives (a can, a bottle, a helmet, a disc ...) by shape name from data/ui/inventory_mat.json,
# vertex-coloured and merged into one mesh (one draw call). build() returns a Node3D whose model is centred over
# its origin, resting on y = 0, its longest side along x. Meshes are cached per item id.
# Depends on: DataLoader, data/ui/inventory_mat.json, data/weapons/weapon_anims.json.
class_name ItemModel
extends RefCounted

const DATA := "res://data/ui/inventory_mat.json"

static var _d: Dictionary = {}
static var _meshes := {}
static var _mat: StandardMaterial3D
static var _scenes := {}


static func data() -> Dictionary:
	if _d.is_empty():
		_d = DataLoader.load_json(DATA)
	return _d


static func _lookup(table: Dictionary, id: String) -> Variant:
	if table.has(id):
		return table[id]
	for k: String in table:
		if k.ends_with("*") and id.begins_with(k.trim_suffix("*")):
			return table[k]
	return null


# Starts loading every weapon's real model on a worker thread (build() then gets it without a wait).
static func preload_weapons() -> void:
	for id: String in (GunPose.data().get("weapons", {}) as Dictionary):
		var path := str(GunPose.weapon(id).get("model", ""))
		if path != "" and ResourceLoader.exists(path) and not _scenes.has(path):
			ResourceLoader.load_threaded_request(path)


static func shape_of(id: String, category: String) -> String:
	var s: Variant = _lookup(data().get("shapes", {}), id)
	return str(s) if s != null else str(data().get("category_shape", {}).get(category, "scrap"))


static func color_of(id: String) -> Color:
	var c: Variant = _lookup(data().get("colors", {}), id)
	if c is Array:
		return Color(c[0], c[1], c[2])
	var h := hash(id)
	return Color.from_hsv(float(h % 360) / 360.0, 0.45, 0.75)


static func build(id: String, category: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Item_" + id
	var model_path := str(GunPose.weapon(id).get("model", "")) if category == "weapon" else ""
	if model_path != "" and ResourceLoader.exists(model_path):
		if not _scenes.has(model_path):
			var st := ResourceLoader.load_threaded_get_status(model_path)
			_scenes[model_path] = ResourceLoader.load_threaded_get(model_path) if st != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE else load(model_path)
		var inst := (_scenes[model_path] as PackedScene).instantiate() as Node3D
		var holder := Node3D.new()
		holder.basis = Basis(Vector3.UP, -PI * 0.5) * Basis(Vector3.BACK, PI * 0.5)  # on its side, barrel to +x
		holder.add_child(inst)
		root.add_child(holder)
		_fit(root, holder)
		return root
	if not _meshes.has(id):
		_meshes[id] = _make(shape_of(id, category), color_of(id))
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[id]
	root.add_child(mi)
	_fit(root, mi)
	return root


# Re-centres `node` under root: footprint centre on the origin, bottom on y = 0, longest side along x.
static func _fit(root: Node3D, node: Node3D) -> void:
	var box := _aabb(node, node.transform)
	if box.size.z > box.size.x * 1.05:
		node.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO) * node.transform
		box = _aabb(node, node.transform)
	node.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
	root.set_meta("size", box.size)


static func _aabb(node: Node3D, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [[node, xf]]
	while not stack.is_empty():
		var e: Array = stack.pop_back()
		var n: Node = e[0]
		var t: Transform3D = e[1]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var b := t * (n as MeshInstance3D).get_aabb()
			out = b if first else out.merge(b)
			first = false
		for c in n.get_children():
			if c is Node3D:
				stack.append([c, t * (c as Node3D).transform])
	return out


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.roughness = 0.55
	return _mat


# --- stand-in shapes (metres, roughly real size) -------------------------------------------------------------

static func _make(shape: String, c: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var white := Color(0.92, 0.92, 0.9)
	var metal := Color(0.7, 0.72, 0.75)
	var dark := Color(0.12, 0.12, 0.13)
	var gold := Color(0.9, 0.7, 0.25)
	match shape:
		"can":
			_cyl(st, Vector3(0, 0.05, 0), 0.033, 0.1, c)
			_cyl(st, Vector3(0, 0.101, 0), 0.03, 0.004, metal)
		"tallboy":
			_cyl(st, Vector3(0, 0.075, 0), 0.033, 0.15, c)
			_cyl(st, Vector3(0, 0.151, 0), 0.03, 0.004, metal)
		"bottle", "water_bottle":
			var a := 0.55 if shape == "bottle" else 0.4
			_cyl(st, Vector3(0, 0.07, 0), 0.03, 0.14, Color(c, 1.0).darkened(0.2) if shape == "bottle" else c.lightened(0.3))
			_cyl(st, Vector3(0, 0.165, 0), 0.012, 0.05, c.darkened(a * 0.3))
			_cyl(st, Vector3(0, 0.195, 0), 0.013, 0.012, metal if shape == "bottle" else Color(0.2, 0.4, 0.9))
			_cyl(st, Vector3(0, 0.07, 0), 0.031, 0.05, white)
		"shot":
			_cyl(st, Vector3(0, 0.025, 0), 0.022, 0.05, c, 0.018)
		"cup":
			_cyl(st, Vector3(0, 0.06, 0), 0.04, 0.12, Color(0.85, 0.1, 0.12), 0.03)
			_cyl(st, Vector3(0, 0.115, 0), 0.037, 0.008, c)
		"jar":
			_cyl(st, Vector3(0, 0.06, 0), 0.045, 0.12, c)
			_cyl(st, Vector3(0, 0.125, 0), 0.04, 0.015, metal)
		"wine_box":
			_box(st, Vector3(0, 0.06, 0), Vector3(0.15, 0.12, 0.08), Color(0.45, 0.1, 0.15))
			_box(st, Vector3(0.02, 0.06, 0.041), Vector3(0.08, 0.05, 0.002), white)
		"pill_bottle":
			_cyl(st, Vector3(0, 0.03, 0), 0.022, 0.06, Color(0.95, 0.55, 0.1))
			_cyl(st, Vector3(0, 0.067, 0), 0.024, 0.014, white)
		"bandage":
			_cyl(st, Vector3(0, 0.035, 0), 0.035, 0.06, white, -1.0, Vector3.RIGHT)
		"joint":
			_cyl(st, Vector3(0, 0.006, 0), 0.006, 0.09, white, -1.0, Vector3.RIGHT)
			_cyl(st, Vector3(0.046, 0.006, 0), 0.0065, 0.006, Color(0.9, 0.35, 0.1), -1.0, Vector3.RIGHT)
		"mushroom":
			_cyl(st, Vector3(0, 0.02, 0), 0.008, 0.04, Color(0.9, 0.88, 0.8))
			_sphere(st, Vector3(0, 0.04, 0), 0.025, Color(0.6, 0.4, 0.25), true)
			_cyl(st, Vector3(0.04, 0.015, 0.01), 0.006, 0.03, Color(0.9, 0.88, 0.8))
			_sphere(st, Vector3(0.04, 0.03, 0.01), 0.018, Color(0.55, 0.35, 0.2), true)
		"tab":
			_box(st, Vector3(0, 0.0015, 0), Vector3(0.025, 0.003, 0.025), c)
		"baggie":
			_box(st, Vector3(0, 0.006, 0), Vector3(0.06, 0.012, 0.08), Color(0.85, 0.88, 0.9))
			_box(st, Vector3(0, 0.008, 0.01), Vector3(0.04, 0.008, 0.04), c)
			_box(st, Vector3(0, 0.012, -0.036), Vector3(0.06, 0.004, 0.006), Color(0.8, 0.2, 0.2))
		"jerky":
			_box(st, Vector3(0, 0.005, 0), Vector3(0.13, 0.01, 0.045), Color(0.4, 0.18, 0.1))
			_box(st, Vector3(0.01, 0.012, 0.02), Vector3(0.1, 0.008, 0.035), Color(0.45, 0.2, 0.1))
		"chips_bag":
			_box(st, Vector3(0, 0.025, 0), Vector3(0.13, 0.05, 0.18), c)
			_box(st, Vector3(0, 0.051, 0), Vector3(0.07, 0.002, 0.07), white)
		"hotdog":
			_box(st, Vector3(0, 0.02, 0), Vector3(0.16, 0.04, 0.05), Color(0.85, 0.65, 0.35))
			_cyl(st, Vector3(0, 0.04, 0), 0.014, 0.19, Color(0.7, 0.25, 0.15), -1.0, Vector3.RIGHT)
		"corndog":
			_cyl(st, Vector3(0.03, 0.02, 0), 0.02, 0.11, Color(0.8, 0.55, 0.2), -1.0, Vector3.RIGHT)
			_cyl(st, Vector3(-0.08, 0.02, 0), 0.004, 0.11, Color(0.85, 0.75, 0.55), -1.0, Vector3.RIGHT)
		"disc":
			_cyl(st, Vector3(0, 0.01, 0), 0.105, 0.02, c)
			_cyl(st, Vector3(0, 0.021, 0), 0.07, 0.002, c.lightened(0.3))
		"cap_pile":
			for k in 4:
				_cyl(st, Vector3(0.022 * (k % 2) - 0.01, 0.003 + 0.004 * k, 0.02 * (k / 2) - 0.01), 0.014, 0.004, [metal, Color(0.8, 0.1, 0.1), gold, metal][k])
		"chips":
			for k in 3:
				_cyl(st, Vector3(0.0, 0.004 + 0.0075 * k, 0.0), 0.02, 0.007, [Color(0.8, 0.1, 0.12), white, gold][k])
			_cyl(st, Vector3(0.045, 0.004, 0.01), 0.02, 0.007, Color(0.1, 0.5, 0.25))
		"paper", "ticket", "card":
			var sz := Vector3(0.1, 0.002, 0.14) if shape == "paper" else (Vector3(0.09, 0.002, 0.05) if shape == "ticket" else Vector3(0.063, 0.002, 0.088))
			_box(st, Vector3(0, 0.001, 0), sz, Color(0.95, 0.93, 0.8) if shape != "ticket" else Color(0.95, 0.85, 0.3))
			_box(st, Vector3(0, 0.0025, 0), Vector3(sz.x * 0.7, 0.001, sz.z * 0.08), dark)
		"book":
			_box(st, Vector3(0, 0.015, 0), Vector3(0.13, 0.03, 0.18), Color(0.35, 0.2, 0.12))
			_box(st, Vector3(0.002, 0.015, 0), Vector3(0.125, 0.026, 0.176), Color(0.92, 0.9, 0.82))
		"key":
			_box(st, Vector3(0.01, 0.003, 0), Vector3(0.06, 0.006, 0.01), gold)
			_cyl(st, Vector3(-0.03, 0.003, 0), 0.015, 0.006, gold)
		"keycard":
			_box(st, Vector3(0, 0.0015, 0), Vector3(0.085, 0.003, 0.054), c)
			_box(st, Vector3(-0.02, 0.0035, 0), Vector3(0.02, 0.001, 0.015), gold)
		"lighter":
			_box(st, Vector3(0, 0.03, 0), Vector3(0.025, 0.06, 0.012), Color(0.85, 0.2, 0.2))
			_box(st, Vector3(0, 0.065, 0), Vector3(0.022, 0.01, 0.012), metal)
		"star":
			_cyl(st, Vector3(0, 0.003, 0), 0.03, 0.006, gold, -1.0, Vector3.UP, 5)
		"tp":
			_cyl(st, Vector3(0, 0.05, 0), 0.055, 0.1, white)
			_cyl(st, Vector3(0, 0.05, 0), 0.02, 0.102, Color(0.6, 0.5, 0.35))
		"cone":
			_box(st, Vector3(0, 0.01, 0), Vector3(0.24, 0.02, 0.24), Color(0.95, 0.4, 0.05))
			_cyl(st, Vector3(0, 0.17, 0), 0.1, 0.3, Color(0.95, 0.4, 0.05), 0.02)
			_cyl(st, Vector3(0, 0.2, 0), 0.06, 0.05, white, 0.045)
		"golf_ball":
			_sphere(st, Vector3(0, 0.021, 0), 0.021, white)
		"tee":
			_cyl(st, Vector3(0, 0.003, 0), 0.003, 0.05, Color(0.95, 0.85, 0.2), -1.0, Vector3.RIGHT)
		"plunger":
			_cyl(st, Vector3(0.05, 0.01, 0), 0.01, 0.4, Color(0.6, 0.45, 0.25), -1.0, Vector3.RIGHT)
			_cyl(st, Vector3(-0.17, 0.05, 0), 0.06, 0.07, Color(0.8, 0.1, 0.1), 0.02, Vector3.LEFT)
		"gnome":
			_cyl(st, Vector3(0, 0.07, 0), 0.06, 0.14, Color(0.2, 0.4, 0.8), 0.04)
			_sphere(st, Vector3(0, 0.17, 0), 0.04, Color(0.95, 0.8, 0.7))
			_cyl(st, Vector3(0, 0.2, 0), 0.04, 0.12, Color(0.85, 0.1, 0.1), 0.0)
			_box(st, Vector3(0, 0.14, 0.03), Vector3(0.05, 0.04, 0.02), white)
		"pin":
			_cyl(st, Vector3(0, 0.03, 0), 0.03, 0.38, white, 0.025, Vector3.RIGHT)
			_cyl(st, Vector3(0.09, 0.03, 0), 0.025, 0.03, Color(0.85, 0.1, 0.1), -1.0, Vector3.RIGHT)
		"duck":
			_sphere(st, Vector3(0, 0.035, 0), 0.04, Color(0.98, 0.85, 0.1))
			_sphere(st, Vector3(0.035, 0.075, 0), 0.025, Color(0.98, 0.85, 0.1))
			_box(st, Vector3(0.065, 0.072, 0), Vector3(0.025, 0.01, 0.02), Color(0.95, 0.45, 0.1))
		"phone":
			_box(st, Vector3(0, 0.0075, 0), Vector3(0.1, 0.015, 0.05), Color(0.5, 0.52, 0.55))
			_box(st, Vector3(0.02, 0.016, 0), Vector3(0.04, 0.002, 0.035), dark)
		"vhs":
			_box(st, Vector3(0, 0.0125, 0), Vector3(0.19, 0.025, 0.1), dark)
			_box(st, Vector3(0, 0.026, 0), Vector3(0.12, 0.002, 0.06), white)
		"trophy":
			_box(st, Vector3(0, 0.02, 0), Vector3(0.08, 0.04, 0.08), Color(0.2, 0.12, 0.08))
			_cyl(st, Vector3(0, 0.07, 0), 0.01, 0.06, gold)
			_cyl(st, Vector3(0, 0.13, 0), 0.045, 0.07, gold, 0.02)
		"model_car":
			_box(st, Vector3(0, 0.02, 0), Vector3(0.16, 0.025, 0.07), c)
			_box(st, Vector3(-0.01, 0.042, 0), Vector3(0.08, 0.02, 0.06), c.darkened(0.2))
			for w: Vector2 in [Vector2(-0.05, -0.036), Vector2(0.05, -0.036), Vector2(-0.05, 0.036), Vector2(0.05, 0.036)]:
				_cyl(st, Vector3(w.x, 0.012, w.y), 0.012, 0.01, dark, -1.0, Vector3.BACK)
		"plate":
			_box(st, Vector3(0, 0.004, 0), Vector3(0.3, 0.008, 0.15), white)
			_box(st, Vector3(0, 0.009, -0.05), Vector3(0.26, 0.002, 0.03), Color(0.2, 0.35, 0.75))
			_box(st, Vector3(0, 0.009, 0.015), Vector3(0.2, 0.002, 0.06), dark)
		"head":
			_cyl(st, Vector3(0, 0.04, 0), 0.04, 0.08, Color(0.9, 0.8, 0.7))
			_sphere(st, Vector3(0, 0.15, 0), 0.09, Color(0.92, 0.82, 0.72))
		"lunchbox":
			_box(st, Vector3(0, 0.05, 0), Vector3(0.2, 0.1, 0.09), c)
			_box(st, Vector3(0, 0.11, 0), Vector3(0.08, 0.015, 0.02), dark)
		"tape":
			_cyl(st, Vector3(0, 0.025, 0), 0.05, 0.05, Color(0.65, 0.67, 0.7))
			_cyl(st, Vector3(0, 0.025, 0), 0.03, 0.052, Color(0.55, 0.45, 0.3))
		"wrench":
			_box(st, Vector3(0, 0.005, 0), Vector3(0.22, 0.01, 0.025), metal)
			_box(st, Vector3(0.11, 0.005, 0), Vector3(0.04, 0.01, 0.05), metal)
			_cyl(st, Vector3(-0.11, 0.005, 0), 0.022, 0.01, metal)
		"battery":
			_box(st, Vector3(0, 0.09, 0), Vector3(0.26, 0.18, 0.17), dark)
			_cyl(st, Vector3(-0.08, 0.19, -0.05), 0.012, 0.02, Color(0.8, 0.15, 0.15))
			_cyl(st, Vector3(0.08, 0.19, -0.05), 0.012, 0.02, Color(0.2, 0.2, 0.25))
		"cinder":
			_box(st, Vector3(0, 0.095, 0), Vector3(0.39, 0.19, 0.19), Color(0.55, 0.55, 0.53))
			_box(st, Vector3(-0.09, 0.191, 0), Vector3(0.12, 0.002, 0.11), Color(0.25, 0.25, 0.25))
			_box(st, Vector3(0.09, 0.191, 0), Vector3(0.12, 0.002, 0.11), Color(0.25, 0.25, 0.25))
		"gas_can":
			_box(st, Vector3(0, 0.13, 0), Vector3(0.3, 0.26, 0.15), Color(0.8, 0.1, 0.08))
			_cyl(st, Vector3(0.13, 0.28, 0), 0.015, 0.1, Color(0.9, 0.75, 0.2), -1.0, Vector3(1, 1, 0).normalized())
			_box(st, Vector3(-0.04, 0.28, 0), Vector3(0.14, 0.03, 0.03), dark)
		"scooter":
			_box(st, Vector3(0, 0.06, 0), Vector3(0.5, 0.04, 0.13), Color(0.15, 0.6, 0.85))
			_cyl(st, Vector3(-0.22, 0.05, 0), 0.05, 0.03, dark, -1.0, Vector3.BACK)
			_cyl(st, Vector3(0.22, 0.05, 0), 0.05, 0.03, dark, -1.0, Vector3.BACK)
			_cyl(st, Vector3(0.24, 0.3, 0), 0.015, 0.5, metal)
		"scrap":
			_box(st, Vector3(-0.03, 0.01, 0), Vector3(0.12, 0.02, 0.08), Color(0.5, 0.35, 0.25))
			_box(st, Vector3(0.04, 0.02, 0.02), Vector3(0.08, 0.015, 0.06), metal)
			_box(st, Vector3(0.0, 0.03, -0.02), Vector3(0.06, 0.01, 0.1), Color(0.45, 0.45, 0.42))
		"sack":
			_box(st, Vector3(0, 0.04, 0), Vector3(0.18, 0.08, 0.25), c)
			_box(st, Vector3(0, 0.081, 0.06), Vector3(0.1, 0.002, 0.08), Color(0.3, 0.5, 0.2))
		"wheel":
			_cyl(st, Vector3(0, 0.025, 0), 0.12, 0.05, dark)
			_cyl(st, Vector3(0, 0.026, 0), 0.06, 0.052, metal)
		"donut":
			_cyl(st, Vector3(0, 0.015, 0), 0.045, 0.03, Color(0.85, 0.6, 0.3))
			_cyl(st, Vector3(0, 0.031, 0), 0.04, 0.004, Color(0.95, 0.55, 0.7))
			_cyl(st, Vector3(0, 0.032, 0), 0.015, 0.006, Color(0.85, 0.6, 0.3))
		"case":
			_box(st, Vector3(0, 0.05, 0), Vector3(0.36, 0.1, 0.24), Color(0.22, 0.24, 0.26))
			_box(st, Vector3(0, 0.105, 0), Vector3(0.1, 0.015, 0.025), dark)
			_box(st, Vector3(-0.12, 0.101, 0.1), Vector3(0.03, 0.004, 0.02), metal)
			_box(st, Vector3(0.12, 0.101, 0.1), Vector3(0.03, 0.004, 0.02), metal)
		"ammo_box", "shells_box":
			var col := Color(0.75, 0.15, 0.1) if shape == "shells_box" else c
			_box(st, Vector3(0, 0.03, 0), Vector3(0.14, 0.06, 0.09), col)
			_box(st, Vector3(0, 0.061, 0), Vector3(0.1, 0.002, 0.05), Color(0.92, 0.85, 0.5))
			for k in 3:
				_cyl(st, Vector3(-0.03 + 0.03 * k, 0.01, 0.065), 0.006 if shape == "ammo_box" else 0.011, 0.02, gold)
		"helmet":
			_sphere(st, Vector3(0, 0.0, 0), 0.13, c, true)
			_box(st, Vector3(0.11, 0.06, 0), Vector3(0.04, 0.08, 0.2), dark if c.v > 0.5 else Color(0.3, 0.35, 0.4))
		"vest":
			_box(st, Vector3(0, 0.04, 0), Vector3(0.36, 0.08, 0.34), c)
			_box(st, Vector3(0.15, 0.06, -0.12), Vector3(0.1, 0.06, 0.08), c.darkened(0.15))
			_box(st, Vector3(0.15, 0.06, 0.12), Vector3(0.1, 0.06, 0.08), c.darkened(0.15))
			_box(st, Vector3(-0.05, 0.081, 0), Vector3(0.18, 0.004, 0.24), c.darkened(0.3))
		"pants":
			_box(st, Vector3(0.12, 0.025, 0), Vector3(0.12, 0.05, 0.3), c)
			_box(st, Vector3(-0.08, 0.025, -0.075), Vector3(0.32, 0.05, 0.12), c)
			_box(st, Vector3(-0.08, 0.025, 0.075), Vector3(0.32, 0.05, 0.12), c)
		"red_dot":
			_box(st, Vector3(0, 0.015, 0), Vector3(0.07, 0.03, 0.035), dark)
			_cyl(st, Vector3(0, 0.04, 0), 0.014, 0.05, dark, -1.0, Vector3.RIGHT)
			_cyl(st, Vector3(0.026, 0.04, 0), 0.011, 0.002, Color(0.9, 0.2, 0.2), -1.0, Vector3.RIGHT)
		"scope":
			_cyl(st, Vector3(0, 0.025, 0), 0.015, 0.22, dark, -1.0, Vector3.RIGHT)
			_cyl(st, Vector3(0.1, 0.025, 0), 0.024, 0.06, dark, -1.0, Vector3.RIGHT)
			_cyl(st, Vector3(-0.09, 0.025, 0), 0.02, 0.05, dark, -1.0, Vector3.RIGHT)
			_cyl(st, Vector3(0, 0.045, 0), 0.008, 0.02, dark)
		"suppressor":
			_cyl(st, Vector3(0, 0.02, 0), 0.02, 0.17, dark, -1.0, Vector3.RIGHT)
		"compensator":
			_cyl(st, Vector3(0, 0.016, 0), 0.016, 0.06, dark, -1.0, Vector3.RIGHT)
			_box(st, Vector3(0.01, 0.03, 0), Vector3(0.012, 0.004, 0.018), metal)
		"mag_ext", "mag_quick":
			_box(st, Vector3(0, 0.013, 0), Vector3(0.2 if shape == "mag_ext" else 0.12, 0.026, 0.035), dark)
			if shape == "mag_quick":
				_box(st, Vector3(-0.065, 0.013, 0), Vector3(0.02, 0.03, 0.04), Color(0.85, 0.55, 0.1))
		_:
			_box(st, Vector3(0, 0.03, 0), Vector3(0.1, 0.06, 0.1), c)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, material())
	return mesh


static func _box(st: SurfaceTool, c: Vector3, size: Vector3, col: Color) -> void:
	var m := BoxMesh.new()
	m.size = size
	_add(st, m, Transform3D(Basis.IDENTITY, c), col)


# A cylinder of radius r (top radius `top` when >= 0) and height h centred at c, its axis along `axis`.
static func _cyl(st: SurfaceTool, c: Vector3, r: float, h: float, col: Color, top := -1.0, axis := Vector3.UP, segs := 14) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r if top < 0.0 else top
	m.bottom_radius = r
	m.height = h
	m.radial_segments = segs
	m.rings = 1
	var b := Basis.IDENTITY
	if not axis.is_equal_approx(Vector3.UP):
		var ax := Vector3.UP.cross(axis)
		b = Basis(ax.normalized(), Vector3.UP.angle_to(axis)) if ax.length() > 0.0001 else Basis(Vector3.RIGHT, PI)
	_add(st, m, Transform3D(b, c), col)


static func _sphere(st: SurfaceTool, c: Vector3, r: float, col: Color, hemi := false) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r if hemi else r * 2.0
	m.is_hemisphere = hemi
	m.radial_segments = 14
	m.rings = 7
	_add(st, m, Transform3D(Basis.IDENTITY, c), col)


static func _add(st: SurfaceTool, m: PrimitiveMesh, xf: Transform3D, col: Color) -> void:
	var arr := m.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in idx:
		st.set_color(col)
		st.add_vertex(xf * v[i])
