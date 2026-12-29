# VegetationBuilder — scatters instanced props for the map importer (D-043, D-044): vegetation from
# data/art/vegetation.json and street clutter from data/art/clutter.json (one builder per data file).
# Makes the shared assets once into out_dir: generated TreeMesh variants and reduced-LOD copies of the
# approved Poly Haven models (whole glTF meshes as variants, or "nodes" regexes merging parts of a modular set into
# one prop), alpha-scissor materials. Then for each cell turns a list of placements into MultiMeshInstance3D nodes
# per kind/variant and block_m block (so visibility ranges cull per block) plus one StaticBody3D of simple colliders.
# Placement points are chosen by build_cells (it knows roads and buildings).
# Colliders match the models (D-091): a tree's trunk collider runs along its mesh's own trunk (its "tree_shape"
# metadata: lean, length, bark thickness at chest height); collide_radius_m props get a cylinder as tall as the model
# (it used to be 3 m for everything - stumps had an invisible column that stopped players and discs).
# Species and plants (D-098): "species" become kinds tree_<id> (trunk colliders unless a
# bush), "plants" become kinds by id (PlantMesh: tall grass, wildflowers, reeds; no collision, no shadows).
# Cars (D-225) are not clutter: car_planter.gd plants them.
# Trees, bushes, stumps, fallen wood (D-219): the grown meshes of assets/nature/trees/, planted with their three distances by TreePlanter
# (same as reskin_trees.tscn does in finished cells); this builder only places them and makes their colliders.
# Depends on: DataLoader, TreePlanter, TreeReskin, PlantMesh, imported glTFs under models_dir.
class_name VegetationBuilder
extends RefCounted

const TreeReskin := preload("res://tools/map_import/tree_reskin.gd")
const DATA_PATH := "res://data/art/vegetation.json"

var data: Dictionary
var error := ""
var holder_name := "Vegetation"
var kinds: Dictionary = {}  # kind id -> { meshes: [Mesh], visible_m, shadows, collide_radius, collide_box, collide }
var rust: Dictionary = {}  # D-138 decay.json "rust", set by build_cells before make_assets (clutter only)
var _rust_mats := {}  # original material -> its vertex-colour copy


static var stand_ins := false  # D-227 tests in a copy without the downloaded models: a small box stands for each missing one


static func _load_model(path: String, names: Array) -> Node:
	if ResourceLoader.exists(path) or not stand_ins:
		return (load(path) as PackedScene).instantiate()
	var root := Node3D.new()
	for n: String in (names if not names.is_empty() else ["a", "b", "c", "d"]):
		var mi := MeshInstance3D.new()
		mi.name = n.replace("^", "").replace("$", "").replace(".*", "")
		mi.mesh = BoxMesh.new()
		mi.mesh.size = Vector3.ONE * 0.05
		root.add_child(mi)
	return root


func _init(data_path := DATA_PATH, node_name := "Vegetation") -> void:
	holder_name = node_name
	data = DataLoader.load_json(data_path)
	for key in ["models_dir", "out_dir", "block_m", "props", "placement"]:
		if not data.has(key):
			error = "%s: missing '%s'" % [data_path, key]
			return
	for id: String in data.props:
		var path := "%s/%s" % [data.models_dir, data.props[id].gltf]
		if not ResourceLoader.exists(path) and not stand_ins:
			error = "model %s not imported - run tools/assets/fetch_models.tscn, then open the editor once" % path
			return


