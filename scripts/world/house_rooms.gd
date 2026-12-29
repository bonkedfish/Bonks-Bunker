# HouseRooms - D-224: the insides of the open houses of one map cell (node "OpenHouses" in the cell, made by tools/map_import/houses/open_house.gd).
# Walls, floors, colliders, walk map and loot boxes are part of the cell and always there; what is only seen - rooms, furniture, the look of the
# containers - is read in the background when a camera comes near a house and freed when it is far. Until then its windows and doorway are drawn closed and
# dark ("Cover<i>"). Every PC for itself, nothing on the network. In light cells (host, far guests) nobody comes near: nothing is loaded.
# houses: [{file, box (AABB in the house's space), at (Transform3D of that space), loot (names in ../LootSpots),
#           rooms ([kind, AABB, daylight 0..1])}]
# Tuning: data/art/house_rooms.json. Depends on: DataLoader, InteriorLook (ranks and switches the light probes), LootContainer, PropStream.
extends Node3D

const DATA := "res://data/art/house_rooms.json"
const CHECK_S := 0.35

@export var houses: Array = []

static var _cfg: Dictionary = {}

var _live: Dictionary = {}     # index -> {node, probes, dressed}; null node = still being read
var _dress_next: Array = []    # containers waiting for their look, one a frame
var _in := 0.0
var _cam_was := Vector3.INF
var _night_was := -1.0


func _ready() -> void:
	if _cfg.is_empty():
		_cfg = DataLoader.load_json(DATA)
	_in = randf() * CHECK_S
	set_process(not houses.is_empty())


func _process(delta: float) -> void:
	if not _dress_next.is_empty():
		_dress(_dress_next.pop_back())
	_in -= delta
	if _in > 0.0:
		return
	_in = CHECK_S
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := cam.global_position
	var fast := _cam_was != Vector3.INF and _cam_was.distance_to(at) > 11.0 * CHECK_S   # nobody walks in from a motorcycle
	_cam_was = at
	for i in houses.size():
		var h: Dictionary = houses[i]
		var p: Vector3 = (h.at as Transform3D).affine_inverse() * at
		var box: AABB = h.box
		var d := p.distance_to(p.clamp(box.position, box.end))
		if _live.has(i):
			if d > float(_cfg.unload_m):
				_drop(i)
			elif _live[i].node == null:
				_poll(i)
		elif d < float(_cfg.load_m) and not fast:
			if ResourceLoader.load_threaded_request(str(h.file), "PackedScene") == OK:
				_live[i] = {"node": null, "probes": [], "dressed": []}
			else:
				h.erase("file")
				houses.remove_at(i)
				return
	if not _live.is_empty():
		_day()


func _poll(i: int) -> void:
	var file := str(houses[i].file)
	match ResourceLoader.load_threaded_get_status(file):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		ResourceLoader.THREAD_LOAD_LOADED:
			var node := (ResourceLoader.load_threaded_get(file) as PackedScene).instantiate() as Node3D
			node.transform = houses[i].at
			add_child(node)
			_live[i].node = node
			_cover(i, false)
			_lights(i, node)
			for n: String in houses[i].loot:
				_dress_next.append([i, n])
		_:
			push_warning("HouseRooms: cannot read %s" % file)
			_live[i].node = Node3D.new()   # stays as it looks from outside
			add_child(_live[i].node)


# The rooms get their own light instead of the sky's: dim by day, dark at night (only the nearest few in the world are on, InteriorLook).
func _lights(i: int, node: Node3D) -> void:
	if not bool(Graphics.setting("interior_probes", true)):
		return
	for r: Array in houses[i].rooms:
		var b := (r[1] as AABB).grow(0.09)
		var rp := ReflectionProbe.new()
		rp.name = "Indoor_%d" % _live[i].probes.size()
		rp.interior = true
		rp.update_mode = ReflectionProbe.UPDATE_ONCE
		rp.cull_mask = 0          # nothing to mirror: only its ambient light is wanted, and it costs nothing to make
		rp.intensity = 0.0
		rp.size = b.size
		rp.position = b.get_center()
		rp.ambient_mode = ReflectionProbe.AMBIENT_COLOR
		rp.blend_distance = 0.05
		rp.set_meta("day", lerpf(float(_cfg.light.dark), 1.0, float(r[2])))
		node.add_child(rp)
		_live[i].probes.append(rp)
	InteriorLook.adopt_probes(node)
	_night_was = -1.0


func _day() -> void:
	var dn := get_tree().get_first_node_in_group("daynight")
	var night := float(dn.night()) if dn else 0.0
	if absf(night - _night_was) < 0.02:
		return
	_night_was = night
	var d: Array = _cfg.light.day
	var k: Array = _cfg.light.night
	for i: int in _live:
		for rp: ReflectionProbe in _live[i].probes:
			rp.ambient_color = (Color(d[0], d[1], d[2]) * float(rp.get_meta("day"))).lerp(Color(k[0], k[1], k[2]), night)


# The loot box itself belongs to the cell; here it gets its look (doors that open, LootContainer).
func _dress(item: Array) -> void:
	if not _live.has(item[0]) or _live[item[0]].node == null:
		return
	var box := get_parent().get_node_or_null("LootSpots/" + str(item[1])) if get_parent() else null
	if box == null or not box.is_inside_tree() or box.has_node("Mesh"):
		return
	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	mesh.visibility_range_end = 40.0
	box.add_child(mesh)
	box.dress(mesh)
	_live[item[0]].dressed.append(mesh)


func _cover(i: int, on: bool) -> void:
	var c := get_node_or_null("Cover%d" % i) as Node3D
	if c:
		c.visible = on


func _drop(i: int) -> void:
	var l: Dictionary = _live[i]
	if l.node == null:
		if ResourceLoader.load_threaded_get_status(str(houses[i].file)) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return   # cannot be called back: next time
		ResourceLoader.load_threaded_get(str(houses[i].file))
	else:
		l.node.queue_free()
	for m: Variant in l.dressed:
		if is_instance_valid(m):
			(m as Node).get_parent().undress()
			(m as Node).queue_free()
	_live.erase(i)
	_cover(i, true)


# For tests: how many houses have their inside in the world.
func live_count() -> int:
	return _live.values().filter(func(l: Dictionary) -> bool: return l.node != null).size()
