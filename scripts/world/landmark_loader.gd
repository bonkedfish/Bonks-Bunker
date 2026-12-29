# LandmarkLoader - places hand-built landmark scenes (Bonk's house, the bunker, UNK, the Archway ...) on the generated map from data/map/landmarks.json
# and pois.json (lat/lon + rotation), using the same MapProjection as the map importer so they line up with the real streets. Every peer has every
# landmark, with its key as node name, so node paths for containers / synchronizers / RPCs match. Height comes from the generated cell index
# (terrain under each landmark, D-039); 0 if there's no index. D-144: landmarks listed in data/art/interiors.json get an InteriorLook child.
# D-221: loaded in the background (nearest to the spawn first, build_ms per frame) while the start menu is already up; nobody hosts or joins before
# is_settled() (Main waits behind the loading screen), so an RPC never finds a landmark missing. Each comes from its shell file if there is one: all its
# nodes, but no meshes and textures; LandmarkLooks fills those in near the camera. Not `background` (tests, tools): all at once in _ready, as before.
# Group "landmark_loader". Depends on: DataLoader, MapProjection, InteriorLook, LightFiles, LandmarkLooks, data/map/{import_config, landmarks, pois, streaming}.json.
extends Node3D

signal settled

const CONFIG_PATH := "res://data/map/import_config.json"
const LANDMARKS_PATH := "res://data/map/landmarks.json"
const POIS_PATH := "res://data/map/pois.json"
const STREAMING_PATH := "res://data/map/streaming.json"
const FLOORS_DIR := "res://world/generated/landmark_floors"

var background := false  # set before _ready
var looks := LandmarkLooks.new()

var _cfg: Dictionary = {}
var _todo: Array = []     # [key, file, floors file or "", Transform3D, original scene], nearest first
var _reading: Array = []  # the same, being read
var _all := 0
var _held: Array[PackedScene] = []  # scenes that many landmarks share stay in memory while loading


func _ready() -> void:
	add_to_group("landmark_loader")
	var cfg := DataLoader.load_json(CONFIG_PATH)
	var landmarks := DataLoader.load_json(LANDMARKS_PATH)
	landmarks.merge(DataLoader.load_json(POIS_PATH).get("pois", {}))  # small generated POIs (D-056)
	_cfg = DataLoader.load_json(STREAMING_PATH)
	looks.name = "Looks"
	looks.setup(_cfg)
	add_child(looks, false, INTERNAL_MODE_BACK)
	if cfg.is_empty():
		return
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var index := DataLoader.load_json(str(_cfg.get("index_path", "")))
	var heights: Dictionary = index.get("landmarks", {})
	var hint: Array = index.get("spawn_hint", [0, 0, 0])
	var keys := landmarks.keys()
	keys.sort()
	for key: String in keys:
		var lm: Dictionary = landmarks[key]
		var path := str(lm.get("scene", ""))
		var shell := LightFiles.path_for(path, LightFiles.LANDMARKS)
		var floors := FLOORS_DIR + "/%s.scn" % key  # D-214 its drawn paths and floors made solid (tools/map_import/landmark_floors)
		_todo.append([key, shell if shell != "" else path, floors if ResourceLoader.exists(floors) else "",
			Transform3D(Basis(Vector3.UP, deg_to_rad(float(lm.get("rotation_deg", 0.0)))), proj.to_world(float(lm.lat), float(lm.lon), float(heights.get(key, 0.0)))), path])
	_all = _todo.size()
	if background:
		var from := Vector3(hint[0], 0, hint[2])
		_todo.sort_custom(func(a: Array, b: Array) -> bool: return (a[3] as Transform3D).origin.distance_squared_to(from) < (b[3] as Transform3D).origin.distance_squared_to(from))
	else:
		for item: Array in _todo:
			_place(item, load(item[1]) as PackedScene)
		_todo.clear()
		_done()


# Every landmark is in the tree.
func is_settled() -> bool:
	return _all > 0 and _todo.is_empty() and _reading.is_empty() or not background


# 0..1 for the loading screen.
func progress() -> float:
	return 1.0 if is_settled() else 1.0 - float(_todo.size() + _reading.size()) / maxi(_all, 1)


func _process(_delta: float) -> void:
	if not background or (_todo.is_empty() and _reading.is_empty()):
		set_process(false)
		return
	while _reading.size() < int(_cfg.get("read_at_once", 6.0)) and not _todo.is_empty():
		var next: Array = _todo.pop_front()
		for p: String in [next[1], next[2]]:
			if p != "":
				ResourceLoader.load_threaded_request(p, "PackedScene")
		_reading.append(next)
	var ms := float(_cfg.get("build_ms_wait" if get_tree().get_first_node_in_group("loading_screen") else "build_ms", 6.0))
	var t := Time.get_ticks_usec()
	for item: Array in _reading.duplicate():
		if ResourceLoader.load_threaded_get_status(item[1]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS \
				or (item[2] != "" and ResourceLoader.load_threaded_get_status(item[2]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
			continue
		_reading.erase(item)
		_place(item, _take(item[1]))
		if Time.get_ticks_usec() - t > ms * 1000.0:
			break
	if _todo.is_empty() and _reading.is_empty():
		_done()


# What a loading thread made of a file; two landmarks may share one (the disc golf courses), then the second finds it in memory.
func _take(path: String) -> PackedScene:
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
		var ps := ResourceLoader.load_threaded_get(path) as PackedScene
		_held.append(ps)
		return ps
	return load(path) as PackedScene if ResourceLoader.exists(path) else null


func _place(item: Array, scene: PackedScene) -> void:
	var key: String = item[0]
	if scene == null:
		push_error("LandmarkLoader: cannot load scene for '%s'" % key)
		return
	var node := scene.instantiate() as Node3D
	if node == null:
		push_error("LandmarkLoader: '%s' cannot be built (a file it uses is missing)" % key)
		return
	node.name = key
	node.transform = item[3]
	add_child(node)
	if item[2] != "":
		var floors := _take(item[2])
		if floors:
			node.add_child(floors.instantiate())
	looks.add(node, item[4])
	InteriorLook.adopt_probes(node)
	if InteriorLook.config().get("buildings", {}).has(key):
		node.add_child(InteriorLook.new())


func _done() -> void:
	_held.clear()
	if background:  # the same order on every peer, whatever came in first
		var names: Array = get_children().map(func(n: Node) -> String: return str(n.name))
		names.sort()
		for i in names.size():
			move_child(get_node(NodePath(names[i])), i)
	settled.emit()