# Builds and saves every mesh/material once. Call before build_cell().
func make_assets() -> void:
	var dir := str(data.out_dir)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var vc_mat := ShaderMaterial.new()  # D-161 vertex colour + seasons (was a StandardMaterial: same look at summer)
	vc_mat.shader = load("res://shaders/season_vc.gdshader")
	vc_mat.set_shader_parameter("roughness", 0.9)
	vc_mat.set_shader_parameter("foliage", holder_name == "Vegetation")
	if data.has("species"):
		_tree_kinds()
	if data.has("plants"):
		_make_plants(dir, vc_mat)
	for id: String in data.props:
		var p: Dictionary = data.props[id]
		var root := _load_model("%s/%s" % [data.models_dir, p.gltf], p.get("nodes", []))
		var found: Array = []
		_find_meshes(root, found)
		var meshes: Array = []
		if bool(p.get("tuft", false)):  # D-219 G: from the plant atlas
			var trng := RandomNumberGenerator.new()
			trng.seed = 219
			for i in int(p.get("variants", 1)):
				meshes.append(PlantCards.clump(trng, i))
		elif p.has("nodes"):
			for pattern: String in p.nodes:
				var re := RegEx.create_from_string(pattern)
				var parts: Array = []
				for mi: MeshInstance3D in found:
					if re.search(str(mi.name)):
						parts.append(mi)
				meshes.append(_merged(parts, root, float(p.lod_ratio)))
		else:
			for i in mini(int(p.get("variants", 1)), found.size()):
				meshes.append(_merged([found[i]], root, float(p.lod_ratio)))
		var rust_amount := DecayMesh.rust_amount(rust, id) if not rust.is_empty() else -1.0
		for i in meshes.size():
			if rust_amount > 0.0:  # D-138: before the fit, which rebuilds the LODs
				meshes[i] = DecayMesh.rusted(meshes[i], rust_amount, rust, id.hash() + i, _rust_mats)
			ResourceSaver.save(meshes[i], "%s/%s_%d.res" % [dir, id, i], ResourceSaver.FLAG_CHANGE_PATH)
		root.free()
		kinds[id] = {"meshes": meshes, "visible_m": float(p.visible_m), "shadows": bool(p.shadows),
			"collide_radius": float(p.get("collide_radius_m", 0.0)), "collide_box": p.get("collide_box_m", []),
			"collide": str(p.get("collide", ""))}


# Kearney species (D-098): kind "tree_<id>" per data.species entry, and the unnamed "leafy" and dead "bare" ones.
func _tree_kinds() -> void:
	for id: String in ["leafy", "bare"] + data.species.keys():
		var bush := bool((data.species.get(id, {}) as Dictionary).get("bush", false))
		var meshes: Array = []
		for v in int(TreePlanter.info().species[id].variants):
			meshes.append(TreePlanter.mesh(id, v))
		kinds["tree_" + id] = {"meshes": meshes, "visible_m": 0.0, "shadows": true, "collide_radius": 0.0 if bush else 0.25,
			"collide_box": [], "collide": ""}


