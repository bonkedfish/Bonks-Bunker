# TreeTest - D-219: the grown trees keep their promises: every species and variant is there with its trunk / limb / crown shape (D-091),
# within its triangle budget; a finished cell's plants keep their spots, turns and heights when TreeReskin swaps them; the far shell loses
# its cones and nothing else; discs still hit wood and leaves; a bullet at a trunk or through a crown is noticed (TreeHits).
# Headless. Result: tests/_look/tree_test.txt, exit code 1 on failure. Depends on: TreePlanter, TreeReskin, TreeHits, DiscFlightRules.
extends Node

const TreeReskin := preload("res://tools/map_import/tree_reskin.gd")

var fails := 0
var log := PackedStringArray()


class FakeGrid:
	func rect_of(_c: Vector2i) -> Rect2:
		return Rect2(-128, -128, 256, 256)


class FakeStreamer extends Node3D:
	var grid := FakeGrid.new()
	var near_loaded := {}


func _ready() -> void:
	_meshes()
	_reskin()
	_shell()
	_say("%d failures" % fails)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/_look"))
	var f := FileAccess.open("res://tests/_look/tree_test.txt", FileAccess.WRITE)
	f.store_string("\n".join(log))
	f.close()
	get_tree().quit(1 if fails > 0 else 0)


func _meshes() -> void:
	var veg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/vegetation.json"))
	for id: String in veg.species.keys() + ["leafy", "bare", "stump", "dead_trunk", "branch"]:
		_ok(TreePlanter.has(id), "no grown plant for %s" % id)
	for mix: String in veg.tree_mixes:
		for id: String in veg.tree_mixes[mix]:
			_ok(TreePlanter.has(id), "tree mix %s wants %s" % [mix, id])
	var tris := [0, 0]
	var tiles := {}
	for id: String in TreePlanter.info().species:
		var sp: Dictionary = TreePlanter.info().species[id]
		for v in int(sp.variants):
			for mid in [false, true]:
				var m := TreePlanter.mesh(id, v, mid)
				_ok(m != null and m.get_surface_count() == 1 and m.surface_get_material(0) != null, "%s %d is not one surface with a material" % [id, v])
				var n := m.surface_get_array_index_len(0) / 3
				tris[int(mid)] = maxi(tris[int(mid)], n)
				_ok(n < (1700 if mid else 11000), "%s %d has %d triangles" % [id, v, n])
				_ok(m.has_meta("tree_shape"), "%s %d has no tree_shape" % [id, v])
			if sp.kind != "tree":
				continue
			var box := TreePlanter.mesh(id, v).get_aabb()
			_ok(absf(box.end.y - 1.02) < 0.05, "%s %d is %.2f high" % [id, v, box.end.y])
			_ok(box.position.y > -0.05, "%s %d reaches %.2f under the ground" % [id, v, box.position.y])
			var shape: Dictionary = TreePlanter.mesh(id, v).get_meta("tree_shape")
			var top: Vector3 = shape.trunk[1]
			_ok(Vector2(top.x, top.z).length() < 0.09, "%s %d leans %.2f" % [id, v, Vector2(top.x, top.z).length()])
			if id != "bare":
				_ok(not shape.blobs.is_empty() and DiscFlightRules.canopy_contact(shape.blobs[0][0], shape, 0.0) != DiscFlightRules.Canopy.NONE, "%s %d: a disc flies through" % [id, v])
			for k in 4:
				var t := int(sp.tile) + v * 4 + k
				_ok(not tiles.has(t) and t < 256, "impostor tile %d used twice" % t)
				tiles[t] = true
	_say("most triangles near %d, mid %d; %d impostor tiles" % [tris[0], tris[1], tiles.size()])


