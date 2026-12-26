# SceneReader - D-214: a landmark scene as plain nodes: meshes, bodies, shapes and placed scenes with their transforms and
# groups, but no scripts running and no trouble when a placed model isn't there. For tools and tests that look at the
# geometry (landmark_floors.gd, landmark_walk_test). Pure loading, no scene of the game is changed. Depends on nothing.
extends RefCounted

const KINDS := ["Node3D", "MeshInstance3D", "StaticBody3D", "CollisionShape3D", "Marker3D"]


static func read(path: String) -> Node3D:
	var ps := ResourceLoader.load(path) as PackedScene
	return _build(ps, 0) if ps else null


static func _build(ps: PackedScene, depth: int) -> Node3D:
	var s := ps.get_state()
	var made := {}  # path in the scene -> node
	var root: Node3D = null
	for i in s.get_node_count():
		var inst := s.get_node_instance(i)
		var node: Node3D = null
		if inst:
			node = _build(inst, depth + 1) if depth < 6 else null
		elif str(s.get_node_type(i)) in KINDS:
			node = ClassDB.instantiate(s.get_node_type(i)) as Node3D
		elif s.get_node_type(i) == &"" and i > 0:  # changes to a node inside a placed scene
			continue
		if node == null:
			node = Node3D.new()
			node.set_meta("missing", true)
		node.name = s.get_node_name(i)
		for p in s.get_node_property_count(i):
			var key := s.get_node_property_name(i, p)
			if key in [&"transform", &"position", &"rotation", &"scale", &"basis", &"visible", &"mesh", &"shape", &"disabled", &"collision_layer", &"collision_mask"] \
					and key in node:
				node.set(key, s.get_node_property_value(i, p))
		for g in s.get_node_groups(i):
			node.add_to_group(g)
		if i == 0:
			root = node
			made[NodePath(".")] = node
		else:
			var parent: Node = made.get(s.get_node_path(i, true), root)
			parent.add_child(node)
			made[s.get_node_path(i)] = node
	return root