# Ground plants (D-098): one kind per data.plants id.
func _make_plants(dir: String, _vc_mat: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2468
	var wind: Dictionary = data.get("wind", {})  # D-137: plants sway (vertex colour + wind shader)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/plant_sway.gdshader")
	mat.set_shader_parameter("sway_m", float(wind.get("plant_sway_m", 0.12)))
	mat.set_shader_parameter("sway_height_m", float(wind.get("plant_height_m", 0.9)))
	ResourceSaver.save(mat, "%s/plant_sway.tres" % dir, ResourceSaver.FLAG_CHANGE_PATH)
	for id: String in data.plants:
		var p: Dictionary = data.plants[id]
		var meshes: Array = []
		var pmat := mat
		if p.has("sway_height_m") or p.has("season_only"):  # D-160 tall crops bend over their own height
			pmat = mat.duplicate()
			pmat.set_shader_parameter("sway_height_m", float(p.get("sway_height_m", wind.get("plant_height_m", 0.9))))
			pmat.set_shader_parameter("season_only", int(p.get("season_only", 0)))  # D-161 autumn-only litter
			ResourceSaver.save(pmat, "%s/plant_sway_%s.tres" % [dir, id], ResourceSaver.FLAG_CHANGE_PATH)
		for i in int(p.variants):
			var m := PlantMesh.build(rng, str(p.kind), p, i)
			if m.surface_get_material(0) == null:  # D-219 atlas plants bring their own
				m.surface_set_material(0, pmat)
			ResourceSaver.save(m, "%s/plant_%s_%d.res" % [dir, id, i], ResourceSaver.FLAG_CHANGE_PATH)
			meshes.append(m)
		kinds[id] = {"meshes": meshes, "visible_m": float(p.visible_m), "visible_from_m": float(p.get("visible_from_m", 0.0)),
			"shadows": false, "collide_radius": 0.0,
			"collide_box": [], "collide": ""}


# How a tree kind shows in the far shell (build_cells._far_tree): "round", "cone", "bare", or "" (bushes, plants:
# nothing far away).
func far_style(kind: String) -> String:
	if kind == "tree_bare":
		return "bare"
	if kind == "tree_leafy":
		return "round"
	if not kind.begins_with("tree_") or not data.has("species") or not data.species.has(kind.substr(5)):
		return ""
	var sp: Dictionary = data.species[kind.substr(5)]
	return "" if bool(sp.get("bush", false)) else str(sp.get("far", "round"))


# Scale range for a kind (trees: height in metres).
func scale_range(kind: String) -> Vector2:
	if kind.begins_with("tree_") and data.has("species") and data.species.has(kind.substr(5)):
		var h: Array = data.species[kind.substr(5)].height_m
		return Vector2(float(h[0]), float(h[1]))
	if data.has("plants") and data.plants.has(kind):
		return Vector2(float(data.plants[kind].height_m[0]), float(data.plants[kind].height_m[1]))
	if kind.begins_with("tree_"):
		return Vector2(float(data.trees.height_m[0]), float(data.trees.height_m[1]))
	if not data.props.has(kind):  # D-138 generated decay kinds have no props entry
		return Vector2.ONE
	var s: Array = data.props[kind].scale
	return Vector2(float(s[0]), float(s[1]))


# One cylinder along a TreeMesh trunk ({trunk: [base, top, r0, r1]} in mesh units, scaled by s): as thick as the bark
# a quarter of the way up (chest to head height on a grown tree), leaning with it, up to where the branches start.
func _add_trunk(body: StaticBody3D, shape_info: Dictionary, basis: Basis, pos: Vector3, s: float) -> void:
	var t: Array = shape_info.trunk
	var a: Vector3 = pos + basis * ((t[0] as Vector3) * s)
	var b: Vector3 = pos + basis * ((t[1] as Vector3) * s)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var cyl := CylinderShape3D.new()
	cyl.height = a.distance_to(b)
	cyl.radius = lerpf(float(t[2]), float(t[3]), 0.25) * s
	var shape := CollisionShape3D.new()
	shape.shape = cyl
	shape.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	body.add_child(shape)


# placements: Array of [kind, variant, Vector3 position, yaw, scale]; kind "_box" adds only a box collider
# (scale = Vector3 size, position = box centre). Adds a holder_name node under root.
func build_cell(root: Node3D, placements: Array) -> int:
	if placements.is_empty():
		return 0
	var holder := Node3D.new()
	holder.name = holder_name
	root.add_child(holder)
	var body := StaticBody3D.new()
	body.name = "Colliders"
	var groups := {}  # "kind|variant|bx|bz" -> Array of Transform3D
	var grown: Array = []  # for TreePlanter
	var block := float(data.block_m)
	for pl: Array in placements:
		var kind: String = pl[0]
		var pos: Vector3 = pl[2]
		if kind == "_box":
			_add_box(body, pl[4], Transform3D(Basis(Vector3.UP, pl[3]), pos))
			continue
		var s: float = pl[4]
		var basis := Basis(Vector3.UP, pl[3])
		if kind.begins_with("tree_"):  # session 12-11: a small lean, from the spot (so a rebuild keeps it)
			var lr := RandomNumberGenerator.new()
			lr.seed = hash(Vector2i(roundi(pos.x * 10.0), roundi(pos.z * 10.0)))
			var lean := deg_to_rad(lr.randf_range(0.0, float(data.get("natural_trees", {}).get("lean_deg", 0.0))))
			basis = Basis(Vector3.UP.cross(Vector3.FORWARD.rotated(Vector3.UP, lr.randf() * TAU)), lean) * basis
		var xf := Transform3D(basis.scaled(Vector3.ONE * s), pos)
		var variant := int(pl[1])
		var plant: Array = TreeReskin.swap(kind, xf) if holder_name == "Vegetation" else []
		if not plant.is_empty():
			grown.append(plant)
			variant = int(plant[1]) if kind.begins_with("tree_") else variant
		else:
			var key := "%s|%d|%d|%d" % [kind, variant, floori(pos.x / block), floori(pos.z / block)]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(xf)
		var k: Dictionary = kinds[kind]
		var mesh: Mesh = k.meshes[variant]
		var aabb: AABB = mesh.get_aabb()
		if kind.begins_with("tree_") and float(k.collide_radius) > 0.0 and mesh.has_meta("tree_shape"):
			_add_trunk(body, mesh.get_meta("tree_shape"), basis, pos, s)
		elif float(k.collide_radius) > 0.0:
			var shape := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = float(k.collide_radius) * (s / 10.0 if kind.begins_with("tree_") else s)
			cyl.height = maxf(aabb.size.y * s, 0.2)
			shape.shape = cyl
			shape.position = pos + Vector3(0, aabb.position.y * s + cyl.height * 0.5, 0)
			body.add_child(shape)
		elif k.collide_box.size() == 3:
			var size := Vector3(k.collide_box[0], k.collide_box[1], k.collide_box[2]) * s
			_add_box(body, size, Transform3D(basis, pos + Vector3(0, size.y * 0.4, 0)))
		elif k.collide == "box":
			_add_box(body, aabb.size * s, Transform3D(basis, pos + basis * (aabb.get_center() * s)))
		elif k.collide == "cylinder":
			var shape := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = maxf(aabb.size.x, aabb.size.z) * 0.5 * s
			cyl.height = aabb.size.y * s
			shape.shape = cyl
			shape.position = pos + Vector3(0, cyl.height * 0.5, 0)
			body.add_child(shape)
	var keys := groups.keys()
	keys.sort()
	for key: String in keys:
		var parts := key.split("|")
		var k: Dictionary = kinds[parts[0]]
		var xfs: Array = groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = k.meshes[int(parts[1])]
		mm.instance_count = xfs.size()
		var mmi := MultiMeshInstance3D.new()
		mmi.name = key.replace("|", "_")
		mmi.multimesh = mm
		mmi.visibility_range_end = float(k.visible_m)
		mmi.visibility_range_end_margin = 10.0
		if float(k.get("visible_from_m", 0.0)) > 0.0:  # D-160 far-only versions (crop strips) hand over from the near ones
			mmi.visibility_range_begin = float(k.visible_from_m)
			mmi.visibility_range_begin_margin = 10.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		if not bool(k.shadows):
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Put the node at the block centre so the visibility range is measured from there.
		var centre := Vector3((int(parts[2]) + 0.5) * block, 0.0, (int(parts[3]) + 0.5) * block)
		var c_y := 0.0
		for xf: Transform3D in xfs:
			c_y += xf.origin.y
		centre.y = c_y / xfs.size()
		mmi.position = centre
		for i in xfs.size():
			var xf: Transform3D = xfs[i]
			xf.origin -= centre
			mm.set_instance_transform(i, xf)
		holder.add_child(mmi)
	TreePlanter.plant(holder, grown)
	if body.get_child_count() > 0:
		holder.add_child(body)
	else:
		body.free()
	return placements.size()


func _add_box(body: StaticBody3D, size: Vector3, xf: Transform3D) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.transform = xf
	body.add_child(shape)


func _find_meshes(node: Node, out: Array) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		out.append(node)
	for c in node.get_children():
		_find_meshes(c, out)


# One mesh from several glTF parts: each part's imported LOD closest to ratio x full, its transform within the
# scene baked in, surfaces merged per material, then moved so the footprint is centred on x = z = 0.
func _merged(parts: Array, root: Node, ratio: float) -> ArrayMesh:
	var by_mat := {}  # Material -> SurfaceTool
	var order: Array = []
	for mi: MeshInstance3D in parts:
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != root and n is Node3D:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var src := mi.mesh
		for s in src.get_surface_count():
			var tmp := ArrayMesh.new()
			tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _lod_arrays(src, s, ratio))
			var mat := mi.get_active_material(s)
			if not by_mat.has(mat):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				by_mat[mat] = st
				order.append(mat)
			(by_mat[mat] as SurfaceTool).append_from(tmp, 0, xf)
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	var out := ArrayMesh.new()
	var arrays_list: Array = []
	for mat in order:
		var st: SurfaceTool = by_mat[mat]
		st.generate_tangents()
		var arrays := st.commit_to_arrays()
		for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			lo = lo.min(v)
			hi = hi.max(v)
		arrays_list.append(arrays)
	var shift := Vector3(-(lo.x + hi.x) * 0.5, 0.0, -(lo.z + hi.z) * 0.5)
	for i in arrays_list.size():
		var arrays: Array = arrays_list[i]
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for j in verts.size():
			verts[j] += shift
		arrays[Mesh.ARRAY_VERTEX] = verts
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(i, _scissor(order[i]))
	return out


# The surface's arrays with the imported LOD index buffer closest to ratio x the full index count.
func _lod_arrays(src: Mesh, s: int, ratio: float) -> Array:
	var arrays := src.surface_get_arrays(s)
	for extra in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		arrays[extra] = null  # D-116: some downloaded models carry these; a static prop never needs them
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var target := idx.size() * ratio
	var best := idx
	var info := RenderingServer.mesh_get_surface(src.get_rid(), s)
	var wide := int(arrays[Mesh.ARRAY_VERTEX].size()) > 65535
	for lod: Dictionary in info.get("lods", []):
		var bytes: PackedByteArray = lod.index_data
		var cand := bytes.to_int32_array() if wide else _u16(bytes)
		if absf(cand.size() - target) < absf(best.size() - target) and cand.size() >= 3:
			best = cand
	arrays[Mesh.ARRAY_INDEX] = best
	return arrays


func _scissor(mat: Material) -> Material:
	var m := mat as BaseMaterial3D
	if m == null:
		return mat
	m = m.duplicate() as BaseMaterial3D
	if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _u16(bytes: PackedByteArray) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(bytes.size() / 2)
	for i in out.size():
		out[i] = bytes.decode_u16(i * 2)
	return out