func _reskin() -> void:
	var streamer := FakeStreamer.new()
	streamer.add_to_group("world_streamer")
	add_child(streamer)
	var cell := Node3D.new()
	streamer.add_child(cell)
	streamer.near_loaded[Vector2i.ZERO] = cell
	var holder := Node3D.new()
	holder.name = "Vegetation"
	cell.add_child(holder)
	var body := StaticBody3D.new()
	body.name = "Colliders"
	holder.add_child(body)
	var spots := {}
	for kind: String in ["tree_elm", "mid_tree_elm", "tree_bare", "tree_bur_oak", "tree_lilac", "shrub_a", "shrub_c", "stump", "dead_trunk", "branch", "corn"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = BoxMesh.new()
		mm.instance_count = 5
		var n := MultiMeshInstance3D.new()
		n.name = kind + "_1_0_0"
		n.multimesh = mm
		n.position = Vector3(32, 3, 32)
		var b := PackedFloat32Array()
		for i in 5:
			var p := Vector3(i * 9.0 - 20.0, 0.5, float(absi(hash(kind)) % 50) - 25.0)
			var q := Basis(Vector3.UP, i).scaled(Vector3.ONE * 11.0)
			b.append_array([q.x.x, q.y.x, q.z.x, p.x, q.x.y, q.y.y, q.z.y, p.y, q.x.z, q.y.z, q.z.z, p.z])
			if not kind.begins_with("mid") and kind != "corn":
				spots[(p + n.position).snapped(Vector3.ONE * 0.1)] = 11.0
		mm.buffer = b
		holder.add_child(n)
	var plants := TreeReskin.gather(holder)
	_ok(plants.size() == 45, "%d plants read, 45 stood there" % plants.size())
	for t: Array in plants:
		var xf: Transform3D = t[2]
		_ok(spots.has(xf.origin.snapped(Vector3.ONE * 0.1)), "%s moved to %s" % [t[0], xf.origin])
		if t[0] in ["elm", "bare", "bur_oak"]:
			_ok(absf(xf.basis.y.length() - 11.0) < 0.01, "%s changed its height" % t[0])
	TreePlanter.plant(holder, plants)
	_ok(holder.has_node("corn_1_0_0") and holder.has_node("Colliders"), "corn or colliders were lost")
	var near := 0
	var cards := 0
	for n in holder.get_children():
		if str(n.name).begins_with("tree_") or str(n.name).begins_with("stump") or str(n.name).begins_with("dead_t") or str(n.name).begins_with("branch"):
			near += n.multimesh.instance_count
		elif n.name == "FarTrees":
			cards = n.multimesh.instance_count
	_ok(near == 45 and cards == 15, "planted %d near and %d cards, not 45 and 15" % [near, cards])
	var again := TreeReskin.gather(holder)
	_ok(again.size() == 45, "a second run finds %d plants" % again.size())
	var pick_same := true
	for i in again.size():
		pick_same = pick_same and again[i][1] == TreePlanter.pick(again[i][0], again[i][2].origin)
	_ok(pick_same, "a second run picks other trees")
	TreePlanter.plant(holder, again)
	# bullets
	for t: Array in again:
		if t[0] != "elm":
			continue
		var foot: Vector3 = t[2].origin
		var before := TreeHits.hits
		OS.delay_msec(70)
		TreeHits.shot(get_tree(), foot + Vector3(9, 1.5, 0.05), foot + Vector3(0.35, 1.5, 0.0))
		_ok(TreeHits.hits > before, "a bullet in the trunk is not noticed")
		before = TreeHits.hits
		OS.delay_msec(70)
		TreeHits.shot(get_tree(), foot + Vector3(0, 7.5, 14), foot + Vector3(0, 7.5, -30))
		_ok(TreeHits.hits > before, "a bullet through the crown is not noticed")
		before = TreeHits.hits
		OS.delay_msec(70)
		TreeHits.shot(get_tree(), foot + Vector3(0, 60, 14), foot + Vector3(0, 60, -30))
		_ok(TreeHits.hits == before, "a bullet high over the trees counts")
		break
	streamer.queue_free()


func _shell() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Color in [Color(0.5, 0.45, 0.4), Color(0.36, 0.37, 0.24) * 0.9, Color(0.36, 0.37, 0.24) * 0.75 * 1.05, Color(0.3, 0.27, 0.22) * 0.87, Color(0.45, 0.43, 0.38)]:
		for v: Vector3 in [Vector3.ZERO, Vector3.UP, Vector3.RIGHT]:
			st.set_color(c)
			st.set_normal(Vector3.BACK)
			st.add_vertex(v)
	var clean := TreeReskin.clean_shell(st.commit())
	_ok(clean != null and clean.surface_get_array_len(0) == 6, "the far shell keeps cones or loses walls")


func _ok(good: bool, text: String) -> void:
	if not good:
		fails += 1
		_say("FAIL " + text)


func _say(text: String) -> void:
	log.append(text)
	print(text)
