# LandmarkLooks - D-221: the drawn part of the landmarks comes and goes with the camera; the rest (nodes, scripts, colliders, lamps, loot, everything
# with RPCs) is always there on every peer. A landmark loaded from its shell (LightFiles.LANDMARKS) lists its empty mesh nodes in the meta "looks"; when the
# camera is near enough the original scene file is read in the background and its meshes and materials are put into those very nodes,
# a few per frame; when the camera is far away they are taken out again and textures nobody else uses leave video memory.
# How near: streaming.json looks_* (bigger places from farther, never past the view distance), farther along the way of a fast rider. After filling, children of the
# landmark that have looks_shown() are told. LandmarkLoader makes one of these. Depends on: Graphics (view distance), CellWants (ahead_of).
class_name LandmarkLooks
extends Node

const CHECK_S := 0.3
const PROPS := ["mesh", "multimesh", "material_override", "material_overlay"]

var _cfg: Dictionary = {}
var _places: Array[Dictionary] = []  # {node, path, box (world), state, list, next}
var _check_in := 0.0
var _was := Vector3.INF
var _waiting := 0  # files being read
enum { EMPTY, READING, LISTING, FILLING, SHOWN, CLEARING }


func setup(cfg: Dictionary) -> void:
	_cfg = cfg


# node: a placed landmark; path: its original scene. Without the meta it is a whole one: nothing to do.
func add(node: Node3D, path: String) -> void:
	if not node.has_meta("looks"):
		return
	var local: AABB = node.get_meta("looks_box", AABB())
	_places.append({"node": node, "path": path, "box": node.global_transform * local, "state": EMPTY, "list": [], "next": 0})


# Are the landmark's pictures in (always true for one that is loaded whole)?
static func shown(landmark: Node) -> bool:
	return not landmark.has_meta("looks") or bool(landmark.get_meta("looks_in", false))


# Every landmark the camera at `at` should see is drawn (loading screen, tests).
func settled_at(at: Vector3) -> bool:
	for p in _places:
		if int(p.state) != SHOWN and _distance(p, at) < _reach(p):
			return false
	return true


func count_shown() -> int:
	var n := 0
	for p in _places:
		n += 1 if int(p.state) == SHOWN else 0
	return n


func _process(delta: float) -> void:
	_check_in -= delta
	if _check_in <= 0.0:
		_check(CHECK_S - _check_in)
		_check_in = CHECK_S
	var t := Time.get_ticks_usec()
	for p in _places:
		if int(p.state) in [LISTING, FILLING, CLEARING]:
			var until := t + int(1500.0 if get_tree().get_first_node_in_group("loading_screen") == null else 12000.0)
			if int(p.state) == LISTING:
				_list(p, until)
			else:
				_some(p, until)
			break


func _check(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := cam.global_position
	var v := (at - _was) / dt if _was != Vector3.INF else Vector3.ZERO
	_was = at
	var ahead := CellWants.ahead_of(v, _cfg, float(_cfg.get("ahead_s", 9.0))) if v.length() < 90.0 else Vector3.ZERO
	for p in _places:
		if not is_instance_valid(p.node):
			continue
		var d := minf(_distance(p, at), _distance(p, at + ahead * 0.5))
		match int(p.state):
			EMPTY:
				if d < _reach(p) and _waiting < 2 and ResourceLoader.load_threaded_request(p.path, "PackedScene") == OK:
					p.state = READING
					_waiting += 1
			READING:
				var st := ResourceLoader.load_threaded_get_status(p.path)
				if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					continue
				_waiting -= 1
				if st != ResourceLoader.THREAD_LOAD_LOADED:
					push_warning("LandmarkLooks: cannot read %s" % p.path)
					p.state = SHOWN  # (empty, but not tried for ever)
					continue
				p.scene = ResourceLoader.load_threaded_get(p.path)
				p.want = {}
				for path: String in (p.node as Node).get_meta("looks"):
					p.want[path] = true
				p.list = []
				p.next = 0
				p.state = LISTING
			SHOWN:
				if d > _reach(p) + float(_cfg.get("looks_keep_m", 120.0)):
					(p.node as Node).set_meta("looks_in", false)
					p.list = (p.node as Node).get_meta("looks")
					p.next = 0
					p.state = CLEARING


func _distance(p: Dictionary, at: Vector3) -> float:
	var box: AABB = p.box
	return at.distance_to(at.clamp(box.position, box.end))


func _reach(p: Dictionary) -> float:
	var size := (p.box as AABB).size
	return minf(maxf(float(_cfg.get("looks_min_m", 300.0)), maxf(size.y * 3.0, maxf(size.x, size.z)) * float(_cfg.get("looks_per_size", 8.0))),
		Graphics.get_view_distance() + float(_cfg.get("looks_past_view_m", 80.0)))


# p.list = [node, property, value] for every empty node, read from the scene file's own list: nothing is instantiated. Goes on until the clock says `until` (usec):
# a hospital's 700 pieces in one go were a frame of 20 ms (D-227).
func _list(p: Dictionary, until: int) -> void:
	var lm := p.node as Node3D
	var st: SceneState = (p.scene as PackedScene).get_state()
	while int(p.next) < st.get_node_count():
		var i := int(p.next)
		p.next = i + 1
		var path := str(st.get_node_path(i)).trim_prefix("./")
		var n: Node = lm.get_node_or_null(path) if (p.want as Dictionary).has(path) else null
		if n:
			for k in st.get_node_property_count(i):
				var prop := str(st.get_node_property_name(i, k))
				if prop in PROPS or prop.begins_with("surface_material_override/"):
					p.list.append([n, prop, st.get_node_property_value(i, k)])
		if Time.get_ticks_usec() > until:
			return
	p.erase("scene")
	p.erase("want")
	p.next = 0
	p.state = FILLING


# Puts looks in or takes them out until the clock says `until` (usec).
func _some(p: Dictionary, until: int) -> void:
	var list: Variant = p.list
	var lm := p.node as Node3D
	while int(p.next) < list.size():
		if int(p.state) == FILLING:
			var e: Array = list[p.next]
			if is_instance_valid(e[0]):
				(e[0] as Node).set(e[1], e[2])
		else:
			var n := lm.get_node_or_null(str(list[p.next]))
			if n:
				if n is MeshInstance3D:
					(n as MeshInstance3D).mesh = null
				elif n is MultiMeshInstance3D:
					(n as MultiMeshInstance3D).multimesh = null
				(n as GeometryInstance3D).material_override = null
				(n as GeometryInstance3D).material_overlay = null
		p.next = int(p.next) + 1
		if Time.get_ticks_usec() > until:
			return
	p.list = []
	if int(p.state) == CLEARING:
		p.state = EMPTY
		return
	p.state = SHOWN
	lm.set_meta("looks_in", true)
	for c in lm.get_children():
		if c.has_method("looks_shown"):
			c.looks_shown()
