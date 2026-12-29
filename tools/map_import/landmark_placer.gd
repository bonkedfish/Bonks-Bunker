# LandmarkPlacer - D-214: puts one landmark where the game puts it (as LandmarkLoader) with the map cells' ground under it,
# for tools and tests. Depends on: SceneReader, MapProjection, CellGrid, data/map/{import_config,landmarks,pois}.json,
# the cell index.
extends RefCounted

const SceneReader := preload("res://tools/map_import/scene_reader.gd")
const FLOORS_DIR := "res://world/generated/landmark_floors"

var all := {}
var cells_dir := ""
var _heights := {}
var _proj: MapProjection
var _grid: CellGrid
var _cells := {}
var _host: Node3D


func _init(host: Node3D) -> void:
	_host = host
	var cfg: Dictionary = DataLoader.load_json("res://data/map/import_config.json")
	all = DataLoader.load_json("res://data/map/landmarks.json")
	all.merge(DataLoader.load_json("res://data/map/pois.json").get("pois", {}))
	cells_dir = str(cfg.cells_dir)
	_heights = DataLoader.load_json(cells_dir + "/index.json").get("landmarks", {})
	_proj = MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	_grid = CellGrid.from_config(cfg)


# Sorted keys that start with `only` and have a scene here.
func keys(only := "") -> Array:
	var out: Array = all.keys().filter(func(k: String) -> bool:
		return k.begins_with(only) and ResourceLoader.exists(str(all[k].get("scene", ""))))
	out.sort()
	return out


# The landmark in the tree. plain = without its scripts (tools); else as in the game when all its parts are there.
func place(key: String, plain := false) -> Node3D:
	var path := str(all[key].scene)
	var node: Node3D = null
	if not plain:
		node = (load(path) as PackedScene).instantiate() as Node3D
	if node == null:
		node = SceneReader.read(path)
	node.name = key
	node.position = _proj.to_world(float(all[key].lat), float(all[key].lon), float(_heights.get(key, 0.0)))
	node.rotation.y = deg_to_rad(float(all[key].get("rotation_deg", 0.0)))
	_host.add_child(node)
	return node


# The cells' children of this name.
func cell_nodes(nm: String) -> Array:
	return _cells.values().map(func(c: Node) -> Node: return c.get_node_or_null(nm)).filter(func(n: Node) -> bool: return n != null)


# The generated floors, as LandmarkLoader adds them.
func add_floors(node: Node3D, key: String) -> bool:
	var path := "%s/%s.scn" % [FLOORS_DIR, key]
	if not ResourceLoader.exists(path):
		return false
	node.add_child((ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate())
	return true


func cell_path(c: Vector2i) -> String:
	return "%s/cell_%d_%d.scn" % [cells_dir, c.x, c.y]


func cells_under(box: AABB) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var lo := _grid.cell_of(box.position)
	var hi := _grid.cell_of(box.end)
	for z in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			if ResourceLoader.exists(cell_path(Vector2i(x, z))):
				out.append(Vector2i(x, z))
	return out


# The ground (Terrain, Paving, Buildings) of every cell under the box; wait two physics frames afterwards.
# more: other children of the cells to keep ("Navigation", "ZombieSpawns").
func add_ground(box: AABB, more: Array = []) -> void:
	var lo := _grid.cell_of(box.position)
	var hi := _grid.cell_of(box.end)
	for k: Vector2i in _cells.keys():
		if k.x < lo.x or k.y < lo.y or k.x > hi.x or k.y > hi.y:
			_cells[k].free()
			_cells.erase(k)
	for z in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var path := "%s/cell_%d_%d.scn" % [cells_dir, x, z]
			if _cells.has(Vector2i(x, z)) or not ResourceLoader.exists(path):
				continue
			var ps := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
			if ps == null:
				continue
			var cell := ps.instantiate()
			for n in cell.get_children():
				if not str(n.name) in ["Terrain", "Paving", "Bridges", "Buildings"] and not str(n.name) in more:
					n.free()
			_host.add_child(cell)
			_cells[Vector2i(x, z)] = cell
