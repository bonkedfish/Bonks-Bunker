# BuildCells — map import pipeline, step 3 (run this scene directly; no internet needed) (D-039).
# AFTER this: run tools/map_import/share_cell_meshes.tscn (D-213), or every cell carries its own copy of each plant and prop.
# Reads data/map/import_config.json, the OSM JSON from fetch_osm, the elevation GeoTIFF from
# fetch_elevation and data/map/landmarks.json (+ the generated POIs in data/map/pois.json), and writes into cells_dir:
#   cell_<x>_<z>.scn      full detail: Terrain (heightfield mesh + trimesh collider, landmark ground holes cut),
#                         Buildings (OSM footprints, plus Microsoft footprints from fetch_buildings wherever OSM has
#                         nothing (D-040), extruded from the lowest ground corner; one wall mesh per look + one
#                         roof mesh + one collider; looks, gable roofs and windows from BuildingLooks (D-041)),
#                         Street_<surface> meshes (draped strips; solid through the body "Paving", D-214: roads by OSM surface, lane lines,
#                         curbs + sidewalks generated along street kinds, from StreetLooks (D-043)),
#                         textured ground and shingled pitched roofs, Vegetation (street/yard trees, bushes,
#                         stumps, fallen trunks, grass clumps from VegetationBuilder, D-043), Clutter (power poles,
#                         lamps, hydrants, cars, trash, barriers, fences, debris; a second VegetationBuilder on
#                         data/art/clutter.json, D-044), Boundary walls on the map edge,
#                         ZombieSpawns markers on drivable roads, LootSpots (D-056: invisible searchable boxes on
#                         curb cars, trash cans, porch packages, yard barrels/boxes; no sync node), Navigation (navmesh baked here, tile-aligned),
#                         Water (lakes/ponds/rivers from WaterBuilder, D-047: terrain carved under them, the carved
#                         bed's collider on its own layer 16 so the navmesh skips it, surface collider layer 32),
#                         plus landmark plantings from each landmark's "plants_file" (vegetation.json plants with
#                         "ground_cover" - fallen leaves, D-129 - lie on the ground and may go inside no_plant_rects; "plants_free": all may, D-219),
#                         and Paint_<layer> meshes
#                         (golf greens, fairways, bunkers, cart paths...) from each landmark's "ground_paint" (D-080)
#   cell_<x>_<z>_far.scn  low-detail shell: coarse terrain + building blocks, ONE mesh, vertex colours, no shadows
#   index.json            grid, cell files, landmark heights and the player spawn hint for the streamer
#   materials/*.tres      shared materials so every cell references the same ones
# Landmarks are hand-built separate data: they're instanced here only so the navmesh walks around/into them,
# and their terrain_pad flattens the ground under their lot. Re-running regenerates everything from source.
# Batches (D-048): cells are built build_batch_rows rows at a time, each batch with one extra "context" row above
# and below (built, never saved) so navmesh tile borders, tree/building clearances and roads match across batch
# seams; per-batch state is reset and the batch is freed after saving, so memory stays flat on big maps.
# Depends on: DataLoader, MapProjection, HeightField, TiffReader, CellGrid, BuildingLooks, FootprintShape, StreetLooks,
# VegetationBuilder, TreeMesh, CarPlanter (D-225: the cars), WaterBuilder, StreetSigns (street name signs at every intersection, D-070),
# GroundPaint (D-080), DecayBuilder (D-138: ivy, litter, crash pile-ups, lawn cars from data/art/decay.json; rust on
# clutter props and boarded front doors through VegetationBuilder.rust / HouseDetails.boarded_doors), DecalBuilder
# (D-141 tire / oil / scorch decals from data/art/decals.json; the ground's distance-to-paving vertex colour, _edge_dist),
# StreetFurniture (D-147 mailboxes, stop signs, benches, meters, news boxes, power lines from data/art/street_furniture.json),
# SolidGround (D-214: roads, curbs, sidewalks and paint made solid as drawn; the last step before a cell is saved),
# PorchSteps (D-214: ramps over the houses' front steps),
# YardBuilder (D-149 fences, yard things, laundry lines from data/art/yards.json), AccurateBuildings (D-196 LiDAR-measured
# buildings + trees for the sites in data/map/accurate_sites.json: they replace the generic footprint there).
extends Node

signal roads_done  # D-221 roads_only: every cell is written

const CONFIG_PATH := "res://data/map/import_config.json"
const LANDMARKS_PATH := "res://data/map/landmarks.json"
const POIS_PATH := "res://data/map/pois.json"
const LOOT_SCRIPT := preload("res://scripts/inventory/loot_container.gd")
const GroundPaint := preload("res://tools/map_import/ground_paint.gd")
const OwnRoads := preload("res://tools/map_import/own_roads.gd")
const GroundTris := preload("res://tools/map_import/ground_tris.gd")
const SolidGround := preload("res://tools/map_import/solid_ground.gd")
const PorchSteps := preload("res://tools/map_import/porch_steps.gd")
const HouseFacade := preload("res://tools/map_import/house_facade.gd")
const RoadNet := preload("res://tools/map_import/road_net.gd")
const RoadGrade := preload("res://tools/map_import/road_grade.gd")
const BridgeDecks := preload("res://tools/map_import/bridge_decks.gd")
const ViaductPlan := preload("res://tools/map_import/viaduct_plan.gd")  # D-227
const BridgeKit := preload("res://tools/map_import/bridge_kit.gd")  # D-227
const RoadRelay := preload("res://tools/map_import/road_relay.gd")
const NavFaces := preload("res://tools/map_import/nav_faces.gd")
const CarReskin := preload("res://tools/map_import/car_reskin.gd")
const CarPlanter := preload("res://tools/map_import/car_planter.gd")
const RoadLines := preload("res://tools/map_import/road_lines.gd")
const MainStreet := preload("res://tools/map_import/main_street.gd")  # D-227 the brick streets of downtown
const CAR_LENGTH := 4.8  # room a car takes in a jam
const HouseSwap := preload("res://tools/map_import/houses/house_swap.gd")
const ParkingLots := preload("res://tools/map_import/parking/parking_lots.gd")  # D-227 N
const CarPads := preload("res://tools/map_import/parking/car_pads.gd")  # D-227 N
const Driveways := preload("res://tools/map_import/houses/driveways.gd")  # D-224
const OpenHouse := preload("res://tools/map_import/houses/open_house.gd")  # D-224
const HouseMaker := preload("res://tools/map_import/houses/house_maker.gd")
const RailLine := preload("res://tools/map_import/rail_line.gd")  # D-227
const RailBuilder := preload("res://tools/map_import/rail_builder.gd")  # D-227
const ROAD_WIDTHS := {
	"motorway": 14.0, "trunk": 12.0, "primary": 12.0, "secondary": 10.0, "tertiary": 9.0,
	"residential": 7.5, "unclassified": 7.0, "living_street": 6.0, "service": 4.5, "track": 3.0,
	"footway": 1.8, "path": 1.5, "cycleway": 2.0, "pedestrian": 3.0,
}
const DRIVABLE := ["motorway", "trunk", "primary", "secondary", "tertiary", "residential",
	"unclassified", "living_street", "service"]
const BUILDING_HEIGHTS := {"house": 5.0, "garage": 3.0, "shed": 2.5, "school": 8.0, "commercial": 7.0,
	"retail": 6.0, "apartments": 10.0, "static_caravan": 3.2, "university": 12.0, "dormitory": 12.0,
	"church": 10.0, "industrial": 8.0, "warehouse": 8.0}
const DEFAULT_BUILDING_HEIGHT := 5.0
const ROAD_STEP := 4.0
const ROAD_LIFT := 0.06
const SPAWN_SPACING := 30.0
const SPAWN_EDGE_MARGIN := 10.0
const BOUNDARY_HEIGHT := 12.0
const NAV_BORDER := 2.0
const COLOR_GROUND := Color(0.42, 0.4, 0.3)
const COLOR_FAR_TREE := Color(0.36, 0.37, 0.24)
const COLOR_FAR_TREE_BARE := Color(0.3, 0.27, 0.22)
const DEDUPE_GRID := 32.0
const STREET_GRID := 32.0
const BED_LAYER := 16

# D-129: rows to rebuild (inclusive), set by tools/map_import/rebuild_rows.gd before this node enters the tree; the
# other cells stay as they are on disk (their entries are kept in index.json). (-1, -1) = the whole map.
static var only_rows := Vector2i(-1, -1)
static var only_cols := Vector2i(-1, -1)  # and columns (with one context column each side), same convention
# D-133: set by tools/map_import/fix_road_clutter.gd - instead of building, open the saved cells and take out every
# clutter prop (not cars) standing on a carriageway, with its collider and loot spot. index.json is left alone.
static var clutter_only := false
# D-134: set by tools/map_import/fix_road_ground.gd - open the saved cells and swap only the Terrain mesh for one sunk
# under roads and sidewalks (streets.json "terrain_sink"); the collider, roads and everything else stay as saved.
static var terrain_only := false
# D-218 H: set by tools/map_import/preview_cells.gd - config values used instead of the file's (another cells_dir, one-row
# batches), so a few cells can be built beside the real map without touching it.
static var cfg_override := {}
# D-224: set by tools/map_import/rebuild_houses.gd - builds only the houses and shops and puts them into the saved cells through
# houses/house_swap.gd (walls, roofs, colliders, walk map, loot); ground, roads, plants and props stay as saved.
static var houses_only := false
# D-221: set by tools/map_import/relay_roads.gd - builds only the roads and the ground on the levelled bed (road_grade.gd)
# and puts them into the saved cells through road_relay.gd, which moves what stands on them along.
static var roads_only := false

var _cfg: Dictionary
var _proj: MapProjection
var _field: HeightField
var _grid: CellGrid
var _mats: Dictionary = {}
var _looks: BuildingLooks
var _details: HouseDetails  # D-118 frames, doors, porches, chimneys, abandonment
var _car_planter: RefCounted  # D-225
var _decay: DecayBuilder  # D-138 ivy, litter, pile-ups, lawn cars (+ rust and boarded doors through the others)
var _decals: DecalBuilder  # D-141 tire marks, oil stains, scorch marks
var _furniture: StreetFurniture  # D-147 mailboxes, stop signs, benches, meters, news boxes, power lines
var _yards: YardBuilder  # D-149 fences, yard things, laundry lines
var _stories: StoryBuilder  # D-150 abandoned-story scenes
var _phys: PhysSpotBuilder  # D-153 physics prop start spots
var _wall_art: WallArtBuilder  # D-158 graffiti, ads, murals, rust decals
var _skyline: SkylineBuilder  # D-159 steeples, water towers, silos, radio masts
var _nature: GroundNature  # D-160 twigs, rocks, litter, crop fields, pivots, tractors
var _pole_tops: Array = []  # D-147 [way index, Vector3 wire point] of every power pole planted this batch, in order
var _streets: StreetLooks
var _bricks := MainStreet.new()  # D-227
var _veg: VegetationBuilder
var _accurate: AccurateBuildings  # D-196
var _clutter: VegetationBuilder
var _signs: StreetSigns
var _crossings: Array = []  # every signed intersection on the map (StreetSigns.find)
var _water: WaterBuilder
var _paint: GroundPaint  # landmark ground paint (D-080)
var _landmarks: Dictionary = {}
var _far_holes: Array[Rect2] = []  # D-224 C
var _craters: Array[CraterShape] = []  # D-224 C: plants near them are gone
var _no_plant: Array[Rect2] = []  # landmark "no_plant_rects" in map coords
var _roughs: Array = []  # landmark "rough_trees" (D-098): [spec, map pos, rot, paint shapes [[poly map, Rect2, pad]]]
var _corners: Array = []  # [point, way direction, way index, half width] where a street meets a crossing street
var _ways: Array = []  # every highway way kept by _build_roads (for street trees)
var _clear_hash: Dictionary = {}  # Vector2i (STREET_GRID cell) -> Array of [a, b, reach]: roads + sidewalks to keep clear
var _drive_hash: Dictionary = {}  # D-133: the same for carriageways only (drivable ways, kerb included)
var _houses: Array = []  # [outline, centre, class] of every generated building
var _bld_hash: Dictionary = {}  # Vector2i (STREET_GRID cell) -> Array of indices into _houses
var _street_hash: Dictionary = {}  # Vector2i (STREET_GRID cell) -> Array of [way index, a, b, half width, direction]
var _bridge_hash := {}    # D-222 the same for ways with a deck
var _cells: Dictionary = {}  # Vector2i -> { root, terrain_faces, walls {look: SurfaceTool}, roof_st, pitched_st, b_faces, b_count, streets {surface: SurfaceTool}, spawns, far_st }
var _osm_polys: Array = []  # [PackedVector2Array poly, Vector2 centre] of every OSM building, for de-duplication
var _osm_hash: Dictionary = {}  # Vector2i (DEDUPE_GRID cell) -> Array of indices into _osm_polys
var _swap := HouseSwap.new()  # D-224
var _lots := ParkingLots.new()  # D-227 N
var _place_lots: Array = []  # D-227 N
var _maker: HouseMaker  # D-224
var _far_photo := {}  # D-218 look id -> its photo's mean colour
var _decks: BridgeDecks           # D-221, null = none
var _rail_line: RailLine          # D-227 the tracks: heights, what must stay clear of them
var _rails: RailBuilder           # D-227 bed, ties, rails, crossings, signals; null in runs that build only houses or roads
var _plan: ViaductPlan            # D-227 the designed overpasses, null = none (tests: natural roads)
var _corner_memo := {}            # Vector2 -> [normal, colour, sink] of a ground corner
var _deck: Variant = null         # the deck _strip lays on just now, null = the ground
var _relay := RoadRelay.new()  # D-221
var _on_road_osm := 0  # footprints dropped for standing in the street (D-111)
var _on_road_ms := 0


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	_cfg = DataLoader.load_json(CONFIG_PATH)
	_cfg.merge(cfg_override, true)
	var landmarks := DataLoader.load_json(LANDMARKS_PATH)
	landmarks.merge(DataLoader.load_json(POIS_PATH).get("pois", {}))  # small generated POIs (D-056)
	for k: String in _cfg.get("skip_landmarks", []):  # tests: the map without a landmark
		landmarks.erase(k)
	_landmarks = landmarks
	var src := DataLoader.load_json(str(_cfg.get("source_path", "")))
	if _cfg.is_empty() or src.is_empty():
		_finish("CELLS: missing config or OSM source - run tools/map_import/fetch_osm.tscn first")
		return
	_proj = MapProjection.new(float(_cfg.center_lat), float(_cfg.center_lon))
	if not _load_heights():
		return
	_grid = CellGrid.from_config(_cfg)
	_rail_line = RailLine.new(func(x: float, z: float) -> float: return _field.raw(x, z) - _field.datum, _proj, _grid.area_rect())  # D-227
	for b: Dictionary in _rail_line.cfg.bridges:
		_field.add_pad(Rect2(b.dig[0], b.dig[1], b.dig[2] - b.dig[0], b.dig[3] - b.dig[1]), float(b.dig_y), float(b.dig_blend_m))
	ViaductPlan.retag(src)  # D-227
	_looks = BuildingLooks.new()
	if _looks.error != "":
		_finish("CELLS: " + _looks.error)
		return
	_details = HouseDetails.new(_looks.data)
	_details.near_street = _nearest_street  # D-218 which sides of a shop face a street
	_maker = HouseMaker.new(_looks)
	_maker.details = _details
	_accurate = AccurateBuildings.new()
	print("CELLS: %d LiDAR-measured buildings, %d measured trees (D-196)" % [_accurate.buildings.size(), _accurate.trees.size()])
	_decay = DecayBuilder.new()
	if _decay.error != "":
		_finish("CELLS: " + _decay.error)
		return
	_details.boarded_doors = _decay.data.boarded_doors
	_decals = DecalBuilder.new()
	if _decals.error != "":
		_finish("CELLS: " + _decals.error)
		return
	_furniture = StreetFurniture.new()
	if _furniture.error != "":
		_finish("CELLS: " + _furniture.error)
		return
	_yards = YardBuilder.new()
	if _yards.error != "":
		_finish("CELLS: " + _yards.error)
		return
	_stories = StoryBuilder.new()
	if _stories.error != "":
		_finish("CELLS: " + _stories.error)
		return
	_phys = PhysSpotBuilder.new()
	if _phys.error != "":
		_finish("CELLS: " + _phys.error)
		return
	_wall_art = WallArtBuilder.new()
	if _wall_art.error != "":
		_finish("CELLS: " + _wall_art.error)
		return
	_skyline = SkylineBuilder.new()
	if _skyline.error != "":
		_finish("CELLS: " + _skyline.error)
		return
	_nature = GroundNature.new()
	if _nature.error != "":
		_finish("CELLS: " + _nature.error)
		return
	if _lots.error != "":
		_finish("CELLS: " + _lots.error)
		return
	_streets = StreetLooks.new()
	if _streets.error != "":
		_finish("CELLS: " + _streets.error)
		return
	if houses_only or roads_only:  # D-218 the saved cells have their props already; the details only need to know that these two exist
		_details.kind_variants = {"door_ajar": 1, "hanging_sign": 1}
		_make_materials()
	else:
		_make_props()
		if _clutter.error != "" or _veg.error != "":
			_finish("CELLS: " + _veg.error + _clutter.error)
			return
	_signs = StreetSigns.new(str(_cfg.cells_dir) + "/materials")
	if not houses_only and not roads_only:
		_paint = GroundPaint.new(str(_cfg.cells_dir) + "/materials")
		_crossings = _signs.find(src, _proj)
	print("CELLS: %d street sign intersections" % _crossings.size())

	# Landmarks: replaced OSM buildings, exclusion circles, ground holes, flat pads, placed instances.
	var skip_ways := {}
	var skip_roads := {}
	var exclusions: Array = []
	var holes: Array[Rect2] = []
	var keys := landmarks.keys()
	keys.sort()
	for key: String in keys:  # D-226 "lot_pads": car parks go first, so that no neighbour's car park tilts a building; they need the entry's own "terrain_y"
		for r: Array in landmarks[key].get("lot_pads", []):
			_field.add_pad(_landmark_rect(r, _proj.to_local(float(landmarks[key].lat), float(landmarks[key].lon)), deg_to_rad(float(landmarks[key].get("rotation_deg", 0.0)))), float(landmarks[key].terrain_y), float(landmarks[key].get("terrain_pad_blend_m", 10.0)))
	for key: String in keys:
		var lm: Dictionary = landmarks[key]
		var pos := _proj.to_local(float(lm.lat), float(lm.lon))
		var rot := deg_to_rad(float(lm.get("rotation_deg", 0.0)))
		for id in lm.get("replaces_osm_ways", []):
			skip_ways[int(id)] = true
		for id in lm.get("replaces_roads", []):
			skip_roads[int(id)] = true
		if lm.has("exclusion_radius_m"):
			exclusions.append([pos, float(lm.exclusion_radius_m)])
		for ex: Array in lm.get("exclusions", []):  # extra circles [local x, local z, radius] for long buildings
			exclusions.append([pos + Vector2(ex[0], ex[1]).rotated(-rot), float(ex[2])])
		for r in lm.get("no_plant_rects", []):  # building footprints: no trees, grass, clutter or fences inside
			_no_plant.append(_landmark_rect(r, pos, rot))
		for h in lm.get("ground_holes", []):
			holes.append(_landmark_rect(h, pos, rot))
			if lm.has("far_holes"):  # D-224 C the crater owns whole squares of the far terrain as well
				_far_holes.append(holes[-1])
				_no_plant.append(holes[-1])
		if lm.has("crater"):
			_craters.append(CraterShape.new(DataLoader.load_json(str(lm.crater))))
		var pads: Array = lm.get("terrain_pads", []).duplicate()  # several pads for a lot that isn't one rectangle; a fifth number = its own height (D-227)
		if lm.has("terrain_pad"):
			pads.push_front(lm.terrain_pad)
		for r: Array in pads:
			_field.add_pad(_landmark_rect(r, pos, rot), float(r[4]) if r.size() > 4 else float(lm.terrain_y) if lm.has("terrain_y") else _field.sample(pos.x, pos.y), float(lm.get("terrain_pad_blend_m", 10.0)))
		if lm.has("ground_paint") and not houses_only and not roads_only:
			_paint.add(DataLoader.load_json(str(lm.ground_paint)), key, pos, rot)
		if lm.has("rough_trees"):
			_roughs.append([lm.rough_trees, pos, rot, _paint_shapes(DataLoader.load_json(str(lm.get("ground_paint", ""))), pos, rot,
				float(lm.rough_trees.keep_off_m))])
	if not skip_roads.is_empty():  # D-226 the drop-off loop is part of the hotel
		src.elements = (src.elements as Array).filter(func(e: Dictionary) -> bool: return not (skip_roads.has(int(e.id)) and (e.get("tags", {}) as Dictionary).has("highway")))
	OwnRoads.add(src, landmarks, _proj)  # D-227
	var road_halves := {}
	for k: String in DRIVABLE:
		road_halves[k] = float(ROAD_WIDTHS[k]) * 0.5
	print("CELLS: heights and landmarks ready, %.0f s" % [(Time.get_ticks_msec() - t0) / 1000.0])
	if not bool(_cfg.get("natural_roads", false)):  # D-227 banks and cuts of the overpasses, for houses too
		_plan = ViaductPlan.new(RoadNet.read(src, _proj), _field)
		_field.works = _plan
	if not houses_only:  # houses stand on the height field, which the water does not change
		_water = WaterBuilder.new(src, _proj, _field, road_halves, _part().grow(300.0))
		if not roads_only:
			ResourceSaver.save(_water.material, str(_cfg.cells_dir) + "/materials/water.tres", ResourceSaver.FLAG_CHANGE_PATH)
		print("CELLS: %d water bodies carved" % _water.bodies)
	var landmark_y := {}
	var world := Node3D.new()
	world.name = "BuildWorld"
	add_child(world)
	for key: String in keys:
		var lm: Dictionary = landmarks[key]
		var pos := _proj.to_local(float(lm.lat), float(lm.lon))
		landmark_y[key] = snappedf(float(lm.stand_y) if lm.has("stand_y") else _field.sample(pos.x, pos.y), 0.001)  # D-227 "stand_y": things on a street, whose bed isn't known yet here
		if houses_only or roads_only:
			continue
		var scene := load(str(lm.scene)) as PackedScene
		if scene:
			var node := scene.instantiate() as Node3D
			node.position = Vector3(pos.x, landmark_y[key], pos.y)
			node.rotation.y = deg_to_rad(float(lm.get("rotation_deg", 0.0)))
			world.add_child(node)

	if not houses_only and not clutter_only and not terrain_only:  # D-221, after the landmarks: they keep their heights
		var walks: Dictionary = _streets.data.sidewalk
		if not bool(_cfg.get("natural_roads", false)):  # tests: the roads as they were before D-221
			var ways := RoadNet.read(src, _proj)
			var walk_m := float(walks.parkway_m) + float(walks.width_m)
			_decks = BridgeDecks.new(ways, _field.sample, _streets.data.bridges, ROAD_STEP, _streets.data.sidewalk_kinds, walk_m, _plan, RoadNet.foot_bridges(src, _proj))
			_field.grade = RoadGrade.new(ways + _lots.bed(), _field.sample, _streets.data.grade, _streets.data.sidewalk_kinds, walk_m, _part(), _decks)
			_decks.fit_ends(_field.grade)
			_relay.set_decks(_decks, ways)
			_relay.on_road = _on_carriageway
			_rail_line.set_roads(ways, _streets.data.sidewalk_kinds, walk_m)  # D-227
			_field.rails = _rail_line
			if not roads_only:
				_rails = RailBuilder.new(_rail_line, self)
			print("CELLS: %d bridge decks" % _decks.all.size())
		_relay.before = _field
		print("CELLS: road bed ready, %.0f s" % [(Time.get_ticks_msec() - t0) / 1000.0])
	var out_dir := str(_cfg.cells_dir)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var index := {"version": 2, "cell_size": _grid.cell_size, "cells_x": _grid.cells_x, "cells_z": _grid.cells_z,
		"origin": [_grid.origin.x, _grid.origin.y], "datum_elevation_m": snappedf(_field.datum, 0.01),
		"landmarks": landmark_y, "cells": {}}
	if only_rows.x >= 0 and FileAccess.file_exists(out_dir + "/index.json"):
		index.cells = DataLoader.load_json(out_dir + "/index.json").get("cells", {})
	var errors := 0
	var totals := {"buildings": 0, "plants": 0, "props": 0, "spawns": 0, "nav": 0, "ways": 0, "loot": 0}
	var rows := maxi(1, int(_cfg.get("build_batch_rows", 3.0)))
	for row0 in range(0, _grid.cells_z, rows):
		var row1 := mini(row0 + rows, _grid.cells_z)
		if only_rows.x >= 0 and (row1 - 1 < only_rows.x or row0 > only_rows.y):
			continue
		_reset_batch()
		var batch: Array[Vector2i] = []
		for z in range(maxi(row0 - 1, 0), mini(row1 + 1, _grid.cells_z)):
			for x in _grid.cells_x:
				if only_cols.x >= 0 and (x < only_cols.x - 1 or x > only_cols.y + 1):
					continue
				var c := Vector2i(x, z)
				_cells[c] = _new_cell(c)
				if z >= row0 and z < row1 and (only_cols.x < 0 or (x >= only_cols.x and x <= only_cols.y)):
					batch.append(c)
				else:
					_cells[c].context = true  # D-157 built but not saved: no house examples from here
		print("CELLS: rows %d-%d of %d (%d cells + %d context), %.0f s so far" % [row0, row1 - 1, _grid.cells_z,
			batch.size(), _cells.size() - batch.size(), (Time.get_ticks_msec() - t0) / 1000.0])
		var files: Array = batch.map(func(c: Vector2i) -> String: return "%s/cell_%s.scn" % [out_dir, _grid.key(c)])
		if roads_only and _relay.all_done(files):
			for c: Vector2i in _cells:  # started again: these rows were finished last time
				(_cells[c].root as Node).free()
				(_cells[c].far_root as Node).free()
				(_cells[c].spawns as Node).free()
			_cells.clear()
			continue
		totals.ways = maxi(totals.ways, _build_roads(src))  # before the buildings: they check they are not on one
		for c: Vector2i in (batch if roads_only else _cells.keys()):
			if clutter_only or terrain_only or houses_only:
				break  # D-133 / D-134: only the roads are needed here
			_build_terrain(c, holes)  # after the roads: the ground mesh sinks under them (D-134)
			if not roads_only:
				_build_far_terrain(c)
				if _rails:
					_rails.far(_cells[c].far_st, _grid.rect_of(c))
				_lots.far(self, c)  # D-227 N
		if terrain_only:
			for c: Vector2i in batch:
				_build_terrain(c, holes)
				totals.props += _fix_road_ground(c, "%s/cell_%s.scn" % [out_dir, _grid.key(c)])
			for c: Vector2i in _cells:
				(_cells[c].root as Node).free()
				(_cells[c].far_root as Node).free()
			_cells.clear()
			continue
		if roads_only:  # D-221
			for c: Vector2i in batch:
				var cell: Dictionary = _cells[c]
				_relay.cell(cell, _grid.rect_of(c), "%s/cell_%s.scn" % [out_dir, _grid.key(c)], _mats)
			for c: Vector2i in _cells:
				(_cells[c].root as Node).free()
				(_cells[c].far_root as Node).free()
				(_cells[c].spawns as Node).free()
			_relay.note_done(files)
			_relay.progress("working: rows up to %d of %d, %.0f s, %s" % [row1 - 1, _grid.cells_z, (Time.get_ticks_msec() - t0) / 1000.0, _relay.n])
			if _field.grade:
				_field.grade.forget()
			_cells.clear()
			continue
		if clutter_only:
			for c: Vector2i in batch:
				totals.props += _fix_road_clutter("%s/cell_%s.scn" % [out_dir, _grid.key(c)])
			for c: Vector2i in _cells:
				(_cells[c].root as Node).free()
				(_cells[c].far_root as Node).free()
			_cells.clear()
			continue
		_build_buildings(src, skip_ways, exclusions)
		_build_ms_buildings(exclusions)
		_build_accurate()  # D-196
		if not houses_only:  # D-224 what belongs to houses and shops is kept apart, so that rebuild_houses.tscn can change it later
			for c: Vector2i in _cells:
				var cell: Dictionary = _cells[c]
				cell.house_faces = cell.b_faces
				cell.b_faces = PackedVector3Array()
				cell.flat_st = cell.roof_st
				cell.roof_st = SurfaceTool.new()
				cell.roof_st.begin(Mesh.PRIMITIVE_TRIANGLES)
				(cell.far_root as Node).set_meta(HouseSwap.META, HouseSwap.version)
				(cell.root as Node).set_meta("house_spots", HouseSwap._spots(cell.root).duplicate(true))
		if houses_only:  # D-218
			for c: Vector2i in batch:
				_cells[c].trim_mat = _mats.trim
				_cells[c].drive_mat = _mats.street_concrete
				_swap.cell(_cells[c], _grid.key(c), out_dir, _building_meshes(_cells[c]))
				_swap.far(_cells[c], _grid.key(c), out_dir)
			for c: Vector2i in _cells:
				(_cells[c].root as Node).free()
				(_cells[c].far_root as Node).free()
			_cells.clear()
			continue
		totals.props += _skyline.place(self, src, skip_ways, exclusions)  # D-159
		if _rails:  # D-227
			_rails.plan_batch()
		_build_spawns(src)
		_build_vegetation()
		if _rails:
			totals.plants += _rails.weeds()
			totals.props += _rails.fences()
		_build_clutter()
		totals.props += _decay.place(self)  # D-138, after the clutter (litter goes round its trash cans)
		totals.props += _nature.place(self)  # D-160, after the trees (leaves under them) and buildings (rural cells)
		_decals.place(self)  # D-141
		totals.props += _lots.furnish(self)  # D-227 N
		totals.props += _furniture.place(self)  # D-147
		_furniture.lines(self)
		totals.props += _yards.place(self)  # D-149
		totals.props += _stories.place(self)  # D-150
		totals.props += _phys.place(self)  # D-153
		totals.props += _wall_art.place(self)  # D-158
		_place_signs()
		for c: Vector2i in _cells:
			_finish_cell(c, world)
		totals.nav += _bake_navigation(world, batch)
		for c: Vector2i in batch:  # D-224 houses to walk into: a baked map does not get through a real door
			OpenHouse.walk(_cells[c].root, _cells[c].solids, _cells[c].open_houses)
			for o: Dictionary in _cells[c].open_houses:
				o.rooms.shell(o.file, o.file.get_base_dir())
		_make_solid(batch)
		for c: Vector2i in batch:  # D-224
			Driveways.lay(_cells[c].root, _cells[c].solids, _mats.street_concrete)
			CarPads.lay(_cells[c].root, _mats.street_gravel, _cells[c].solids)  # D-227 N
		for c: Vector2i in batch:
			var cell: Dictionary = _cells[c]
			totals.buildings += int(cell.b_count)
			totals.plants += cell.veg.size()
			totals.props += cell.clutter.size()
			totals.spawns += int(cell.spawn_count)
			totals.loot += cell.loot.size()
			var near_path := "%s/cell_%s.scn" % [out_dir, _grid.key(c)]
			var far_path := "%s/cell_%s_far.scn" % [out_dir, _grid.key(c)]
			errors += _save_scene(cell.root, near_path)
			HouseSwap.forget(near_path)  # D-227
			errors += _save_scene(cell.far_root, far_path)
			index.cells[_grid.key(c)] = {"near": near_path, "far": far_path, "buildings": cell.b_count, "spawns": cell.spawn_count}
		for c: Vector2i in _cells:
			var cell: Dictionary = _cells[c]
			cell.root.free()
			cell.far_root.free()
		_cells.clear()
	if roads_only:  # D-221 index.json stays as it is
		_relay.finish((Time.get_ticks_msec() - t0) / 1000.0)
		roads_done.emit()
		return
	if houses_only:  # index.json stays as it is
		print("CELLS: house details (context rows counted again) %s" % _details.counts)
		_finish(_swap.finish((Time.get_ticks_msec() - t0) / 1000.0, _details.examples))
		return
	if terrain_only:
		var tmsg := "CELLS: road ground fix - %d cells re-meshed in %.0f s" % [totals.props, (Time.get_ticks_msec() - t0) / 1000.0]
		var tf := FileAccess.open("res://tests/_look/fix_road_ground.txt", FileAccess.WRITE)
		tf.store_string(tmsg)
		tf.close()
		_finish(tmsg)
		return
	if clutter_only:
		var msg := "CELLS: road clutter fix - %d props taken off carriageways in %.0f s" % [totals.props,
			(Time.get_ticks_msec() - t0) / 1000.0]
		var lf := FileAccess.open("res://tests/_look/fix_road_clutter.txt", FileAccess.WRITE)
		lf.store_string(msg)
		lf.close()
		_finish(msg)
		return
	var spawn_lm: Dictionary = landmarks.get("bonk_bunker", {})
	if not spawn_lm.is_empty():
		var p := _proj.to_local(float(spawn_lm.lat), float(spawn_lm.lon))
		index.spawn_hint = [p.x, landmark_y.get("bonk_bunker", 0.0), p.y]
	index.house_examples = _details.examples  # D-118, for tests/house_look
	index.wall_art = _wall_art.examples  # D-158, for tests/wall_art_look
	index.skyline = _skyline.examples  # D-159, for tests/skyline_look
	index.nature = _nature.examples  # D-160, for tests/nature_look
	if only_rows.x >= 0 and FileAccess.file_exists(out_dir + "/index.json"):  # D-218: a partial run keeps the other examples
		var old := DataLoader.load_json(out_dir + "/index.json")
		for k: String in ["house_examples", "wall_art", "skyline", "nature"]:
			if old.get(k) is Dictionary and index[k] is Dictionary:
				index[k] = (old[k] as Dictionary).merged(index[k], true)
	var f := FileAccess.open(out_dir + "/index.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(index, "\t"))
	f.close()
	print("CELLS: house details (context rows counted again) %s" % _details.counts)
	print("CELLS: decay (context rows counted again) %s" % _decay.counts)
	print("CELLS: decals (context rows counted again) %s" % _decals.counts)
	print("CELLS: street furniture (context rows counted again) %s" % _furniture.counts)
	print("CELLS: yards (context rows counted again) %s" % _yards.counts)
	print("CELLS: stories (context rows counted again) %s" % _stories.counts)
	print("CELLS: physics prop spots (context rows counted again) %s" % _phys.counts)
	print("CELLS: wall art (context rows counted again) %s" % _wall_art.counts)
	print("CELLS: skyline %s" % _skyline.counts)
	print("CELLS: ground nature %s" % _nature.counts)
	print("CELLS: car parks (context rows counted again) %s" % _lots.counts)
	_finish("CELLS: %d cells (%d save errors) in %.1f s: %d buildings (%d OSM + %d Microsoft footprints dropped for standing in a street), %d road ways, %d plants, %d clutter props, %d zombie spawns, %d loot spots, %d navmesh polygons, datum %.1f m, landmark heights %s" % [
		index.cells.size(), errors, (Time.get_ticks_msec() - t0) / 1000.0, totals.buildings, _on_road_osm, _on_road_ms,
		totals.ways, totals.plants, totals.props, totals.spawns, totals.loot, totals.nav, _field.datum, landmark_y])


# Every plant and prop mesh, and the shared materials (_make_materials).
func _make_props() -> void:
	_veg = VegetationBuilder.new()
	_clutter = VegetationBuilder.new("res://data/art/clutter.json", "Clutter")
	if _veg.error != "" or _clutter.error != "":
		return
	_make_materials()
	_veg.make_assets()
	_clutter.rust = _decay.data.rust
	_clutter.make_assets()
	_decay.make_assets(_clutter)
	_furniture.make_assets(_clutter)  # D-147
	_lots.make_assets(_clutter)  # D-227 N
	_yards.make_assets(_clutter)  # D-149
	_stories.make_assets(_clutter)  # D-150
	for k: String in ["door_ajar", "hanging_sign"]:  # D-151 house details plant these wind props straight into the cells
		if _clutter.kinds.has(k):
			_details.kind_variants[k] = _clutter.kinds[k].meshes.size()


# Per-batch lookups are rebuilt by every batch's passes; clear the previous batch's.
# D-221 the part of the map this run builds, with the context round it.
func _part() -> Rect2:
	if only_rows.x < 0:
		return _grid.area_rect()
	var rows := maxi(1, int(_cfg.get("build_batch_rows", 3.0)))
	var z0 := only_rows.x / rows * rows
	var z1 := (only_rows.y / rows + 1) * rows - 1
	return _grid.rect_of(Vector2i(maxi(only_cols.x, 0), z0)).merge(
		_grid.rect_of(Vector2i(only_cols.y if only_cols.x >= 0 else _grid.cells_x - 1, z1))).grow(_grid.cell_size)


func _reset_batch() -> void:
	_corners.clear()
	_pole_tops.clear()
	_ways.clear()
	_clear_hash.clear()
	_drive_hash.clear()
	_houses.clear()
	_bld_hash.clear()
	_street_hash.clear()
	_corner_memo.clear()
	_osm_polys.clear()
	_osm_hash.clear()


# --- inputs ---------------------------------------------------------------------------

func _load_heights() -> bool:
	var path := str(_cfg.elevation_path)
	var meta := DataLoader.load_json(path + ".json")
	if meta.is_empty() or not FileAccess.file_exists(path):
		_finish("CELLS: no elevation data - run tools/map_import/fetch_elevation.tscn first")
		return false
	var tif := TiffReader.read_f32(FileAccess.get_file_as_bytes(path))
	if tif.has("error"):
		_finish("CELLS: elevation file unreadable: %s" % tif.error)
		return false
	_field = HeightField.new(tif.width, tif.height, tif.values, meta.bbox, _proj)
	return true


# Map-axis bounds of a local rect [x0, z0, x1, z1] (all four corners, so off-axis rotations like Kenwood's work).
# A landmark's painted shapes in map coords, each grown by pad (paths: their half width + pad), for keeping
# rough trees off the playing surfaces. [[PackedVector2Array, Rect2 grown], ...]; paths as 2-point strips.
func _paint_shapes(paint: Dictionary, pos: Vector2, rot: float, pad: float) -> Array:
	var out: Array = []
	for pl: Dictionary in paint.get("polys", []):
		var poly := PackedVector2Array()
		var r := Rect2()
		for q: Array in pl.poly:
			var m := Vector2(q[0], q[1]).rotated(-rot) + pos
			poly.append(m)
			r = Rect2(m, Vector2.ZERO) if poly.size() == 1 else r.expand(m)
		out.append([poly, r.grow(pad), pad])
	for pa: Dictionary in paint.get("paths", []):
		var line: Array = pa.line
		for i in range(line.size() - 1):
			var a := Vector2(line[i][0], line[i][1]).rotated(-rot) + pos
			var b := Vector2(line[i + 1][0], line[i + 1][1]).rotated(-rot) + pos
			var w := float(pa.get("width", 2.0)) * 0.5 + pad
			out.append([PackedVector2Array([a, b]), Rect2(a, Vector2.ZERO).expand(b).grow(w), w])
	return out


func _off_paint(p: Vector2, shapes: Array) -> bool:
	for sh: Array in shapes:
		if not (sh[1] as Rect2).has_point(p):
			continue
		var poly: PackedVector2Array = sh[0]
		if poly.size() == 2:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[0], poly[1])) < float(sh[2]):
				return false
			continue
		if Geometry2D.is_point_in_polygon(p, poly):
			return false
		for j in poly.size():
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[j], poly[(j + 1) % poly.size()])) < float(sh[2]):
				return false
	return true


func _landmark_rect(r: Array, pos: Vector2, rot: float) -> Rect2:
	var out := Rect2(Vector2(r[0], r[1]).rotated(-rot) + pos, Vector2.ZERO)
	for c: Vector2 in [Vector2(r[2], r[1]), Vector2(r[2], r[3]), Vector2(r[0], r[3])]:
		out = out.expand(c.rotated(-rot) + pos)
	return out


func _make_materials() -> void:
	var dir := str(_cfg.cells_dir) + "/materials"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	for mat_name: String in ["roof", "far"]:  # D-161 vertex colour + seasons (were StandardMaterials, same summer look)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/season_vc.gdshader")
		m.set_shader_parameter("roughness", 0.95)
		m.set_shader_parameter("foliage", mat_name == "far")  # far shell trees turn; roofs / tractors keep their paint
		ResourceSaver.save(m, "%s/%s.tres" % [dir, mat_name], ResourceSaver.FLAG_CHANGE_PATH)
		_mats[mat_name] = m
	for look: String in _looks.data.looks:
		var w := _looks.make_wall_material(look)
		ResourceSaver.save(w, "%s/wall_%s.tres" % [dir, look], ResourceSaver.FLAG_CHANGE_PATH)
		_mats["wall_" + look] = w
	var trim := _looks.make_trim_material()  # D-118 window frames, doors, porches, gutters; D-218 glass, shop fronts
	ResourceSaver.save(trim, dir + "/trim.tres", ResourceSaver.FLAG_CHANGE_PATH)
	_mats.trim = trim
	var boards := StandardMaterial3D.new()  # boards nailed over windows, UV in metres
	var btex := "%s/planks_weathered" % _looks.data.textures_dir
	boards.albedo_texture = load(btex + "/albedo.jpg")
	boards.normal_enabled = true
	boards.normal_texture = load(btex + "/normal.jpg")
	boards.albedo_color = Color(0.8, 0.75, 0.7)
	boards.roughness = 0.95
	boards.uv1_scale = Vector3(1.0 / 1.8, 1.0 / 1.8, 1.0)
	boards.cull_mode = BaseMaterial3D.CULL_DISABLED
	ResourceSaver.save(boards, dir + "/boards.tres", ResourceSaver.FLAG_CHANGE_PATH)
	_mats.boards = boards
	if houses_only:
		var roof := _streets.make_pitched_roof_material()
		ResourceSaver.save(roof, dir + "/pitched_roof.tres", ResourceSaver.FLAG_CHANGE_PATH)
		_mats.pitched_roof = roof
		var drive := dir + "/street_concrete.tres"  # D-224 driveways
		_mats.street_concrete = load(drive) if ResourceLoader.exists(drive) else _streets.make_surface_material("concrete")
		return
	var bridge := BridgeKit.materials()  # D-227
	for id: String in bridge:
		ResourceSaver.save(bridge[id], "%s/%s.tres" % [dir, id], ResourceSaver.FLAG_CHANGE_PATH)
		_mats[id] = bridge[id]
	var extra := {"ground": _streets.make_ground_material(), "pitched_roof": _streets.make_pitched_roof_material()}
	for id: String in _streets.surface_ids():
		extra["street_" + id] = _streets.make_surface_material(id)
	for mat_name: String in extra:
		ResourceSaver.save(extra[mat_name], "%s/%s.tres" % [dir, mat_name], ResourceSaver.FLAG_CHANGE_PATH)
		_mats[mat_name] = extra[mat_name]


func _new_cell(c: Vector2i) -> Dictionary:
	var root := Node3D.new()
	root.name = "cell_" + _grid.key(c)
	var far_root := Node3D.new()
	far_root.name = "cell_%s_far" % _grid.key(c)
	var cell := {"root": root, "far_root": far_root, "terrain_faces": PackedVector3Array(),
		"walls": {}, "roof_st": SurfaceTool.new(), "pitched_st": SurfaceTool.new(), "pitched_used": false, "b_faces": PackedVector3Array(),
		"b_count": 0, "streets": {}, "bridges": {}, "veg": [], "clutter": [], "loot": [], "cars": [], "signs": [], "rail_veg": [], "rail_clutter": [], "spawns": Node3D.new(), "spawn_count": 0,
		"far_st": SurfaceTool.new(), "terrain_st": SurfaceTool.new(), "bed_faces": PackedVector3Array(),
		"trim_st": SurfaceTool.new(), "boards_st": SurfaceTool.new(), "far_polys": [], "fine_st": [], "solids": [], "open_houses": []}
	for k in ["roof_st", "pitched_st", "far_st", "terrain_st", "trim_st", "boards_st"]:
		cell[k].begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:  # D-224 the small things on houses, one mesh per quarter of the cell
		cell.fine_st.append(SurfaceTool.new())
		cell.fine_st[i].begin(Mesh.PRIMITIVE_TRIANGLES)
		cell.fine_st[i].set_uv(Vector2.ZERO)
	cell.trim_st.set_uv(Vector2.ZERO)  # D-218 every trim vertex has a UV
	cell.spawns.name = "ZombieSpawns"
	return cell


# --- terrain ------------------------------------------------------------------------

func _build_terrain(c: Vector2i, holes: Array[Rect2]) -> void:
	var cell: Dictionary = _cells[c]
	var rect := _grid.rect_of(c)
	var step := float(_cfg.terrain_step_m)
	var n := roundi(rect.size.x / step)
	var st: SurfaceTool = cell.terrain_st
	var faces: PackedVector3Array = cell.terrain_faces
	var bed: PackedVector3Array = cell.bed_faces
	for iz in n:
		for ix in n:
			var x0 := rect.position.x + ix * step
			var z0 := rect.position.y + iz * step
			var q := Rect2(x0, z0, step, step)
			var hit := false
			for hole in holes:
				if q.intersects(hole):
					hit = true
					break
			if not hit:
				_terrain_quad(st, bed if _water.is_water(Vector2(x0, z0)) or _water.is_water(Vector2(x0 + step, z0 + step))
					or _water.is_water(Vector2(x0 + step, z0)) or _water.is_water(Vector2(x0, z0 + step)) else faces, x0, z0, x0 + step, z0 + step)
				continue
			# Quad touches a landmark hole: pads make it flat, so cut it into rects around the hole.
			var pieces: Array[Rect2] = [q]
			for hole in holes:
				pieces = _subtract(pieces, hole)
			for pc in pieces:
				_terrain_quad(st, faces, pc.position.x, pc.position.y, pc.end.x, pc.end.y)
	cell.terrain_faces = faces
	cell.bed_faces = bed


func _terrain_quad(st: SurfaceTool, faces: PackedVector3Array, x0: float, z0: float, x1: float, z1: float) -> void:
	var a := Vector3(x0, _water.ground(x0, z0), z0)
	var b := Vector3(x1, _water.ground(x1, z0), z0)
	var c := Vector3(x1, _water.ground(x1, z1), z1)
	var d := Vector3(x0, _water.ground(x0, z1), z1)
	for v: Vector3 in [a, b, c, a, c, d]:
		var at := Vector2(v.x, v.z)
		if not _corner_memo.has(at):  # D-221 six triangles share each corner
			_corner_memo[at] = [_normal_at(v.x, v.z), Color((_edge_dist(v.x, v.z) + 8.0) / 16.0, 1.0, 1.0), _road_sink(v.x, v.z)]
		var m: Array = _corner_memo[at]
		st.set_normal(m[0])
		st.set_uv(at)
		st.set_color(m[1])  # D-141 worn edge in ground.gdshader
		st.add_vertex(v - Vector3(0.0, m[2], 0.0))  # D-134: the visible ground drops under paving
		faces.append(v)  # the collider stays on the real ground


# D-134: how far the visible ground sinks at (x, z): streets.json "terrain_sink" depth under a road, curb, sidewalk or
# path (plus pad_m round it), so the 4 m ground grid can't poke up through the thin draped strips. 0 elsewhere.
func _road_sink(x: float, z: float) -> float:
	var sink: Dictionary = _streets.data.get("terrain_sink", {})
	if sink.is_empty():
		return 0.0
	var p := Vector2(x, z)
	var pad := float(sink.pad_m)
	for e: Array in _clear_hash.get(Vector2i(floori(x / STREET_GRID), floori(z / STREET_GRID)), []):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, e[0], e[1])) < float(e[2]) + pad:
			if e.size() > 3 and _far_under(p):  # D-227 that road goes by overhead
				continue
			return float(sink.depth_m)
	return 0.0


# D-227: is p on the ground under a bridge that is high enough to walk under?
func _far_under(p: Vector2) -> bool:
	return _plan != null and _plan.under(p, 1.0)


# D-141: signed metres from (x, z) to the nearest paving edge (road, curb, sidewalk, path; negative under it),
# clamped to +-8. Interpolated across the 4 m ground quads it stays close to the true distance.
func _edge_dist(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := 8.0
	for e: Array in _clear_hash.get(Vector2i(floori(x / STREET_GRID), floori(z / STREET_GRID)), []):
		var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, e[0], e[1])) - float(e[2])
		if e.size() > 3 and e[3] is float:  # D-227 B a landmark's own drive: a narrower worn edge
			d += e[3]
		elif e.size() > 3 and d < best and _far_under(p):  # D-227 gravel and bare earth where no rain falls
			d = maxf(d, 0.0) * 0.6 + 0.3
		best = minf(best, d)
	return maxf(best, -8.0)


func _normal_at(x: float, z: float) -> Vector3:
	var s := 2.0
	return Vector3(_field.sample(x - s, z) - _field.sample(x + s, z), 2.0 * s, _field.sample(x, z - s) - _field.sample(x, z + s)).normalized()


func _build_far_terrain(c: Vector2i) -> void:
	var cell: Dictionary = _cells[c]
	var rect := _grid.rect_of(c)
	var step := float(_cfg.far_terrain_step_m)
	var n := roundi(rect.size.x / step)
	var st: SurfaceTool = cell.far_st
	for iz in n:
		for ix in n:
			var x0 := rect.position.x + ix * step
			var z0 := rect.position.y + iz * step
			if _far_holes.any(func(h: Rect2) -> bool: return h.has_point(Vector2(x0 + step * 0.5, z0 + step * 0.5))):
				continue
			var a := Vector3(x0, _water.ground(x0, z0), z0)
			var b := Vector3(x0 + step, _water.ground(x0 + step, z0), z0)
			var cc := Vector3(x0 + step, _water.ground(x0 + step, z0 + step), z0 + step)
			var d := Vector3(x0, _water.ground(x0, z0 + step), z0 + step)
			for v: Vector3 in [a, b, cc, a, cc, d]:
				st.set_color(COLOR_GROUND)
				st.set_normal(_normal_at(v.x, v.z))
				st.add_vertex(v)


func _subtract(rects: Array[Rect2], hole: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for rc in rects:
		if not rc.intersects(hole):
			out.append(rc)
			continue
		var i := rc.intersection(hole)
		if i.position.y > rc.position.y:
			out.append(Rect2(rc.position.x, rc.position.y, rc.size.x, i.position.y - rc.position.y))
		if i.end.y < rc.end.y:
			out.append(Rect2(rc.position.x, i.end.y, rc.size.x, rc.end.y - i.end.y))
		if i.position.x > rc.position.x:
			out.append(Rect2(rc.position.x, i.position.y, i.position.x - rc.position.x, i.size.y))
		if i.end.x < rc.end.x:
			out.append(Rect2(i.end.x, i.position.y, rc.end.x - i.end.x, i.size.y))
	return out


# --- buildings -------------------------------------------------------------------------

# Returns Vector2i(built, skipped). Each building goes into the cell holding its centre.
func _build_buildings(src: Dictionary, skip_ways: Dictionary, exclusions: Array) -> Vector2i:
	var built := 0
	var skipped := 0
	for el: Dictionary in src.get("elements", []):
		var tags: Dictionary = el.get("tags", {})
		var geom: Array = el.get("geometry", [])
		if not tags.has("building") or geom.size() < 4:
			continue
		var poly := PackedVector2Array()
		for g: Dictionary in geom:
			poly.append(_proj.to_local(float(g.lat), float(g.lon)))
		if poly[0].distance_to(poly[poly.size() - 1]) < 0.01:
			poly.remove_at(poly.size() - 1)
		var centre := _centre(poly)
		_remember_osm(poly, centre)
		if not _cells.has(_grid.cell_of(Vector3(centre.x, 0, centre.y))):
			continue
		if skip_ways.has(int(el.id)) or _excluded(centre, exclusions) or _accurate.covers(centre, int(el.id)):
			skipped += 1
			continue
		if _on_a_road(centre):  # a footprint centred on the road surface is bad data, wherever it came from
			_on_road_osm += 1
			continue
		_place_building(poly, centre, _building_height(tags), str(tags.building), int(str(tags.get("building:levels", "0")).to_int()))
		built += 1
	return Vector2i(built, skipped)


# Microsoft footprints (D-040) where OSM has no building. Returns Vector3i(added, duplicates, at landmarks).
func _build_ms_buildings(exclusions: Array) -> Vector3i:
	var data := DataLoader.load_json(str(_cfg.get("buildings_path", "")))
	if data.is_empty():
		print("CELLS: no Microsoft footprints - run tools/map_import/fetch_buildings.tscn to fill in missing buildings")
		return Vector3i.ZERO
	var added := 0
	var dupes := 0
	var landmark := 0
	for b: Dictionary in data.get("buildings", []):
		var poly := PackedVector2Array()
		for pt in b.coords:
			poly.append(_proj.to_local(float(pt[1]), float(pt[0])))
		if poly.size() > 3 and poly[0].distance_to(poly[poly.size() - 1]) < 0.01:
			poly.remove_at(poly.size() - 1)
		if poly.size() < 3:
			continue
		var centre := _centre(poly)
		if not _cells.has(_grid.cell_of(Vector3(centre.x, 0, centre.y))):
			continue
		if _excluded(centre, exclusions) or _accurate.covers(centre):
			landmark += 1
			continue
		if _overlaps_osm(poly, centre):
			dupes += 1
			continue
		if _on_a_road(centre) or _mostly_on_a_road(poly):  # ML footprints from imagery sometimes land on streets
			_on_road_ms += 1
			continue
		var h := float(b.get("height", -1.0))
		_place_building(poly, centre, clampf(h, 2.5, 60.0) if h > 0.0 else _height_from_area(poly), "")
		added += 1
	return Vector3i(added, dupes, landmark)


# height = ground to roof top. Houses, garages and sheds: D-224 houses/house_maker.gd. Shops and big buildings: _place_plain. While houses are
# swapped in saved cells, what stood there before D-224 is made once more beside it (cell.old), so that it can be found and taken out.
func _place_building(poly: PackedVector2Array, centre: Vector2, height: float, osm_tag: String, levels := 0) -> void:
	if not _rail_line.clear_poly(poly):  # D-227
		print("CELLS: building at %s stands on the railway: left out" % centre.round())
		return
	var cls := _looks.classify(osm_tag, FootprintShape.area(poly))
	var cell: Dictionary = _cells[_grid.cell_of(Vector3(centre.x, 0, centre.y))]
	if houses_only and not cell.get("context", false):
		_place_plain(_old_of(cell), poly.duplicate(), centre, height, osm_tag, false)
	if _on_carriageway_poly(poly):
		poly = _off_carriageway(poly)
		if poly.is_empty():
			_on_road_osm += 1
			return
		centre = _centre(poly)
	if cls == "large":
		_place_plain(cell, poly, centre, height, osm_tag)
		return
	_details.skip_examples = cell.get("context", false)
	var cond := _details.condition(centre, cls)
	var near_landmark := false
	for r: Rect2 in _no_plant:
		if r.grow(float(_looks.data.details.damage.keep_clear_m)).has_point(centre):
			_details.spare(cond)
			near_landmark = true
			break
	var front := _nearest_street(centre, 45.0)
	var quarter := _grid.rect_of(_grid.cell_of(Vector3(centre.x, 0, centre.y)))
	var q := (1 if centre.x > quarter.get_center().x else 0) + (2 if centre.y > quarter.get_center().y else 0)
	var was := poly
	poly = _porch_off_road(poly, centre, height, osm_tag, levels, front[0] if not front.is_empty() else null, cond)
	if not cell.get("context", false) and poly != was:
		_swap.road["left out" if poly.is_empty() else "moved back"] += 1
	if poly.is_empty():
		_on_road_osm += 1
		return
	_remember_building(poly, centre, cls)
	var low_high := _ground_under(poly)
	var base := low_high.x
	var top := low_high.y
	var kind := _maker.place(cell, poly, centre, height, osm_tag, levels, front[0] if not front.is_empty() else null, base, top, cond, q,
		func(p: Vector2) -> float: return _field.sample(p.x, p.y), not near_landmark and not cell.get("context", false))
	if kind == "":
		_place_plain(cell, poly, centre, height, osm_tag)
		return
	_maker.far(cell.far_st)
	cell.b_count += 1
	if _plan_on_road(_maker.last, Vector2.ZERO) and not cell.get("context", false):
		_swap.on_road.append("%.0f, %.0f" % [centre.x, centre.y])


# Lowest and highest ground under an outline.
func _ground_under(poly: PackedVector2Array) -> Vector2:
	var out := Vector2(INF, -INF)
	for p in poly:
		var h := _field.sample(p.x, p.y)
		out = Vector2(minf(out.x, h), maxf(out.y, h))
	return out


# D-224: porch and steps reach past the footprint: a house near a street is planned once for trial, and moved back (6 m at most) until
# nothing of it touches the carriageway. Empty = there is no room for it. centre stays: it is what the house's own dice are made of.
func _porch_off_road(poly: PackedVector2Array, centre: Vector2, height: float, tag: String, levels: int, street: Variant, cond: Dictionary) -> PackedVector2Array:
	var near := _on_carriageway(centre, 5.0)
	for i in poly.size():
		var b := poly[(i + 1) % poly.size()]
		for k in maxi(1, ceili(poly[i].distance_to(b) / 4.0)):
			near = near or _on_carriageway(poly[i].move_toward(b, k * 4.0), 5.0)
	if not near:
		return poly
	var own := _maker.details
	_maker.details = null   # nothing of the trial is kept
	var start := poly
	var fits := false
	for trial in 5:
		var g := _ground_under(poly)
		if _maker.place(HouseMaker.new_cell(), poly, centre, height, tag, levels, street, g.x, g.y, cond, 0, func(p: Vector2) -> float: return _field.sample(p.x, p.y), false) == "" \
				or not _plan_on_road(_maker.last, Vector2.ZERO):
			fits = true
			break
		var by := Vector2.ZERO
		for k in 12 * 16:
			var v := Vector2.from_angle(TAU * (k % 16) / 16.0) * (0.5 + 0.5 * (k / 16))
			var moved := PackedVector2Array()
			for p in poly:
				moved.append(p + v)
			if moved[0].distance_to(start[0]) <= 6.0 and not _plan_on_road(_maker.last, v) and not _on_carriageway_poly(moved) and not _overlaps_built(moved, centre):
				by = v
				poly = moved
				break
		if by == Vector2.ZERO:
			break
	_maker.details = own
	return poly if fits else PackedVector2Array()


func _plan_on_road(plan: Dictionary, by: Vector2) -> bool:
	for r: Rect2 in plan.wings.map(func(w: Dictionary) -> Rect2: return w.rect) + plan.solids:
		var poly := PackedVector2Array()
		for q: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			poly.append((plan.origin as Vector2) + by + (plan.right as Vector2) * q.x + (plan.out as Vector2) * q.y)
		if _on_carriageway_poly(poly):
			return true
	return false


# D-224: the cell's buildings as they were before, in meshes of their own.
func _old_of(cell: Dictionary) -> Dictionary:
	if not cell.has("old"):
		var o := {"walls": {}, "pitched_used": false, "b_faces": PackedVector3Array(), "far_polys": [], "clutter": [], "root": Node3D.new(), "b_count": 0}
		for k in ["roof_st", "pitched_st", "far_st", "trim_st", "boards_st"]:
			o[k] = SurfaceTool.new()
			o[k].begin(Mesh.PRIMITIVE_TRIANGLES)
		cell.old = o
	return cell.old


# Shops and big buildings (D-218). Small near-rectangular footprints of gable classes get a pitched roof over their
# oriented rectangle (walls follow that rectangle); everything else keeps its outline and a flat roof.
func _place_plain(cell: Dictionary, poly: PackedVector2Array, centre: Vector2, height: float, osm_tag: String, remember := true) -> void:
	var cls := _looks.classify(osm_tag, FootprintShape.area(poly))
	var def := _looks.class_def(cls)
	var look := _looks.pick_look(cls, centre)
	var style := HouseStyle.of(centre, _looks.wall_kind(look))  # D-218
	var rnd := HouseStyle.green(style.number)
	if not cell.walls.has(look):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		cell.walls[look] = st
	var wall_st: SurfaceTool = cell.walls[look]
	var outline := poly
	var rect := {}
	if str(def.roof) == "gable":
		rect = FootprintShape.oriented_rect(poly)
		# 12-12: per class (houses / sheds take a pitched roof over their oriented rectangle far more often)
		if FootprintShape.rectangularity(poly, rect) < float(def.get("gable_min_rectangularity", _looks.data.gable_min_rectangularity)):
			rect = {}
		else:
			outline = FootprintShape.rect_corners(rect)
	var base := INF
	var top := -INF
	for p in outline:
		var h := _field.sample(p.x, p.y)
		base = minf(base, h)
		top = maxf(top, h)
	var min_wall := float(_looks.data.min_wall_height_m)
	if remember:
		_remember_building(outline, centre, cls)
	_details.skip_examples = cell.get("context", false) or not remember  # D-157
	var cond := _details.condition(centre, cls)  # D-118
	for r: Rect2 in _no_plant:  # D-157: no new damage states next to a landmark
		if r.grow(float(_looks.data.details.damage.keep_clear_m)).has_point(centre):
			_details.spare(cond)
			break
	var burn := 1.0 if cond.burned else 0.0
	var windows := bool(_looks.data.looks[look].windows)
	var front := _nearest_street(centre, 40.0)
	var dt: Dictionary = _looks.data.details
	if rect.is_empty():
		_walls(wall_st, cell.b_faces, outline, base - 0.3, top + height, rnd, burn)
		if not cond.shell:  # D-157 a burned shell has no roof left
			_flat_roof(cell.roof_st, cell.b_faces, outline, top + height, _looks.roof_color(centre, false))
		else:
			_details.debris(cell, centre, (base + top) * 0.5, _extent(outline))
		_walls(wall_st, cell.b_faces, outline, top + height, top + height + float(dt.parapet_h_m), rnd, burn, false)
		_details.add(cell, outline, base - 0.3, top + height, top, centre, cls, windows, cond, front, {"style": style, "look": look, "parapet": float(dt.parapet_h_m)})
		_far_building(cell, outline, base - 0.3, top + height, _far_wall(look, style.number, cond.burned), _looks.roof_color(centre, false))
	else:
		var rise := minf(float(rect.width) * 0.5 * tan(deg_to_rad(float(def.pitch_deg))), maxf(height - min_wall, 1.0))
		var eave := top + maxf(min_wall, height - rise)
		_walls(wall_st, cell.b_faces, outline, base - 0.3, eave, rnd, burn)
		cell.pitched_used = true
		var roof_c: Color = style.roof  # D-218 colour and kind (shaders/house_roof.gdshader)
		if cond.burned:
			var bc: Array = dt.burned_roof_color
			roof_c = Color(bc[0], bc[1], bc[2]).lightened(0.12)
		roof_c.a = (int(style.roof_kind) + 0.5) / 8.0
		_gable_roof(wall_st, cell.pitched_st, cell.b_faces, rect, base - 0.3, eave, rise, roof_c, rnd, burn, cond.caved, cond.shell)
		if not cond.shell:
			_roof_wear(cell.roof_st, rect, eave, rise, centre, cond.burned)
		_far_building(cell, outline, base - 0.3, eave, _far_wall(look, style.number, cond.burned), _far_roof(roof_c), rect, rise)
		_details.add(cell, outline, base - 0.3, eave, top, centre, cls, windows, cond, front, {"style": style, "look": look, "rect": rect,
			"rise": rise, "overhang": float(_looks.data.gable_overhang_m), "roof": roof_c})
		if cls != "shed":
			_details.chimney(cell, rect, eave, rise, centre)
			if cond.caved or cond.shell:
				_details.rafters(cell, rect, eave, rise, float(_looks.data.gable_overhang_m), cond.shell)
			if cond.shell:
				_details.debris(cell, centre, (base + top) * 0.5, Vector2(float(rect.length), float(rect.width)))
	cell.b_count += 1


# D-218: a building in the far shell in the colours of the near one: walls up to y1 (shop fronts per side), a flat top or, with rect, the
# two slopes and gables of its roof. Its outline goes to cell.far_polys, by which
# houses/house_swap.gd finds the blocks in shells that are saved already. Alpha 0 keeps the paint out of the autumn colours.
func _far_building(cell: Dictionary, poly: PackedVector2Array, y0: float, y1: float, wall: Color, roof: Color, rect := {}, rise := 0.0) -> void:
	var st: SurfaceTool = cell.far_st
	if _signed_area(poly) < 0.0:
		poly.reverse()
	(cell.far_polys as Array).append(poly)
	wall.a = 0.0
	roof.a = 0.0
	var tops := Geometry2D.triangulate_polygon(poly)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var e := (b - a).normalized()
		var c: Color = _details.far_edges.get(i, wall)
		c.a = 0.0
		for v: Vector3 in [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, 1, b.y), Vector3(a.x, 0, a.y), Vector3(b.x, 1, b.y), Vector3(a.x, 1, a.y)]:
			st.set_color(c)
			st.set_normal(Vector3(e.y, 0.0, -e.x))
			st.add_vertex(Vector3(v.x, y0 if v.y < 0.5 else y1, v.z))
	if rect.is_empty():
		for i in tops:
			st.set_color(roof)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(poly[i].x, y1, poly[i].y))
		return
	var c3 := Vector3(rect.centre.x, y1, rect.centre.y)
	var u := Vector3(rect.axis.x, 0.0, rect.axis.y) * float(rect.length) * 0.5
	var v := Vector3(-rect.axis.y, 0.0, rect.axis.x) * float(rect.width) * 0.5
	var up := Vector3.UP * rise
	for s: float in [-1.0, 1.0]:
		HouseFacade.T.quad(st, c3 - u + v * s, c3 + u + v * s, c3 + u + up, c3 - u + up, (v * s * rise / maxf(v.length_squared(), 0.01) + Vector3.UP).normalized(), roof)
		HouseFacade.T.tri(st, c3 + u * s - v, c3 + u * s + v, c3 + u * s + up, (u * s).normalized(), wall)


func _far_wall(look: String, number: int, burned: bool) -> Color:
	if burned:
		return Color(0.02, 0.018, 0.016)
	var kind := _looks.wall_kind(look)
	var own: Variant = _looks.data.looks[look].get("paints", "")
	if own is String and own != "":
		return HouseStyle.far_wall(kind, number)
	if own is Array:
		var c: Array = own[(number & 15) % (own as Array).size()]
		return Color(c[0], c[1], c[2]).srgb_to_linear() * float(HouseStyle.data.far_shade.brick)
	if not _far_photo.has(look):  # a wall as its photo is
		var img := Image.load_from_file(ProjectSettings.globalize_path("%s/%s/albedo.jpg" % [_looks.data.textures_dir, _looks.data.looks[look].texture]))
		img.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
		var t: Array = _looks.data.looks[look].tint
		_far_photo[look] = img.get_pixel(0, 0).srgb_to_linear() * Color(t[0], t[1], t[2]).srgb_to_linear() * 0.85
	return _far_photo[look]


func _far_roof(c: Color) -> Color:
	var metal := c.a < 0.99 and int(c.a * 8.0) == 3
	return c.srgb_to_linear() * float(HouseStyle.load_data().far_shade["metal_roof" if metal else "roof"])


# D-196: every LiDAR-measured building whose centre is in this batch. Flat ones: each roof tier's outline gets
# windowed walls from the ground to its measured height, a flat roof and its parapet; rooftop units are boxes.
# Pitched ones: walls to the measured eave, a gable or hip roof up to the measured ridge along the measured axis.
# Heights are above the lowest ground under the outline (the measured ground is the LiDAR's, the game's terrain
# can differ by a few cm). Look + storey height come from the building's data ("look", "floor_h"), else
# accurate_sites.json "defaults".
func _build_accurate() -> void:
	var defs: Dictionary = DataLoader.load_json(AccurateBuildings.SITES_PATH).get("defaults", {})
	for b: Dictionary in _accurate.buildings:
		var centre: Vector2 = b.centre
		var ck := _grid.cell_of(Vector3(centre.x, 0, centre.y))
		if _cells.has(ck):
			if houses_only and not _cells[ck].get("context", false):   # D-224 taken out of the saved cell and put back, like the houses
				_place_accurate(_old_of(_cells[ck]), b.poly.duplicate(), centre, b.data, defs)
			_place_accurate(_cells[ck], b.poly, centre, b.data, defs)


func _place_accurate(cell: Dictionary, outline: PackedVector2Array, centre: Vector2, d: Dictionary, defs: Dictionary) -> void:
	var look := str(d.get("look", ""))  # set per building in the site data; otherwise the generic pick for its class
	if not _looks.data.looks.has(look):
		look = _looks.pick_look(_looks.classify(str(d.get("tag", "")), FootprintShape.area(outline)), centre)
	if not cell.walls.has(look):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		cell.walls[look] = st
	var wall_st: SurfaceTool = cell.walls[look]
	var rnd := HouseStyle.green(int(BuildingLooks.rand01(centre, 3) * 15.99))  # D-218 a paint number, plain cladding
	var windows := bool(_looks.data.looks[look].windows) and not bool(d.get("no_windows", false))
	var base := INF
	for p in outline:
		base = minf(base, _field.sample(p.x, p.y))
	var y0 := base - 0.3
	var fh := float(d.get("floor_h", defs.get("floor_h_" + str(d.get("tag", "")), defs.get("floor_h", 3.6))))
	if str(d.kind) == "pitched":
		var rect := AccurateBuildings.rect_along(outline, Vector2(d.ridge_axis[0], d.ridge_axis[1]))
		var eave := base + float(d.eave)
		var rise := maxf(float(d.ridge) - float(d.eave), 0.3)
		var walls := outline
		if FootprintShape.rectangularity(outline, rect) > 0.85:
			walls = FootprintShape.rect_corners(rect)
		_walls(wall_st, cell.b_faces, walls, y0, eave, rnd, 0.0, windows, fh)
		cell.pitched_used = true
		var roof_c: Color = HouseStyle.of(centre, 0).roof
		if str(d.get("roof", "gable")) == "hip":
			_hip_roof(cell.pitched_st, cell.b_faces, rect, eave, rise, roof_c)
		else:
			_gable_roof(wall_st, cell.pitched_st, cell.b_faces, rect, y0, eave, rise, roof_c, rnd)
		_details.far_edges.clear()
		_far_building(cell, walls, y0, eave, _far_wall(look, int(rnd * 255.0), false), _far_roof(roof_c), rect if walls.size() == 4 else {}, rise)
		_remember_building(walls, centre, "house" if FootprintShape.area(outline) < 600.0 else "large")
	else:
		var roof_c := _looks.roof_color(centre, false)
		for t: Dictionary in d.get("tiers", []):
			var top := base + float(t.h)
			for q: PackedVector2Array in AccurateBuildings.tier_outlines(t.rects, outline):
				_walls(wall_st, cell.b_faces, q, y0, top, rnd, 0.0, windows, fh)
				_flat_roof(cell.roof_st, cell.b_faces, q, top, roof_c)
				if float(t.parapet) > 0.0:
					_walls(wall_st, cell.b_faces, q, top, top + float(t.parapet), rnd, 0.0, false)
				_details.far_edges.clear()
				_far_building(cell, q, y0, top, _far_wall(look, int(rnd * 255.0), false), roof_c)
		var unit_c := Color(0.55, 0.55, 0.53)
		for u: Dictionary in d.get("units", []):
			var c := Vector2(u.x, u.z)
			var ax := Vector2.from_angle(float(u.yaw))
			var hw := ax * float(u.w) * 0.5
			var hl := ax.orthogonal() * float(u.l) * 0.5
			var box := PackedVector2Array([c - hw - hl, c + hw - hl, c + hw + hl, c - hw + hl])
			var ub := base + float(u.base)
			_extrude(cell.roof_st, cell.b_faces, box, ub, ub + float(u.h), unit_c)
		_remember_building(outline, centre, "large")
	cell.b_count += 1


# D-196 hip roof over an oriented rectangle: two trapezoid slopes along the ridge, two triangle ends, rising from the
# eave to the ridge (ridge shortened by half the width at each end; a square becomes a pyramid).
func _hip_roof(roof_st: SurfaceTool, faces: PackedVector3Array, rect: Dictionary, eave: float, rise: float, color: Color) -> void:
	var ov := float(_looks.data.gable_overhang_m)
	var c: Vector2 = rect.centre
	var u: Vector2 = rect.axis
	var v := Vector2(-u.y, u.x)
	var hl := float(rect.length) * 0.5 + ov
	var hw := float(rect.width) * 0.5 + ov
	var drop := ov * rise / maxf(float(rect.width) * 0.5, 0.01)
	var ey := eave - drop
	var ry := eave + rise
	var ridge_h := maxf(hl - hw, 0.0)
	var r0 := c - u * ridge_h
	var r1 := c + u * ridge_h
	var e := [c - u * hl - v * hw, c + u * hl - v * hw, c + u * hl + v * hw, c - u * hl + v * hw]
	var tris := [[e[0], e[1], r1], [e[0], r1, r0], [e[2], e[3], r0], [e[2], r0, r1], [e[1], e[2], r1], [e[3], e[0], r0]]
	for tri: Array in tris:
		var pts: Array = []
		for q: Vector2 in tri:
			var on_ridge := q.distance_to(r0) < 0.001 or q.distance_to(r1) < 0.001
			pts.append(Vector3(q.x, ry if on_ridge else ey, q.y))
		var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
		if n.y < 0.0:
			n = -n
			pts = [pts[0], pts[2], pts[1]]
		for p: Vector3 in pts:
			roof_st.set_color(color)
			roof_st.set_normal(n)
			roof_st.set_uv(Vector2(Vector2(p.x, p.z).dot(u), Vector2(p.x, p.z).dot(v)))
			roof_st.add_vertex(p)
			faces.append(p)


# D-157: width / depth of an outline's bounding box (for the debris heap inside a flat-roofed shell).
func _extent(outline: PackedVector2Array) -> Vector2:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in outline:
		lo = lo.min(p)
		hi = hi.max(p)
	return hi - lo


# Near-detail walls with the BuildingWall shader's UV/UV2/COLOR contract (see shaders/building_wall.gdshader).
# burn = 1 marks a burned building for the shader's soot; windows = false writes UV2 = 0 (parapets).
# floor_h > 0 (D-196): this building's storey height for the shader's window rows, in COLOR.a as floor_h / 8 m.
func _walls(st: SurfaceTool, faces: PackedVector3Array, poly: PackedVector2Array, y0: float, y1: float, rnd: float,
		burn := 0.0, windows := true, floor_h := 0.0) -> void:
	if _signed_area(poly) < 0.0:
		poly.reverse()
	var col := Color((y1 - y0) / 64.0, rnd, burn, clampf(floor_h / 8.0, 0.0, 0.99) if floor_h > 0.0 else 1.0)
	var along := 0.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var edge_len := a.distance_to(b)
		if edge_len < 0.01:
			continue
		var e := (b - a) / edge_len
		var n := Vector3(e.y, 0.0, -e.x)
		var verts := [[a, y0, 0.0], [b, y0, edge_len], [b, y1, edge_len], [a, y0, 0.0], [b, y1, edge_len], [a, y1, 0.0]]
		for vt: Array in verts:
			var p: Vector2 = vt[0]
			var y: float = vt[1]
			var t: float = vt[2]
			st.set_color(col)
			st.set_normal(n)
			st.set_uv(Vector2(along + t, y - y0))
			st.set_uv2(Vector2(edge_len, t) if windows else Vector2.ZERO)
			var v := Vector3(p.x, y, p.y)
			st.add_vertex(v)
			faces.append(v)
		along += edge_len


func _flat_roof(st: SurfaceTool, faces: PackedVector3Array, poly: PackedVector2Array, y: float, color: Color) -> void:
	for i in Geometry2D.triangulate_polygon(poly):
		var v := Vector3(poly[i].x, y, poly[i].y)
		st.set_color(color)
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
		faces.append(v)


# Two roof slopes along the rectangle's long axis (overhanging the walls), plus the two gable-end triangles
# in the wall material (no windows there). Slope UV = (metres along the ridge, metres down from the ridge).
# caved (D-118): the middle third of one slope has fallen in, leaving a hole. shell (D-157): no slopes at all.
func _gable_roof(wall_st: SurfaceTool, roof_st: SurfaceTool, faces: PackedVector3Array, rect: Dictionary,
		y0: float, eave: float, rise: float, color: Color, rnd: float, burn := 0.0, caved := false, shell := false) -> void:
	var ov := float(_looks.data.gable_overhang_m)
	var c: Vector2 = rect.centre
	var u: Vector2 = rect.axis
	var v := Vector2(-u.y, u.x)
	var hl := float(rect.length) * 0.5
	var hw := float(rect.width) * 0.5
	var drop := ov * rise / maxf(hw, 0.01)
	var ridge := eave + rise
	var r0 := c - u * (hl + ov)
	var r1 := c + u * (hl + ov)
	var slope := Vector2(hw + ov, rise + drop).length()
	for side: float in [-1.0, 1.0]:
		var spans: Array = [[r0, r1]]
		if caved and side > 0.0:
			spans = [[r0, r0.lerp(r1, 0.36)], [r0.lerp(r1, 0.68), r1]]
		if shell:  # D-157 burned shell: both slopes gone
			spans = []
		for sp: Array in spans:
			_slope(roof_st, faces, sp[0], sp[1], v * (hw + ov) * side, ridge, eave - drop, r0, u, slope, color)
	var col := Color(0.0, rnd, burn)
	for end: float in [-1.0, 1.0]:
		var m := c + u * hl * end
		var a := m - v * hw
		var b := m + v * hw
		var n3 := Vector3(u.x * end, 0.0, u.y * end)
		var tri := [[a, eave, 0.0], [b, eave, hw * 2.0], [m, ridge, hw]]
		for vt: Array in tri:
			var p: Vector2 = vt[0]
			var y: float = vt[1]
			var t: float = vt[2]
			wall_st.set_color(col)
			wall_st.set_normal(n3)
			wall_st.set_uv(Vector2(t, y - y0))
			wall_st.set_uv2(Vector2.ZERO)
			var q := Vector3(p.x, y, p.y)
			wall_st.add_vertex(q)
			faces.append(q)


# 12-12 roof condition: patches lying on a gabled roof's slopes (data/art/building_looks.json details.roof_wear) - blue /
# brown tarps, bare plywood where shingles blew off, dark moss / rot - each with its own chance, 0-max per roof, placed
# by the house's position so a re-import gives the same roof. Looks only (no collision), in the plain vertex-colour
# roof material.
func _roof_wear(st: SurfaceTool, rect: Dictionary, eave: float, rise: float, centre: Vector2, burned: bool) -> void:
	var rw: Dictionary = _looks.data.details.get("roof_wear", {})
	if rw.is_empty():
		return
	var ov := float(_looks.data.gable_overhang_m)
	var c: Vector2 = rect.centre
	var u: Vector2 = rect.axis
	var v := Vector2(-u.y, u.x)
	var hl := float(rect.length) * 0.5
	var hw := float(rect.width) * 0.5
	var drop := ov * rise / maxf(hw, 0.01)
	var ridge := eave + rise
	var run := hw + ov
	var fall := rise + drop
	var slope_len := Vector2(run, fall).length()
	var sd := 70
	for kind: String in rw.get("kinds", {}):
		var k: Dictionary = rw.kinds[kind]
		if burned and not bool(k.get("on_burned", false)):
			continue
		for i in int(k.get("max", 1)):
			sd += 1
			if BuildingLooks.rand01(centre, sd) >= float(k.chance):
				continue
			var side := -1.0 if BuildingLooks.rand01(centre, sd + 100) < 0.5 else 1.0
			var size: Array = k.size_m
			var lw := lerpf(float(size[0]), float(size[1]), BuildingLooks.rand01(centre, sd + 200))
			var dw := minf(lerpf(float(size[0]), float(size[1]), BuildingLooks.rand01(centre, sd + 300)), slope_len * 0.8)
			lw = minf(lw, hl * 1.6)
			var along := lerpf(-hl + lw * 0.5, hl - lw * 0.5, BuildingLooks.rand01(centre, sd + 400))
			var f0 := lerpf(0.05, 1.0 - dw / slope_len - 0.02, BuildingLooks.rand01(centre, sd + 500))
			var f1 := f0 + dw / slope_len
			var cols: Array = k.colors
			var cc: Array = cols[int(BuildingLooks.rand01(centre, sd + 600) * cols.size()) % cols.size()]
			var col := Color(cc[0], cc[1], cc[2])
			var n := Vector3(v.x * side * fall, run, v.y * side * fall).normalized()
			var lift := n * 0.04
			var pts: Array = []
			for fa: Array in [[along - lw * 0.5, f0], [along + lw * 0.5, f0], [along + lw * 0.5, f1], [along - lw * 0.5, f1]]:
				var p2: Vector2 = c + u * float(fa[0]) + v * side * run * float(fa[1])
				pts.append(Vector3(p2.x, ridge - fall * float(fa[1]), p2.y) + lift)
			for idx: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(col)
				st.set_normal(n)
				st.add_vertex(pts[idx])


# One roof slope quad from ridge points a..b out to the eave (`out` = offset from the ridge line to the eave).
func _slope(roof_st: SurfaceTool, faces: PackedVector3Array, a: Vector2, b: Vector2, out: Vector2, ridge: float,
		eave_y: float, r0: Vector2, u: Vector2, slope: float, color: Color) -> void:
	var e0: Vector2 = a + out
	var e1: Vector2 = b + out
	var quad := [Vector3(a.x, ridge, a.y), Vector3(b.x, ridge, b.y), Vector3(e1.x, eave_y, e1.y),
		Vector3(a.x, ridge, a.y), Vector3(e1.x, eave_y, e1.y), Vector3(e0.x, eave_y, e0.y)]
	var q0: Vector3 = quad[0]
	var n: Vector3 = (quad[1] - q0).cross(quad[2] - q0).normalized()
	if n.y < 0.0:
		n = -n
	for p: Vector3 in quad:
		var flat := Vector2(p.x, p.z)
		roof_st.set_color(color)
		roof_st.set_normal(n)
		roof_st.set_uv(Vector2((flat - r0).dot(u), slope if absf(p.y - ridge) > 0.001 else 0.0))
		roof_st.add_vertex(p)
		faces.append(p)


func _signed_area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		a += p.x * q.y - q.x * p.y
	return a


func _centre(poly: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for p in poly:
		c += p
	return c / poly.size()


func _remember_osm(poly: PackedVector2Array, centre: Vector2) -> void:
	var index := _osm_polys.size()
	_osm_polys.append([poly, centre])
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in poly:
		lo = lo.min(p)
		hi = hi.max(p)
	for gz in range(floori(lo.y / DEDUPE_GRID), floori(hi.y / DEDUPE_GRID) + 1):
		for gx in range(floori(lo.x / DEDUPE_GRID), floori(hi.x / DEDUPE_GRID) + 1):
			var k := Vector2i(gx, gz)
			if not _osm_hash.has(k):
				_osm_hash[k] = []
			_osm_hash[k].append(index)


# True if this footprint overlaps any OSM building (centre inside either, or the outlines intersect).
func _overlaps_osm(poly: PackedVector2Array, centre: Vector2) -> bool:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in poly:
		lo = lo.min(p)
		hi = hi.max(p)
	for gz in range(floori(lo.y / DEDUPE_GRID), floori(hi.y / DEDUPE_GRID) + 1):
		for gx in range(floori(lo.x / DEDUPE_GRID), floori(hi.x / DEDUPE_GRID) + 1):
			for i in _osm_hash.get(Vector2i(gx, gz), []):
				var other: PackedVector2Array = _osm_polys[i][0]
				if Geometry2D.is_point_in_polygon(centre, other) or Geometry2D.is_point_in_polygon(_osm_polys[i][1], poly):
					return true
				if not Geometry2D.intersect_polygons(poly, other).is_empty():
					return true
	return false


# No height estimate: sheds, houses and bigger buildings by footprint area.
func _height_from_area(poly: PackedVector2Array) -> float:
	var area := 0.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		area += a.x * b.y - b.x * a.y
	area = absf(area) * 0.5
	if area < 40.0:
		return 3.0
	return 5.0 if area < 400.0 else 7.0


func _excluded(centre: Vector2, exclusions: Array) -> bool:
	for ex in exclusions:
		if centre.distance_to(ex[0]) <= ex[1]:
			return true
	return false


func _building_height(tags: Dictionary) -> float:
	if tags.has("height"):
		var h := str(tags.height).replace("m", "").strip_edges()
		if h.is_valid_float():
			return h.to_float()
	if tags.has("building:levels") and str(tags["building:levels"]).is_valid_float():
		return str(tags["building:levels"]).to_float() * 3.0 + 1.0
	return BUILDING_HEIGHTS.get(str(tags.building), DEFAULT_BUILDING_HEIGHT)


# Walls + flat roof from y0 to y1, for the far shell (faces may be null). color.r < 0 = no vertex colour.
func _extrude(st: SurfaceTool, faces: Variant, poly: PackedVector2Array, y0: float, y1: float, color: Color) -> void:
	var area := 0.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		area += a.x * b.y - b.x * a.y
	if area < 0.0:
		poly.reverse()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var e := (b - a).normalized()
		var tri := [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y),
			Vector3(a.x, y0, a.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)]
		for v: Vector3 in tri:
			if color.r >= 0.0:
				st.set_color(color)
			st.set_normal(Vector3(e.y, 0.0, -e.x))
			st.add_vertex(v)
			if faces != null:
				faces.append(v)
	var idx := Geometry2D.triangulate_polygon(poly)
	for i in idx:
		var v := Vector3(poly[i].x, y1, poly[i].y)
		if color.r >= 0.0:
			st.set_color(color)
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
		if faces != null:
			faces.append(v)


# --- roads -----------------------------------------------------------------------------

# Strips draped over the terrain in ROAD_STEP pieces; each piece goes to the cell holding its middle. Surface,
# centre line and sidewalks come from StreetLooks; lines, curbs and sidewalks stop where another street crosses.
func _build_roads(src: Dictionary) -> int:
	var ways: Array = []
	for el: Dictionary in src.get("elements", []):
		var tags: Dictionary = el.get("tags", {})
		var kind := str(tags.get("highway", ""))
		if not ROAD_WIDTHS.has(kind) or str(tags.get("footway", "")) == "crossing":
			continue
		var pts: Array[Vector2] = []
		for g: Dictionary in el.get("geometry", []):
			pts.append(_proj.to_local(float(g.lat), float(g.lon)))
		if pts.size() < 2:
			continue
		var drivable := kind in DRIVABLE
		var half := float(ROAD_WIDTHS[kind]) * 0.5
		var lanes := clampi(int(str(tags.get("lanes", "2")).to_int() / 2), 1, 4)
		var rank := DRIVABLE.size() - DRIVABLE.find(kind) if drivable else 0
		ways.append({"id": int(el.id), "kind": kind, "drivable": drivable, "half": half, "pts": pts,
			"surface": _streets.surface_for(kind, tags, drivable), "centre": _streets.centre_line(kind),
			"service": str(tags.get("service", "")),
			"lanes": lanes, "lift": ROAD_LIFT + rank * 0.004 if drivable else float(_streets.data.sidewalk.lift_m)})
	ways = MainStreet.split(ways)  # D-227
	_ways = ways
	var sw: Dictionary = _streets.data.sidewalk
	for w: Dictionary in ways:
		var walks := bool(w.drivable) and _streets.has_sidewalks(w.kind)
		var inner := float(w.half) + float(sw.parkway_m)
		var mid_off := inner + float(sw.width_m) * 0.5
		for j in range(w.pts.size() - 1):
			var a: Vector2 = w.pts[j]
			var b: Vector2 = w.pts[j + 1]
			if a.distance_to(b) < 0.01:
				continue
			_hash_segment(_clear_hash, [a, b, float(w.half) + float(sw.curb_width_m)] + (["deck"] if _decks and _decks.by_way.has(w.id) else OwnRoads.edge(int(w.id))), 8.0)  # D-141: + 8 m so _edge_dist sees it
			if bool(w.drivable):
				_hash_segment(_drive_hash, [a, b, float(w.half) + float(sw.curb_width_m)], 5.0)  # D-224: + 5 m for _porch_off_road
			if w.has("bricks"):  # D-227 paved up to the fronts
				_hash_segment(_clear_hash, [a, b, float(w.half) + float(w.walk_m)], 8.0)
			elif walks:
				var side := (b - a).normalized().orthogonal()
				for sgn: float in [-1.0, 1.0]:
					_hash_segment(_clear_hash, [a + side * sgn * mid_off, b + side * sgn * mid_off, float(sw.width_m) * 0.5] + (["deck"] if _decks and _decks.by_way.has(w.id) else []), 8.0)  # D-141: + 8 m so _edge_dist sees it
	for i in ways.size():
		var w: Dictionary = ways[i]
		if not w.drivable or w.kind == "service":
			continue  # sidewalks and lines carry on across alleys and driveways
		var along := 0.0
		for j in range(w.pts.size() - 1):
			var a: Vector2 = w.pts[j]
			var b: Vector2 = w.pts[j + 1]
			var len := a.distance_to(b)
			if len < 0.01:
				continue
			for e: Array in _split_at_decks(w.id, along, len):  # D-221 a bridge crosses nothing; D-227 the rest of its way does
				_hash_street(_bridge_hash if e[2] else _street_hash, [i, a.lerp(b, e[0]), a.lerp(b, e[1]), float(w.half), (b - a) / len])
			along += len
	_lots.fill(self)  # D-227 N
	var count := 0
	if not houses_only:
		_lots.lay(self)
	for i in (0 if houses_only else ways.size()):  # D-218 the houses only need to know where the streets are
		if _build_way(i, ways[i]):
			count += 1
	if not houses_only:
		_bricks.lay(self)  # D-227
	return count


# [[from, to, on a deck]] of a piece of way `id` that begins `along` metres from its start (from / to = shares of it).
func _split_at_decks(id: int, along: float, length: float) -> Array:
	var out: Array = []
	var at := 0.0
	for d: Dictionary in (_decks.by_way.get(id, []) if _decks else []):
		var a := clampf((float(d.s0) - along) / length, 0.0, 1.0)
		var b := clampf((float(d.s1) - along) / length, 0.0, 1.0)
		if b - a < 0.001:
			continue
		if a > at + 0.001:
			out.append([at, a, false])
		out.append([a, b, true])
		at = b
	if at < 0.999:
		out.append([at, 1.0, false])
	return out


func _hash_street(h: Dictionary, entry: Array) -> void:
	var a: Vector2 = entry[1]
	var b: Vector2 = entry[2]
	var lo: Vector2 = (a.min(b) - Vector2.ONE * float(entry[3])) / STREET_GRID
	var hi: Vector2 = (a.max(b) + Vector2.ONE * float(entry[3])) / STREET_GRID
	for gz in range(floori(lo.y), floori(hi.y) + 1):
		for gx in range(floori(lo.x), floori(hi.x) + 1):
			var k := Vector2i(gx, gz)
			if not h.has(k):
				h[k] = []
			h[k].append(entry)


func _build_way(idx: int, w: Dictionary) -> bool:
	if w.has("bricks"):  # D-227 main_street.gd lays them
		return true
	var sw: Dictionary = _streets.data.sidewalk
	var margin := float(_streets.data.intersection_margin_m)
	var half := float(w.half)
	var lift := float(w.lift)
	var walks := bool(w.drivable) and _streets.has_sidewalks(w.kind)
	var inner := half + float(sw.parkway_m)
	var outer := inner + float(sw.width_m)
	var walk_lift := float(sw.lift_m)
	var curb_top := lift + float(sw.curb_height_m)
	var curb_out := half + float(sw.curb_width_m)
	var skirt := -float(_streets.data.get("terrain_sink", {}).get("skirt_m", 0.0))  # D-166 edges reach into the ground
	var lines := Color(float(w.centre), float(w.lanes) / 4.0, half / 16.0, 1.0)
	var along := 0.0
	var used := false
	var was_crossing := false
	for i in range(w.pts.size() - 1):
		var a: Vector2 = w.pts[i]
		var b: Vector2 = w.pts[i + 1]
		var length := a.distance_to(b)
		if length < 0.01:
			continue
		var dir := (b - a) / length
		var side := dir.orthogonal()
		var steps := ceili(length / ROAD_STEP)
		for k in steps:
			var t0 := float(k) / steps
			var t1 := float(k + 1) / steps
			var p0 := a.lerp(b, t0)
			var p1 := a.lerp(b, t1)
			var mid := (p0 + p1) * 0.5
			var c := _grid.cell_of(Vector3(mid.x, 0, mid.y))
			if not _cells.has(c) or (w.kind == "service" and _lots.on(mid)):  # D-227 N: a car park is one surface, its lanes too
				continue
			var s0 := along + length * t0
			var s1 := along + length * t1
			_deck = _decks.of(w.id, (s0 + s1) * 0.5) if _decks else null
			if _deck != null:  # D-221
				var lap := 0.6  # the road laps over the one it joins: they meet at a slight angle
				var q0: Vector2 = p0 - dir * lap if p0.distance_squared_to(_deck.at[0]) < 0.001 and not _deck.has("before") else p0
				var q1: Vector2 = p1 + dir * lap if p1.distance_squared_to(_deck.at[-1]) < 0.001 and not _deck.has("after") else p1
				_strip(_street_st(c, "deck" if w.surface == "concrete" else str(w.surface)), q0, q1, side, -half, half, lift, lift, s0, s1, 0.0, lines if bool(w.drivable) else Color(0, 0, 0, 0))
				_deck["lift"] = lift  # D-227 the rest of the bridge: bridge_kit.gd
				_deck = null
				used = true
				continue
			var crossing := bool(w.drivable) and _crossing(mid, dir, idx, half + margin)
			if crossing != was_crossing and walks:
				_corners.append([mid, dir, idx, half])
			was_crossing = crossing
			var on_rails := _rails != null and bool(w.drivable) and _rail_line.over_tracks(mid, half)  # D-227 the road goes over the tracks: no kerb, line or walk
			crossing = crossing or on_rails
			var col := lines
			col.a = 0.0 if crossing else 1.0
			_strip(_street_st(c, w.surface), p0, p1, side, -half, half, lift, lift, s0, s1, 0.0, col)
			used = true
			if skirt < 0.0 and (not walks or crossing):  # D-166 a bare road / path edge: a face down into the ground
				for sgn: float in [-1.0, 1.0]:
					_strip(_street_st(c, w.surface), p0, p1, side * sgn, half, half, lift, skirt, s0, s1, half, Color(0, 0, 0, 0))
			if not walks:
				continue
			for sgn: float in [-1.0, 1.0]:
				var walk_mid := mid + side * sgn * (inner + outer) * 0.5
				if _in_twin(mid + side * sgn * (half + 0.2), dir, idx):  # D-222 the other half of a divided street: no kerb between
					continue
				if not on_rails and not _crossing(walk_mid, dir, idx, float(sw.width_m) * 0.5 + margin) \
						and not _in_twin(walk_mid + side * sgn * float(sw.width_m) * 0.5, dir, idx):
					_strip(_street_st(c, "sidewalk"), p0, p1, side * sgn, inner, outer, walk_lift, walk_lift, s0, s1,
						(inner + outer) * 0.5, Color(0, 0, 0, 0))
					if skirt < 0.0:  # D-166 the slab's two edges go down into the ground: no gap under it
						for e: float in [-1.0, 1.0]:  # inner edge faces the road (side flipped so its normal points out)
							var o := outer if e > 0.0 else -inner
							_strip(_street_st(c, "sidewalk"), p0, p1, side * sgn * e, o, o, walk_lift, skirt, s0, s1,
								o, Color(0, 0, 0, 0))
				if not crossing:
					var st := _street_st(c, "sidewalk")
					_strip(st, p0, p1, side * sgn, half, half, lift, curb_top, s0, s1, half, Color(0, 0, 0, 0))
					_strip(st, p0, p1, side * sgn, half, curb_out, curb_top, curb_top, s0, s1, half, Color(0, 0, 0, 0))
					_strip(st, p0, p1, side * sgn, curb_out, curb_out, curb_top, minf(skirt, 0.0), s0, s1, half, Color(0, 0, 0, 0))
		var cb := _grid.cell_of(Vector3(b.x, 0, b.y))
		if _cells.has(cb) and not _at_deck(w.id, along + length, b) and not (w.kind == "service" and _lots.on(b)):  # D-221 no round end over a bridge joint
			_cap(_street_st(cb, w.surface), b, side, half, lift, along + length)
		along += length
	return used


# D-221 is this point of way `id`, `along` metres from its start, on a deck or at the end of any?
func _at_deck(id: int, along: float, p: Vector2) -> bool:
	if _decks == null:
		return false
	for d: Dictionary in _decks.all:
		if p.distance_squared_to(d.at[0]) < 1.0 or p.distance_squared_to(d.at[-1]) < 1.0:
			return true
	return _decks.of(id, along) != null


func _hash_segment(h: Dictionary, entry: Array, pad := 0.0) -> void:
	var a: Vector2 = entry[0]
	var b: Vector2 = entry[1]
	var r: float = entry[2] + pad
	var lo: Vector2 = (a.min(b) - Vector2.ONE * r) / STREET_GRID
	var hi: Vector2 = (a.max(b) + Vector2.ONE * r) / STREET_GRID
	for gz in range(floori(lo.y), floori(hi.y) + 1):
		for gx in range(floori(lo.x), floori(hi.x) + 1):
			var k := Vector2i(gx, gz)
			if not h.has(k):
				h[k] = []
			h[k].append(entry)


# True if a drivable street other than way `idx`, running at a real angle to `dir`, comes within its own half
# width + reach of point p (an intersection: no lines, curbs or sidewalk there).
func _crossing(p: Vector2, dir: Vector2, idx: int, reach: float) -> bool:
	var min_cos := cos(deg_to_rad(float(_streets.data.intersection_min_angle_deg)))
	var g := Vector2i(floori(p.x / STREET_GRID), floori(p.y / STREET_GRID))
	for gz in range(g.y - 1, g.y + 2):
		for gx in range(g.x - 1, g.x + 2):
			for e: Array in _street_hash.get(Vector2i(gx, gz), []):
				if e[0] == idx or absf(dir.dot(e[4])) > min_cos:
					continue
				var q := Geometry2D.get_closest_point_to_segment(p, e[1], e[2])
				if p.distance_to(q) < float(e[3]) + reach:
					return true
	return false


# D-222: is p on the carriageway of another street that runs the same way beside this one (what _crossing leaves out)?
func _in_twin(p: Vector2, dir: Vector2, idx: int) -> bool:
	var min_cos := cos(deg_to_rad(float(_streets.data.intersection_min_angle_deg)))
	var g := Vector2i(floori(p.x / STREET_GRID), floori(p.y / STREET_GRID))
	for e: Array in _street_hash.get(g, []) + _bridge_hash.get(g, []):
		if e[0] == idx or absf(dir.dot(e[4])) <= min_cos:
			continue
		var u: float = (p - e[1]).dot(e[4])
		if u > -0.5 and u < e[1].distance_to(e[2]) + 0.5 and absf((p - e[1]).cross(e[4])) < float(e[3]) - 0.1:
			return true
	return false


func _street_st(c: Vector2i, surface: String) -> SurfaceTool:
	var streets: Dictionary = _cells[c].streets if _deck == null else _cells[c].bridges
	if not streets.has(surface):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		streets[surface] = st
	return streets[surface]


# One piece of a strip parallel to p0->p1, from offset o0 to o1 along `side` at heights y0 / y1 above the ground
# (o0 == o1 makes a vertical face). Follows the StreetSurface shader's UV/UV2/COLOR contract.
func _strip(st: SurfaceTool, p0: Vector2, p1: Vector2, side: Vector2, o0: float, o1: float, y0: float, y1: float,
		s0: float, s1: float, centre: float, col: Color) -> void:
	var corners := [[p0, o0, y0, s0], [p1, o0, y0, s1], [p1, o1, y1, s1], [p0, o1, y1, s0]]
	var v: Array[Vector3] = []
	for cn: Array in corners:
		var sd: Vector2 = side if _deck == null else _decks.mitre(_deck, cn[0], side)
		var p: Vector2 = cn[0] + sd * float(cn[1])
		v.append(_on_ground(p, cn[2]))
	var n := (v[1] - v[0]).cross(v[3] - v[0]).normalized()
	if absf(o1 - o0) > 0.001 and n.y < 0.0:
		n = -n
	elif absf(o1 - o0) <= 0.001 and n.dot(Vector3(side.x, 0, side.y)) * (y1 - y0) > 0.0:
		n = -n  # vertical face: normal points away from the raised side
	var shade_n := n if absf(o1 - o0) <= 0.001 else Vector3.UP
	# Godot's front faces wind clockwise: flip the order when it is counter-clockwise around the shading normal.
	var order := [0, 2, 1, 0, 3, 2] if (v[1] - v[0]).cross(v[2] - v[0]).dot(shade_n) > 0.0 else [0, 1, 2, 0, 2, 3]
	for i: int in order:
		var p: Vector3 = v[i]
		st.set_color(col)
		st.set_normal(shade_n)
		st.set_uv(Vector2(p.x, p.z) if absf(o1 - o0) > 0.001 else Vector2(float(corners[i][3]), p.y))
		st.set_uv2(Vector2(float(corners[i][1]) - centre, float(corners[i][3])))
		st.add_vertex(p)


func _on_ground(p: Vector2, lift: float) -> Vector3:
	if _deck != null:  # D-221
		return Vector3(p.x, _decks.height(_deck, p)[0] + lift, p.y)
	return Vector3(p.x, _field.sample(p.x, p.y) + lift, p.y)


# Round end of a strip (fills the gap where ways meet at an angle). No paint.
func _cap(st: SurfaceTool, c: Vector2, side: Vector2, radius: float, lift: float, along: float) -> void:
	var centre := _on_ground(c, lift)
	var fwd := side.orthogonal() * -1.0
	for i in 8:
		var a0 := TAU * i / 8.0
		var a1 := TAU * (i + 1) / 8.0
		for off: Vector2 in [Vector2.ZERO, Vector2(cos(a0), sin(a0)) * radius, Vector2(cos(a1), sin(a1)) * radius]:
			var v := centre if off == Vector2.ZERO else _on_ground(c + off, lift)
			st.set_color(Color(0, 0, 0, 0))
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v.x, v.z))
			st.set_uv2(Vector2(off.dot(side), along + off.dot(fwd)))
			st.add_vertex(v)


# --- vegetation --------------------------------------------------------------------------

func _remember_building(outline: PackedVector2Array, centre: Vector2, cls: String) -> void:
	var i := _houses.size()
	_houses.append([outline, centre, cls])
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in outline:
		lo = lo.min(p)
		hi = hi.max(p)
	for gz in range(floori(lo.y / STREET_GRID) - 1, floori(hi.y / STREET_GRID) + 2):
		for gx in range(floori(lo.x / STREET_GRID) - 1, floori(hi.x / STREET_GRID) + 2):
			var k := Vector2i(gx, gz)
			if not _bld_hash.has(k):
				_bld_hash[k] = []
			_bld_hash[k].append(i)


func _clear_of_roads(p: Vector2, r: float) -> bool:
	var pad := float(_veg.data.placement.clearance_road_m) + r
	for e: Array in _clear_hash.get(Vector2i(floori(p.x / STREET_GRID), floori(p.y / STREET_GRID)), []):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, e[0], e[1])) < float(e[2]) + pad:
			return false
	return true


# D-133: true if a prop of radius r at p would stand on a carriageway (kerb included). Only cars (and bikes, placed
# elsewhere) belong there - hydrants and trash used to land in the road at corners.
func _on_carriageway(p: Vector2, r: float) -> bool:
	for e: Array in _drive_hash.get(Vector2i(floori(p.x / STREET_GRID), floori(p.y / STREET_GRID)), []):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, e[0], e[1])) < float(e[2]) + r:
			return true
	return false


# True if `p` is on a road surface (carriageway + curb), which is where no building belongs. Unlike
# _clear_of_roads this adds no extra padding: buildings are allowed to sit right up against the kerb, they are
# just not allowed to stand in the street (D-111).
func _on_a_road(p: Vector2) -> bool:
	for e: Array in _clear_hash.get(Vector2i(floori(p.x / STREET_GRID), floori(p.y / STREET_GRID)), []):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, e[0], e[1])) < float(e[2]):
			return true
	return false


# True if over half of an outline's corners are standing on a road.
func _mostly_on_a_road(poly: PackedVector2Array) -> bool:
	if poly.is_empty():
		return false
	var on := 0
	for v: Vector2 in poly:
		if _on_a_road(v):
			on += 1
	return on * 2 > poly.size()



# D-224: does any part of this footprint stand on a carriageway (kerb included)?
func _on_carriageway_poly(poly: PackedVector2Array) -> bool:
	if _plan and _plan.over_poly(poly):  # D-227 under a bridge, in its ramp or bank
		return true
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var n := maxi(1, ceili(a.distance_to(b)))
		for k in n:
			if _on_carriageway(a.lerp(b, float(k) / n), 0.0):
				return true
	return _on_carriageway(_centre(poly), 0.0)


# D-224: the footprint moved off the road by up to max_shift_m, else cut back along the road; empty when too little is left.
func _off_carriageway(poly: PackedVector2Array) -> PackedVector2Array:
	var c := _centre(poly)
	for d: float in [1.0, 2.0, 3.0, 4.0, 5.0, 6.0]:
		for k in 16:
			var by := Vector2.from_angle(TAU * k / 16.0) * d
			var moved := PackedVector2Array()
			for p in poly:
				moved.append(p + by)
			if not _on_carriageway_poly(moved) and not _overlaps_built(moved, c):
				return moved
	return PackedVector2Array()


# Would this footprint stand in another building of the sources (other than the one round `own`)?
func _overlaps_built(poly: PackedVector2Array, own: Vector2) -> bool:
	for i: int in _bld_hash.get(Vector2i(floori(own.x / STREET_GRID), floori(own.y / STREET_GRID)), []):
		if not Geometry2D.intersect_polygons(poly, _houses[i][0]).is_empty():
			return true
	return false


func _clear_of_buildings(p: Vector2, r: float) -> bool:
	var pad := float(_veg.data.placement.clearance_building_m) + r
	for i: int in _bld_hash.get(Vector2i(floori(p.x / STREET_GRID), floori(p.y / STREET_GRID)), []):
		var poly: PackedVector2Array = _houses[i][0]
		if Geometry2D.is_point_in_polygon(p, poly):
			return false
		for j in poly.size():
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[j], poly[(j + 1) % poly.size()])) < pad:
				return false
	return true


func _in_map(p: Vector2) -> bool:
	return _cells.has(_grid.cell_of(Vector3(p.x, 0, p.y)))


# Adds one plant to its cell's list if the spot is on the map (and clear, when checked by the caller).
# yaw NAN = random; clutter = true puts it in the clutter list (data/art/clutter.json kinds).
func _plant(kind: String, rng: RandomNumberGenerator, p: Vector2, yaw := NAN, clutter := false, lift := -0.05,
		ignore_no_plant := false, scale_mult := 1.0) -> bool:
	if _water.is_water(p) or not _in_map(p):
		return false
	for c in _craters:
		if c.clears(p.x - c.map.x, p.y - c.map.y):
			return false
	if not _rail_line.clear(p, 1.5 if kind.begins_with("tree_") else 0.0):  # D-227
		return false
	for r in _no_plant if not ignore_no_plant else []:
		if r.has_point(p):
			return false
	if not clutter and not ignore_no_plant and _lots.on(p):  # D-227 N: nothing grows out of a car park but what it brings itself
		return false
	if _plan and not ignore_no_plant and _plan.refuses(kind, p, clutter):  # D-227 nothing grows through a bridge
		return false
	var cell: Dictionary = _cells[_grid.cell_of(Vector3(p.x, 0, p.y))]
	var b: VegetationBuilder = _clutter if clutter else _veg
	var variant := rng.randi_range(0, int(b.kinds[kind].meshes.size()) - 1)
	var sr := b.scale_range(kind)
	var entry := [kind, variant, _on_ground(p, lift), rng.randf() * TAU if is_nan(yaw) else yaw, rng.randf_range(sr.x, sr.y) * scale_mult]
	if clutter:
		cell.clutter.append(entry)
	else:
		cell.veg.append(entry)
		var far := _veg.far_style(kind)
		if far != "":
			_far_tree(cell.far_st, entry[2], far, float(entry[4]) / 10.0, rng)
	return true


# Low-detail tree for the far shell: a 6-sided double cone crown (~8-9 m tall at scale 1; conifers a tall narrow
# spire, D-098) on the vertex-coloured shell mesh (no extra draws). scale = tree height / 10 m.
func _far_tree(st: SurfaceTool, base: Vector3, style: String, scale: float, rng: RandomNumberGenerator) -> void:
	var bare := style == "bare"
	var cone := style == "cone"
	var r := (1.6 if bare else (1.5 if cone else 2.8)) * scale
	var mid := base + Vector3.UP * (5.5 if bare else (2.5 if cone else 5.0)) * scale
	var top := mid + Vector3.UP * (2.5 if bare else (7.0 if cone else 3.0)) * scale
	var bottom := base + Vector3.UP * (1.0 if cone else 1.5) * scale
	var col := (COLOR_FAR_TREE_BARE if bare else (COLOR_FAR_TREE * 0.75 if cone else COLOR_FAR_TREE)) * rng.randf_range(0.85, 1.1)
	var ring: Array[Vector3] = []
	for i in 6:
		var a := TAU * i / 6.0
		ring.append(mid + Vector3(cos(a), 0, sin(a)) * r)
	for i in 6:
		var a := ring[i]
		var b := ring[(i + 1) % 6]
		for tip: Vector3 in [top, bottom]:
			var out := ((a + b + tip) / 3.0 - mid).normalized()
			var tri := [tip, a, b] if (a - tip).cross(b - tip).dot(out) < 0.0 else [tip, b, a]
			for v: Vector3 in tri:
				st.set_color(col)
				st.set_normal(out)
				st.add_vertex(v)


# A tree kind from a vegetation.json tree_mixes entry (weights; "leafy" / "bare" = the generic kinds, D-098).
func _tree_kind(rng: RandomNumberGenerator, mix := "street") -> String:
	var weights: Dictionary = _veg.data.get("tree_mixes", {}).get(mix, {})
	if weights.is_empty():
		return "tree_bare" if rng.randf() < float(_veg.data.trees.bare_fraction) else "tree_leafy"
	var total := 0.0
	for k: String in weights:
		total += float(weights[k])
	var pick := rng.randf() * total
	for k: String in weights:
		pick -= float(weights[k])
		if pick <= 0.0:
			return "tree_" + k
	return "tree_leafy"


func _build_vegetation() -> int:
	var pl: Dictionary = _veg.data.placement
	var sw: Dictionary = _streets.data.sidewalk
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	# Street trees in the grass strip between curb and sidewalk. Session 12-11 (they read as ruled lines): each one
	# slides along the street and across the strip, the chance follows a slow noise so trees come in runs and gaps,
	# and sizes are mixed (vegetation.json natural_trees).
	var nt: Dictionary = _veg.data.get("natural_trees", {})
	var gaps := FastNoiseLite.new()
	gaps.seed = 4711
	gaps.frequency = 1.0 / float(nt.get("street_gap_scale_m", 70.0))
	var sz: Array = nt.get("street_size_mult", [1.0, 1.0])
	for idx in _ways.size():
		var w: Dictionary = _ways[idx]
		if w.has("bricks") or not (bool(w.drivable) and _streets.has_sidewalks(w.kind)):  # D-227 downtown has its own trees
			continue
		var off := float(w.half) + float(sw.parkway_m) * 0.5
		var carried := rng.randf() * float(pl.street_tree_spacing_m)
		for j in range(w.pts.size() - 1):
			var a: Vector2 = w.pts[j]
			var b: Vector2 = w.pts[j + 1]
			var length := a.distance_to(b)
			if length < 0.01:
				continue
			var dir := (b - a) / length
			var t := carried
			while t < length:
				for sgn: float in [-1.0, 1.0]:
					var along := t + rng.randf_range(-1.0, 1.0) * float(nt.get("street_jitter_along", 0.0)) * float(pl.street_tree_spacing_m)
					var across := off + rng.randf_range(-1.0, 1.0) * minf(float(nt.get("street_jitter_side_m", 0.0)), float(sw.parkway_m) * 0.5 - 0.3)
					var p := a + dir * along + dir.orthogonal() * sgn * across
					var chance := float(pl.street_tree_chance) * clampf(1.0 + gaps.get_noise_2d(p.x, p.y) * float(nt.get("street_gap_strength", 0.0)), 0.0, 1.6)
					if rng.randf() < chance and _in_map(p) and not _accurate.in_site(p) \
							and not _crossing(p, dir, idx, 3.0) and _clear_of_buildings(p, 1.0):
						_plant(_tree_kind(rng, "street"), rng, p, NAN, false, -0.05, false, rng.randf_range(float(sz[0]), float(sz[1])))
				t += float(pl.street_tree_spacing_m)
			carried = t - length
	# Yard trees and foundation bushes around houses.
	var ring: Array = pl.yard_tree_ring_m
	for h: Array in _houses:
		if h[2] != "house":
			continue
		var centre: Vector2 = h[1]
		var outline: PackedVector2Array = h[0]
		var n := 0 if _accurate.in_site(centre) else int(float(pl.yard_trees_per_house) + rng.randf())  # D-196 measured there
		for i in n:
			for attempt in 6:
				var a := rng.randf() * TAU
				var p := centre + Vector2(cos(a), sin(a)) * rng.randf_range(float(ring[0]), float(ring[1]))
				if _in_map(p) and _clear_of_roads(p, 1.0) and _clear_of_buildings(p, 1.5):
					_plant(_tree_kind(rng, "yard"), rng, p, NAN, false, -0.05, false, rng.randf_range(0.8, 1.2))
					if rng.randf() < float(nt.get("yard_cluster_chance", 0.0)):  # session 12-11: a small clump round it
						var cr: Array = nt.get("yard_cluster_r_m", [2.5, 5.0])
						for c in rng.randi_range(1, int(nt.get("yard_cluster_max", 2))):
							var q := p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(float(cr[0]), float(cr[1]))
							if _in_map(q) and _clear_of_roads(q, 1.0) and _clear_of_buildings(q, 1.5):
								_plant(_tree_kind(rng, "yard"), rng, q, NAN, false, -0.05, false, rng.randf_range(0.6, 1.1))
					break
		for i in int(pl.foundation_shrubs_per_house):
			var j := rng.randi_range(0, outline.size() - 1)
			var e0 := outline[j]
			var e1 := outline[(j + 1) % outline.size()]
			var p := e0.lerp(e1, rng.randf_range(0.15, 0.85))
			var out := (e1 - e0).normalized().orthogonal()
			if Geometry2D.is_point_in_polygon(p + out * 0.5, outline):
				out = -out
			p += out * float(pl.shrub_offset_m)
			if _in_map(p) and _clear_of_roads(p, 0.5):
				_plant(["shrub_a", "shrub_b", "shrub_c", _tree_kind(rng, "bush")][rng.randi_range(0, 3)], rng, p)
	# D-196 trees measured from LiDAR in the accurate sites: real spot, height and crown; narrow crowns are conifers.
	for t: Array in _accurate.trees:
		var p: Vector2 = t[0]
		if not _cells.has(_grid.cell_of(Vector3(p.x, 0, p.y))) or not _clear_of_buildings(p, 0.8):
			continue
		var kind := _tree_kind(rng, "conifer" if float(t[2]) < float(t[1]) * 0.2 else "street")
		var sr := _veg.scale_range(kind)
		_plant(kind, rng, p, NAN, false, -0.05, false, clampf(float(t[1]) / 10.0 / maxf((sr.x + sr.y) * 0.5, 0.1), 0.35, 2.2))
	# Scattered ground cover, stumps and fallen trunks.
	for c: Vector2i in _cells:
		var r := _grid.rect_of(c)
		for spec: Array in [["grass_clump", int(pl.grass_clumps_per_cell), 0.3], ["stump", int(pl.stumps_per_cell), 1.0],
				["dead_trunk", int(pl.dead_trunks_per_cell), 2.5]]:
			for i in int(spec[1]):
				var p := r.position + Vector2(rng.randf(), rng.randf()) * r.size
				if _clear_of_roads(p, spec[2]) and _clear_of_buildings(p, spec[2]):
					_plant(spec[0], rng, p)
	_build_nature(rng, pl)
	# Landmark plantings (map coords, e.g. data/landmarks/yanney_plants.json from the Yanney builder).
	for key: String in _landmarks:
		var file := str(_landmarks[key].get("plants_file", ""))
		if file == "":
			continue
		for e: Array in DataLoader.load_json(file).get("plants", []):
			var p := Vector2(float(e[1]), float(e[2]))
			var cover := bool(_veg.data.get("plants", {}).get(str(e[0]), {}).get("ground_cover", false))
			if _in_map(p) and _clear_of_roads(p, 1.0) and _clear_of_buildings(p, 1.0):
				_plant(str(e[0]), rng, p, NAN, false, 0.06 if cover else -0.05, cover or bool(_landmarks[key].get("plants_free", false)))  # D-219 Y: plants_free
	var total := 0
	for c: Vector2i in _cells:
		total += _cells[c].veg.size()
	return total


# D-098: patches of tall grass, wildflowers and bushes in open ground; reeds and cottonwoods / willows along the
# water; tree lines in landmark roughs (the country club: clumps between the holes, kept off greens, tees,
# fairways, bunkers and cart paths by keep_off_m).
func _build_nature(rng: RandomNumberGenerator, pl: Dictionary) -> void:
	if not pl.has("tall_grass_patches_per_cell"):
		return
	var size: Array = pl.patch_size
	var rad := float(pl.patch_radius_m)
	for c: Vector2i in _cells:
		var r := _grid.rect_of(c)
		for spec: Array in [["tall_grass", int(pl.tall_grass_patches_per_cell)], ["wildflowers", int(pl.flower_patches_per_cell)],
				["bush", int(pl.bush_patches_per_cell)]]:
			for i in int(spec[1]):
				var centre := r.position + Vector2(rng.randf(), rng.randf()) * r.size
				if not (_clear_of_roads(centre, rad) and _clear_of_buildings(centre, rad)):
					continue
				var n := rng.randi_range(int(size[0]), int(size[1])) / (3 if spec[0] == "bush" else 1)
				for k in maxi(n, 1):
					var p := centre + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * rad
					_plant(_tree_kind(rng, "bush") if spec[0] == "bush" else str(spec[0]), rng, p)
	var off: Array = pl.water_tree_offset_m
	for sp: Array in _water.shore_points():
		var at: Vector2 = sp[0]
		var out: Vector2 = sp[1]
		if not _in_map(at):
			continue
		if rng.randf() < float(pl.reed_chance_per_edge):
			var p: Vector2 = at + out * rng.randf_range(0.6, 2.0) + out.orthogonal() * rng.randf_range(-1.0, 1.0)
			if _clear_of_roads(p, 0.5) and _clear_of_buildings(p, 0.5):
				_plant("reeds", rng, p)
		if rng.randf() < float(pl.water_tree_chance_per_edge):
			var p: Vector2 = at + out * rng.randf_range(float(off[0]), float(off[1]))
			if _clear_of_roads(p, 1.5) and _clear_of_buildings(p, 2.0):
				_plant(_tree_kind(rng, "water"), rng, p)
	for rough: Array in _roughs:
		var spec: Dictionary = rough[0]
		var area := _landmark_rect(spec.rect, rough[1], rough[2])
		var clumps := roundi(area.size.x * area.size.y / 10000.0 * float(spec.clumps_per_hectare))
		var per: Array = spec.trees_per_clump
		for i in clumps:
			var centre := area.position + Vector2(rng.randf(), rng.randf()) * area.size
			for k in rng.randi_range(int(per[0]), int(per[1])):
				var p := centre + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * float(spec.clump_radius_m)
				if _in_map(p) and _off_paint(p, rough[3]) and _clear_of_roads(p, 1.5) and _clear_of_buildings(p, 2.0):
					_plant(_tree_kind(rng, str(spec.mix)), rng, p)


# --- clutter (D-044) ----------------------------------------------------------------------

# Yaw that turns a prop's local +X to point along v (x, z).
func _yaw_x(v: Vector2) -> float:
	return atan2(-v.y, v.x)


# Yaw that turns a prop's local +Z (car length) to point along v (x, z).
func _yaw_z(v: Vector2) -> float:
	return atan2(v.x, v.y)


# Street signs (D-070) for the intersections in this batch's cells, on a clear corner.
func _place_signs() -> void:
	var half_of := func(kind: String) -> float: return float(ROAD_WIDTHS.get(kind, 7.0)) * 0.5
	var clear := func(p: Vector2) -> bool: return _on_map_clear(p, 0.4) and _clear_of_roads(p, -0.6) and not _water.is_water(p)
	for x: Array in _crossings:
		var p: Vector2 = x[0]
		if not _in_map(p):
			continue
		var at := _signs.place(x, half_of, clear)
		if at.is_empty() or not _in_map(at[0]):
			continue
		_cells[_grid.cell_of(Vector3(at[0].x, 0, at[0].y))].signs.append([_on_ground(at[0], 0.0), at[1], x[1], at[2], x[4]])


func _on_map_clear(p: Vector2, r: float) -> bool:
	return _in_map(p) and _clear_of_buildings(p, r)


# Calls fn(point, direction, way index, way) every `spacing` metres along every way whose kind is in kinds
# (a kind "service" matches only alleys when alleys_only).
func _along_ways(kinds: Array, spacing: float, rng: RandomNumberGenerator, fn: Callable, alleys_only := false) -> void:
	for idx in _ways.size():
		var w: Dictionary = _ways[idx]
		if w.has("bricks") or not w.kind in kinds:  # D-227 downtown: main_street_things.gd
			continue
		if w.kind == "service" and alleys_only and w.surface != _streets.data.default_surface.alley:
			continue
		var carried := rng.randf() * spacing
		for j in range(w.pts.size() - 1):
			var a: Vector2 = w.pts[j]
			var b: Vector2 = w.pts[j + 1]
			var length := a.distance_to(b)
			if length < 0.01:
				continue
			var dir := (b - a) / length
			var t := carried
			while t < length:
				fn.call(a + dir * t, dir, idx, w)
				t += spacing
			carried = t - length


func _build_clutter() -> int:
	var pl: Dictionary = _clutter.data.placement
	var sw: Dictionary = _streets.data.sidewalk
	var rng := RandomNumberGenerator.new()
	rng.seed = 6868
	var count := [0]
	var put := func(kind: String, p: Vector2, yaw: float, r: float) -> bool:
		if _on_map_clear(p, r) and not _on_carriageway(p, r):
			count[0] += 1
			return _plant(kind, rng, p, yaw, true)
		return false
	# Power poles: alleys (middle of the alley edge) and streets (grass strip by the curb).
	var f1 := func(p: Vector2, dir: Vector2, idx: int, w: Dictionary) -> void:
		if rng.randf() > float(pl.pole_chance) or _crossing(p, dir, idx, 4.0):
			return
		var off := float(w.half) + (0.6 if w.kind == "service" else 0.7)
		var pp := p + dir.orthogonal() * off
		if put.call("power_pole", pp, _yaw_x(dir.orthogonal()), 0.2):  # D-147: remember the top for the wires
			var e: Array = _cells[_grid.cell_of(Vector3(pp.x, 0, pp.y))].clutter.back()
			var top: float = (_clutter.kinds.power_pole.meshes[int(e[1])] as Mesh).get_aabb().end.y * float(e[4])
			_pole_tops.append([idx, (e[2] as Vector3) + Vector3.UP * (top - float(_furniture.data.lines.attach_below_top_m))])
	_along_ways(pl.pole_kinds, float(pl.pole_spacing_m), rng, f1, true)
	# Street lamps on the bigger streets, both sides alternating.
	var side_flip := [1.0]
	var f2 := func(p: Vector2, dir: Vector2, idx: int, w: Dictionary) -> void:
		if _crossing(p, dir, idx, 3.0):
			return
		side_flip[0] = -side_flip[0]
		var side: Vector2 = dir.orthogonal() * float(side_flip[0])
		put.call("street_lamp", p + side * (float(w.half) + 0.6), _yaw_x(-side), 0.2)
	_along_ways(pl.lamp_kinds, float(pl.lamp_spacing_m), rng, f2)
	# Hydrants where streets meet.
	for c: Array in _corners:
		if rng.randf() < float(pl.hydrant_chance):
			var side: Vector2 = (c[1] as Vector2).orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
			put.call("hydrant", (c[0] as Vector2) + side * (float(c[3]) + 0.8), rng.randf() * TAU, 0.2)
	# Utility boxes in the grass strip.
	var f3 := func(p: Vector2, dir: Vector2, idx: int, w: Dictionary) -> void:
		if rng.randf() > float(pl.utility_box_chance) or _crossing(p, dir, idx, 3.0):
			return
		var side := dir.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
		put.call("utility_box", p + side * (float(w.half) + float(sw.parkway_m) * 0.5), _yaw_x(dir), 0.4)
	_along_ways(_streets.data.sidewalk_kinds, float(pl.utility_box_spacing_m), rng, f3)
	# Barriers: a few blocks across bigger streets (an old checkpoint).
	var f4 := func(p: Vector2, dir: Vector2, idx: int, w: Dictionary) -> void:
		if rng.randf() > float(pl.barrier_chance) or _crossing(p, dir, idx, 6.0):
			return
		var side := dir.orthogonal()
		var n := rng.randi_range(2, 4)
		for i in n:
			var off := (float(i) - (n - 1) * 0.5) * 1.9 + rng.randf_range(-0.3, 0.3)
			_plant_clutter_free(rng, "road_barrier", p + side * off + dir * rng.randf_range(-0.6, 0.6), _yaw_x(side) + rng.randf_range(-0.3, 0.3))
			count[0] += 1
	_along_ways(pl.barrier_kinds, float(pl.barrier_spacing_m), rng, f4)
	# Abandoned traffic (D-116): jams on the main roads - a line of cars in one or both lanes, skewed, the front one
	# often crashed; sometimes a bus.
	var f5 := func(p: Vector2, dir: Vector2, idx: int, w: Dictionary) -> void:
		if rng.randf() > float(pl.jam_chance):
			return
		for lane_side: float in ([1.0, -1.0] if rng.randf() < float(pl.jam_both_lanes_chance) else [1.0 if rng.randf() < 0.5 else -1.0]):
			var facing := dir * lane_side
			var lane := dir.orthogonal() * (float(w.half) * 0.45) * lane_side
			var at := p + lane
			var n := rng.randi_range(int(pl.jam_cars[0]), int(pl.jam_cars[1]))
			for i in n:
				var context := "crashed" if i == 0 and rng.randf() < float(pl.jam_crash_chance) else "traffic"
				var half_len := CAR_LENGTH * 0.5
				at += facing * half_len
				if not _on_a_road(at) or not _on_map_clear(at, 1.0):
					break
				var skew := rng.randf_range(-0.6, 0.6) if context == "crashed" else rng.randf_range(-float(pl.jam_skew), float(pl.jam_skew))
				if _car(rng, at, _yaw_z(facing) + skew, context) and rng.randf() < float(pl.loot_traffic_chance):
					_loot_spot(at, _yaw_z(facing) + skew, "car_trunk", "Car Trunk", Vector3(2.3, 1.7, 4.9))
				count[0] += 1
				at += facing * (half_len + rng.randf_range(float(pl.jam_gap_m[0]), float(pl.jam_gap_m[1])) - 4.6)
	_along_ways(pl.jam_kinds, float(pl.jam_spacing_m), rng, f5)
	# Car parks (D-116, D-227 N): between the lines of the lots; the aisles of the places that bring their own asphalt as before.
	count[0] += _lots.cars(self, rng, float(pl.loot_parking_chance))
	rng.seed = 6869
	for w: Dictionary in _ways:
		if w.get("service", "") != "parking_aisle":
			continue
		for j in range(w.pts.size() - 1):
			var a: Vector2 = w.pts[j]
			var b: Vector2 = w.pts[j + 1]
			var length := a.distance_to(b)
			if length < 1.0:
				continue
			var dir := (b - a) / length
			var t := float(pl.parking_stall_m) * 0.5
			while t < length:
				for side: float in [1.0, -1.0]:
					if rng.randf() > float(pl.parking_fill):
						continue
					var out := dir.orthogonal() * side
					var sp := a + dir * t + out * (float(w.half) + float(pl.parking_depth_m))
					if _on_map_clear(sp, 1.0) and _clear_of_roads(sp, 0.3) and _own_asphalt(sp):
						var yaw := _yaw_z(out * (1.0 if rng.randf() < 0.7 else -1.0)) + rng.randf_range(-0.08, 0.08)
						if _car(rng, sp, yaw, "parking") and rng.randf() < float(pl.loot_parking_chance):
							_loot_spot(sp, yaw, "car_trunk", "Car Trunk", Vector3(2.3, 1.7, 4.9))
						count[0] += 1
				t += float(pl.parking_stall_m)
	# Alley debris.
	var f6 := func(p: Vector2, dir: Vector2, idx: int, w: Dictionary) -> void:
		if rng.randf() > float(pl.alley_debris_chance):
			return
		var kinds: Array = pl.debris_kinds
		var side := dir.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
		put.call(kinds[rng.randi_range(0, kinds.size() - 1)], p + side * (float(w.half) + 0.4), rng.randf() * TAU, 0.0)
	_along_ways(["service"], float(pl.alley_debris_spacing_m), rng, f6, true)
	# Chain-link fence runs along alleys (panel + post every panel width), one collider per run.
	var panel_w: float = _clutter.kinds.fence_panel.meshes[0].get_aabb().size.x
	var f7 := func(p: Vector2, dir: Vector2, idx: int, w: Dictionary) -> void:
		if rng.randf() > float(pl.fence_chance):
			return
		var side := dir.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
		var start := p + side * (float(w.half) + float(pl.fence_offset_m))
		var n := int(float(pl.fence_run_m) * rng.randf_range(0.4, 1.0) / panel_w)
		var placed := 0
		for i in n:
			var c := start + dir * (panel_w * (i + 0.5))
			if not _on_map_clear(c, 0.3) or not _clear_of_roads(c, 0.0):
				break
			_plant("fence_panel", rng, c, _yaw_x(dir), true)
			_plant("fence_post", rng, start + dir * (panel_w * i), 0.0, true)
			placed += 1
		if placed > 0:
			_plant("fence_post", rng, start + dir * (panel_w * placed), 0.0, true)
			var mid := start + dir * (panel_w * placed * 0.5)
			if not _in_map(mid):
				return
			var cell: Dictionary = _cells[_grid.cell_of(Vector3(mid.x, 0, mid.y))]
			cell.clutter.append(["_box", 0, _on_ground(mid, 1.2), _yaw_x(dir), Vector3(panel_w * placed, 2.4, 0.1)])
			count[0] += placed * 2 + 1
	_along_ways(["service"], float(pl.fence_run_m), rng, f7, true)
	# Around houses: a car at the curb out front, trash cans by the curb, junk in the yard.
	var ring: Array = pl.house_debris_ring_m
	for h: Array in _houses:
		if h[2] != "house":
			continue
		var centre: Vector2 = h[1]
		var front := _nearest_street(centre, 40.0)
		if not front.is_empty():
			var q: Vector2 = front[0]
			var dir: Vector2 = front[1]
			var half: float = front[2]
			var to_house := (centre - q).normalized()
			if rng.randf() < float(pl.driveway_car_chance_per_house):  # D-116: in the driveway, not at the curb
				var edge := _house_edge(h[0], q)
				var toward := (q - edge).normalized()
				var cp := edge + toward * float(pl.driveway_offset_m) + toward.orthogonal() * rng.randf_range(-2.5, 2.5)
				var cy := _yaw_z(toward) + rng.randf_range(-0.08, 0.08) + (PI if rng.randf() < 0.5 else 0.0)
				if _on_map_clear(cp, 1.2) and _clear_of_roads(cp, 2.6):
					var sink := rng.randf() < float(pl.driveway_flat_chance)
					if _car(rng, cp, cy, "driveway", sink) and rng.randf() < float(pl.loot_car_chance):
						_loot_spot(cp, cy, "car_trunk", "Car Trunk", Vector3(2.3, 1.7, 4.9))
					count[0] += 1
			if rng.randf() < float(pl.porch_loot_chance):
				var door := _house_edge(h[0], q)
				var pp := door + (q - door).normalized() * 2.9  # D-118: past the steps / porch
				if _clear_of_roads(pp, 0.5) and _plant("cardboard_box", rng, pp, rng.randf() * TAU, true):
					_loot_spot(pp, 0.0, "porch", "Porch Package", Vector3(0.9, 0.8, 0.9))
			var tp := q + to_house * (half + 0.7) + dir * rng.randf_range(-3.0, 3.0)
			if rng.randf() < float(pl.trash_can_chance_per_house):
				if put.call("trash_can", tp, rng.randf() * TAU, 0.3) and rng.randf() < float(pl.loot_trash_chance):
					_loot_spot(tp, 0.0, "trash", "Trash Can", Vector3(0.9, 1.3, 0.9))
				if rng.randf() < 0.5:
					put.call("trashbag", q + to_house * (half + 0.9) + dir * rng.randf_range(-3.0, 3.0), rng.randf() * TAU, 0.3)
		var kinds: Array = pl.debris_kinds
		for i in int(float(pl.house_debris_per_house) + rng.randf()):
			var a := rng.randf() * TAU
			var p := centre + Vector2(cos(a), sin(a)) * rng.randf_range(float(ring[0]), float(ring[1])) * 1.6
			if _clear_of_roads(p, 0.3):
				var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
				if put.call(kind, p, rng.randf() * TAU, float(pl.clearance_building_m)) and kind in ["barrel", "cardboard_box"] \
						and rng.randf() < float(pl.loot_debris_chance):
					_loot_spot(p, 0.0, "junk_pile", "Barrel" if kind == "barrel" else "Cardboard Box", Vector3(0.9, 1.1, 0.9))
	return count[0]


# D-227 N: is p on the asphalt a place (tools/places) brings along?
func _own_asphalt(p: Vector2) -> bool:
	if _place_lots.is_empty():
		_place_lots = CarPads.place_lots()
	return _place_lots.any(func(q: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, q))


# Loot spot (D-056) at map point p: an invisible searchable box around a clutter prop, written into the cell as
# LootSpots/L<n> with a stable container_id c<x>_<z>_<n>. Capped per cell (placement.loot_spots_per_cell_max).
func _loot_spot(p: Vector2, yaw: float, table: String, label: String, size: Vector3) -> void:
	if not _in_map(p):  # D-227 N: a story scene at the very edge of the part that is built
		return
	var cell: Dictionary = _cells[_grid.cell_of(Vector3(p.x, 0, p.y))]
	if cell.loot.size() < int(_clutter.data.placement.loot_spots_per_cell_max):
		cell.loot.append([table, label, _on_ground(p, -0.05), yaw, size])


# Closest point on a building outline to q (the side facing the street).
func _house_edge(outline: PackedVector2Array, q: Vector2) -> Vector2:
	var best := outline[0]
	for i in outline.size():
		var e := Geometry2D.get_closest_point_to_segment(q, outline[i], outline[(i + 1) % outline.size()])
		if e.distance_squared_to(q) < best.distance_squared_to(q):
			best = e
	return best


func _add_loot_spots(c: Vector2i, root: Node3D, spots: Array) -> void:
	if spots.is_empty():
		return
	var holder := Node3D.new()
	holder.name = "LootSpots"
	root.add_child(holder)
	for i in spots.size():
		var s: Array = spots[i]
		var body := StaticBody3D.new()
		body.name = "L%d" % i
		body.collision_layer = 8  # interactable only: rays find it, nobody bumps into it
		body.collision_mask = 0
		body.set_script(LOOT_SCRIPT)
		body.set("container_id", "c%s_%d" % [_grid.key(c), i])
		body.set("display_name", s[1])
		body.set("loot_table", s[0])
		body.set("size", s[4])
		body.set("streamed", true)
		body.position = s[2]
		body.rotation.y = s[3]
		var col := CollisionShape3D.new()
		col.name = "Collider"
		body.add_child(col)
		holder.add_child(body)


# D-225: the cell's cars, the same way reskin_cars.tscn does it in finished cells.
func _plant_cars(root: Node3D, spots: Array) -> void:
	if _car_planter == null:
		_car_planter = CarPlanter.new(RoadLines.new())
	_car_planter.paving = GroundTris.new()  # D-227 N: the wheels stand on the road, not in it
	var paved := GroundTris.paving(root)
	for k: String in paved:
		_car_planter.paving.add(paved[k], k)
	root.set_meta(CarReskin.SPOTS, spots)
	root.set_meta(CarReskin.META, CarReskin.VERSION)
	_car_planter.plant(root, spots)


func _plant_clutter_free(rng: RandomNumberGenerator, kind: String, p: Vector2, yaw: float) -> void:
	if _in_map(p) and (kind == "road_barrier" or not _on_carriageway(p, 0.3)):  # checkpoint barriers block the road on purpose
		_plant(kind, rng, p, yaw, true)


# A spot for a car (D-225): place = "driveway" / "parking" / "traffic" / "crashed" / "lawn" / "story", flat = it has stood here long. CarPlanter keeps about half of
# the spots and picks body, state, colour and wear when the cell is finished. A few in driveways are under a tarp (clutter kind covered_car).
func _car(rng: RandomNumberGenerator, p: Vector2, yaw: float, place: String, flat := false) -> bool:
	if not _in_map(p) or not _rail_line.clear(p, 1.0):
		return false
	if place == "driveway" and rng.randf() < float(_clutter.data.placement.tarp_chance):
		return rng.randf() < 0.5 and _plant("covered_car", rng, p, yaw, true, -0.05)
	_cells[_grid.cell_of(Vector3(p.x, 0, p.y))].cars.append({"at": _on_ground(p, 0.0) + Vector3.UP * (_relay.road_over(p) if place in ["traffic", "crashed"] else 0.0), "yaw": yaw, "place": place, "flat": flat})
	return true


# [closest point, direction, half width, way index] on the nearest drivable non-alley street within max_d, or [].
func _nearest_street(p: Vector2, max_d: float) -> Array:
	var best: Array = []
	var best_d := max_d
	var g := Vector2i(floori(p.x / STREET_GRID), floori(p.y / STREET_GRID))
	for gz in range(g.y - 1, g.y + 2):
		for gx in range(g.x - 1, g.x + 2):
			for e: Array in _street_hash.get(Vector2i(gx, gz), []):
				var q := Geometry2D.get_closest_point_to_segment(p, e[1], e[2])
				var d := p.distance_to(q)
				if d < best_d:
					best_d = d
					best = [q, e[4], float(e[3]), int(e[0])]
	return best


# --- zombie spawns ------------------------------------------------------------------------

func _build_spawns(src: Dictionary) -> int:
	var n := 0
	var lo := _grid.area_rect(-SPAWN_EDGE_MARGIN).position
	var hi := _grid.area_rect(-SPAWN_EDGE_MARGIN).end
	for el: Dictionary in src.get("elements", []):
		var kind := str(el.get("tags", {}).get("highway", ""))
		if not kind in DRIVABLE:
			continue
		var carried := SPAWN_SPACING * 0.5
		var geom: Array = el.get("geometry", [])
		for i in range(geom.size() - 1):
			var a := _proj.to_local(float(geom[i].lat), float(geom[i].lon))
			var b := _proj.to_local(float(geom[i + 1].lat), float(geom[i + 1].lon))
			var length := a.distance_to(b)
			var t := carried
			while t < length:
				var p := a.lerp(b, t / length)
				if p.x > lo.x and p.y > lo.y and p.x < hi.x and p.y < hi.y and _in_map(p):
					var cell: Dictionary = _cells[_grid.cell_of(Vector3(p.x, 0, p.y))]
					var m := Marker3D.new()
					m.name = "Spawn%d" % cell.spawn_count
					m.position = _on_ground(p, 0.1)
					cell.spawns.add_child(m)
					cell.spawn_count += 1
					n += 1
				t += SPAWN_SPACING
			carried = t - length
	return n


# --- assembling ---------------------------------------------------------------------------

func _finish_cell(c: Vector2i, world: Node3D) -> void:
	var cell: Dictionary = _cells[c]
	var root: Node3D = cell.root
	var terrain := StaticBody3D.new()
	terrain.name = "Terrain"
	root.add_child(terrain)
	cell.terrain_st.generate_tangents()
	_add_mesh(terrain, "Mesh", cell.terrain_st, _mats.ground)
	_add_trimesh(terrain, cell.terrain_faces)
	_paint.add_cell(_grid.rect_of(c), root, _water.ground, float(_cfg.terrain_step_m))
	if not cell.bed_faces.is_empty():
		var bed := StaticBody3D.new()
		bed.name = "WaterBed"
		bed.collision_layer = BED_LAYER
		root.add_child(bed)
		_add_trimesh(bed, cell.bed_faces)
	_water.add_cell(_grid.rect_of(c), root, cell.far_st)
	if cell.b_count > 0 or not cell.b_faces.is_empty() or not cell.house_faces.is_empty():  # D-159 a water tower / mast can stand alone
		var buildings := StaticBody3D.new()
		buildings.name = "Buildings"
		root.add_child(buildings)
		for mi: MeshInstance3D in _building_meshes(cell):
			buildings.add_child(mi)
		_add_mesh(buildings, "Roofs", cell.roof_st, _mats.roof)
		if cell.has("skyline_st"):  # D-159 steeples, towers, silos
			_add_mesh(buildings, "Skyline", cell.skyline_st, _mats.roof)
		_add_trimesh(buildings, cell.b_faces, "Kept")
		_add_trimesh(buildings, cell.house_faces, "Houses")
	var surfaces: Array = cell.streets.keys()
	surfaces.sort()
	for id: String in surfaces:
		var st: SurfaceTool = cell.streets[id]
		st.generate_tangents()
		_add_mesh(root, "Street_" + id, st, _mats["street_" + id], false)
	_relay.bridges(root, cell, _grid.rect_of(c), _mats)  # D-221
	_tag_bridges(cell)
	if _rails:  # D-227
		_rails.sweep(cell)
	_veg.build_cell(root, cell.veg)
	_clutter.build_cell(root, cell.clutter)
	_signs.build_cell(root, cell.signs)
	if _rails:  # D-227
		_rails.add_cell(root, _grid.rect_of(c))
	_add_boundary(c, root)
	root.add_child(cell.spawns)
	_add_loot_spots(c, root, cell.loot)
	OpenHouse.add(root, cell.open_houses, _mats.trim)  # D-224
	root.set_meta(HouseSwap.META, HouseSwap.version)
	root.set_meta("porch_steps", 1)  # the houses bring the ramps over their steps along
	_relay.onto_decks(root)  # D-221
	root.set_meta(RoadRelay.META, RoadRelay.VERSION)  # built on the level bed: relay_roads must not lift it again
	_plant_cars(root, cell.cars)  # D-225
	_relay.far_bridges(cell.far_st, _grid.rect_of(c))  # D-227
	var far: Node3D = cell.far_root
	var mi := MeshInstance3D.new()
	mi.name = "Shell"
	mi.mesh = cell.far_st.commit()
	mi.material_override = _mats.far
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far.add_child(mi)
	if cell.has("skyline_far_st"):  # D-159 the cheap far silhouettes
		var sk := MeshInstance3D.new()
		sk.name = "SkylineFar"
		sk.mesh = (cell.skyline_far_st as SurfaceTool).commit()
		sk.material_override = _mats.far
		sk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		far.add_child(sk)
	world.add_child(root)  # in the tree so the navmesh parser sees global transforms


# D-227: names, warnings, marks and rust on the piers, abutments and ramp walls, with the pictures of wall_art.json.
func _tag_bridges(cell: Dictionary) -> void:
	for w: Array in _relay.bridge_walls:
		var key := Vector2(w[0].x, w[0].z)
		var roll := BuildingLooks.rand01(key, 227)
		var kind := "tag" if roll < 0.42 else ("mark" if roll < 0.52 else ("warn" if roll < 0.62 else ("mural" if roll > 0.93 and w[3] > 3.6 and w[4] > 7.0 else "")))
		if kind != "":
			var size: float = minf({"tag": 2.6, "mark": 1.1, "warn": 2.3, "mural": 7.0}[kind], (w[3] - 0.3) / float(_wall_art.data.kinds[kind].aspect))
			var along: float = (BuildingLooks.rand01(key, 228) - 0.5) * maxf(w[4] - size, 0.0)
			var up: float = 0.0 if kind == "mural" else minf(0.0, 1.5 - w[3] * 0.5)
			_wall_art._decal(cell, kind, key, w[0] + w[1] * along + Vector3.UP * up, w[1], w[2], 229, size)
		if w[3] > 2.6 and BuildingLooks.rand01(key, 230) < 0.7:
			_wall_art._decal(cell, "rust", key, w[0] + w[1] * (BuildingLooks.rand01(key, 231) - 0.5) * maxf(w[4] - 1.0, 0.0) + Vector3.UP * (w[3] * 0.5 - 1.3), w[1], w[2], 232)


# The drawn parts of a cell's generated buildings, except the flat roofs (they share "Roofs" with tractors and car spills).
func _building_meshes(cell: Dictionary) -> Array[MeshInstance3D]:
	var holder := Node3D.new()
	var looks: Array = cell.walls.keys()
	looks.sort()
	for look: String in looks:
		var st: SurfaceTool = cell.walls[look]
		st.generate_tangents()
		_add_mesh(holder, "Walls_" + look, st, _mats["wall_" + look])
	if cell.pitched_used:
		cell.pitched_st.generate_tangents()
		_add_mesh(holder, "PitchedRoofs", cell.pitched_st, _mats.pitched_roof)
	var vis := float(_looks.data.details.detail_visible_m)
	for i in 4:  # D-224
		(cell.fine_st[i] as SurfaceTool).index()
		_add_mesh(holder, "Fine%d" % i, cell.fine_st[i], _mats.trim, true, float(_looks.data.details.fine_visible_m))
	(cell.trim_st as SurfaceTool).index()  # D-218 a third less memory; the order of the triangles stays (porch_steps.gd)
	_add_mesh(holder, "Trim", cell.trim_st, _mats.trim)  # D-224 windows and doors: as far as the cell itself
	_add_mesh(holder, "Boards", cell.boards_st, _mats.boards, false, vis)
	_add_mesh(holder, "FlatRoofs", cell.roof_st if houses_only else cell.flat_st, _mats.roof)
	var out: Array[MeshInstance3D] = []
	for mi in holder.get_children():
		holder.remove_child(mi)
		out.append(mi)
	holder.free()
	return out


func _add_boundary(c: Vector2i, root: Node3D) -> void:
	var r := _grid.rect_of(c)
	var walls: Array = []
	if c.x == 0:
		walls.append([Vector3(r.position.x - 0.5, 0, r.get_center().y), Vector3(1, 0, r.size.y)])
	if c.x == _grid.cells_x - 1:
		walls.append([Vector3(r.end.x + 0.5, 0, r.get_center().y), Vector3(1, 0, r.size.y)])
	if c.y == 0:
		walls.append([Vector3(r.get_center().x, 0, r.position.y - 0.5), Vector3(r.size.x, 0, 1)])
	if c.y == _grid.cells_z - 1:
		walls.append([Vector3(r.get_center().x, 0, r.end.y + 0.5), Vector3(r.size.x, 0, 1)])
	if walls.is_empty():
		return
	var body := StaticBody3D.new()
	body.name = "Boundary"
	root.add_child(body)
	for w in walls:
		var p: Vector3 = w[0]
		var s: Vector3 = w[1]
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(s.x, 400.0, s.z)
		shape.shape = box
		shape.position = Vector3(p.x, _field.sample(p.x, p.z), p.z)
		body.add_child(shape)


static func nav_template() -> NavigationMesh:
	var template := NavigationMesh.new()
	template.cell_size = 0.25
	template.cell_height = 0.25
	template.agent_height = 1.75
	template.agent_radius = 0.5
	template.agent_max_climb = 0.25
	template.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	template.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	template.geometry_collision_mask = 0xFFFFFFFF & ~(BED_LAYER | WaterBuilder.SURFACE_LAYER | 8)  # no paths through water; loot spots (layer 4 only) are walk-through
	return template


# D-224 C: ground as rough as the bomb crater gives thousands of tiny polygons; no islands on its walls and a coarser fit (NavStep walks by the ground itself).
static func nav_rough(nm: NavigationMesh) -> void:
	nm.region_min_size = 6.0
	nm.detail_sample_distance = 12.0
	nm.detail_sample_max_error = 3.0


func _bake_navigation(world: Node3D, batch: Array[Vector2i]) -> int:
	var template := nav_template()
	var source := NavigationMeshSourceGeometryData3D.new()
	var maps := NavFaces.take_out(world)  # D-224 C: the crater's height map has empty corners the parser would choke on
	NavigationServer3D.parse_source_geometry_data(template, source, world)
	NavFaces.add(source, maps)
	var total := 0
	var done := 0
	for c: Vector2i in batch:
		var r := _grid.rect_of(c)
		var nm := template.duplicate() as NavigationMesh
		# border_size is trimmed off the bake box, so grow the box by it: tiles then meet exactly at the cell edge.
		nm.border_size = NAV_BORDER
		nm.edge_max_error = 1.0  # Godot: tile-aligned borders need <= 1.0
		nm.filter_baking_aabb = AABB(Vector3(r.position.x - NAV_BORDER, -200.0, r.position.y - NAV_BORDER),
			Vector3(r.size.x + NAV_BORDER * 2.0, 400.0, r.size.y + NAV_BORDER * 2.0))
		if _far_holes.any(func(h: Rect2) -> bool: return h.intersects(r)):
			nav_rough(nm)
		NavigationServer3D.bake_from_source_geometry_data(nm, source)
		var region := NavigationRegion3D.new()
		region.name = "Navigation"
		region.navigation_mesh = nm
		_cells[c].root.add_child(region)
		total += nm.get_polygon_count()
		done += 1
		if done % 10 == 0:
			print("CELLS: navmesh %d/%d cells, %d polygons so far" % [done, batch.size(), total])
	return total


# D-214: roads, sidewalks, curbs and paint become solid as drawn (the same function solidify_cells.gd runs on saved cells),
# after the navmesh: that stays baked on the plain terrain, whose collider is replaced here.
func _make_solid(batch: Array[Vector2i]) -> void:
	var paving := {}
	for c: Vector2i in _cells:
		paving[c] = GroundTris.paving(_cells[c].root)
	for c: Vector2i in batch:
		var around: Array = []
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if (dx != 0 or dz != 0) and paving.has(c + Vector2i(dx, dz)):
					around.append(paving[c + Vector2i(dx, dz)])
		SolidGround.new().apply(_cells[c].root, _grid.rect_of(c), float(_cfg.terrain_step_m), around, _streets.data.solid)
		PorchSteps.apply(_cells[c].root, around)


# D-133: takes every non-car clutter instance standing on a carriageway out of a saved cell (and the collider and
# loot spot at the same spot), saves the cell if anything changed. Returns how many props were taken out.
func _fix_road_clutter(path: String) -> int:
	if not ResourceLoader.exists(path):
		return 0
	var root := (load(path) as PackedScene).instantiate() as Node3D
	var holder := root.get_node_or_null("Clutter")
	var gone: Array[Vector2] = []
	if holder:
		for mmi in holder.get_children():
			if not mmi is MultiMeshInstance3D:
				continue
			var nm := str(mmi.name)
			if nm.begins_with("car_") or nm.begins_with("covered_car") or nm.begins_with("road_barrier"):
				continue
			var mm: MultiMesh = (mmi as MultiMeshInstance3D).multimesh
			var keep: Array[Transform3D] = []
			for i in mm.instance_count:
				var xf: Transform3D = mm.get_instance_transform(i)
				var w := (mmi as Node3D).transform * xf.origin
				var r := maxf(mm.mesh.get_aabb().size.x, mm.mesh.get_aabb().size.z) * xf.basis.get_scale().x * 0.5
				if _on_carriageway(Vector2(w.x, w.z), minf(r, 0.5)):
					gone.append(Vector2(w.x, w.z))
				else:
					keep.append(xf)
			if keep.size() == mm.instance_count:
				continue
			mm.instance_count = 0  # can't shrink a filled buffer in place
			mm.instance_count = keep.size()
			for i in keep.size():
				mm.set_instance_transform(i, keep[i])
			if keep.is_empty():
				mmi.visible = false
		var colliders := holder.get_node_or_null("Colliders")
		if colliders and not gone.is_empty():
			for shape in colliders.get_children():
				var sp := (shape as Node3D).position
				for g: Vector2 in gone:
					if Vector2(sp.x, sp.z).distance_to(g) < 0.5:
						shape.free()
						break
	var loot := root.get_node_or_null("LootSpots")
	if loot and not gone.is_empty():
		for spot in loot.get_children():
			var lp := (spot as Node3D).position
			for g: Vector2 in gone:
				if Vector2(lp.x, lp.z).distance_to(g) < 0.5:
					spot.free()
					break
	var n := gone.size()
	if n > 0:
		_save_scene(root, path)
	root.free()
	return n


# D-134: swap a saved cell's Terrain/Mesh for the freshly built (sunk) one; returns 1 if the cell was re-saved.
func _fix_road_ground(c: Vector2i, path: String) -> int:
	if not ResourceLoader.exists(path):
		return 0
	var root := (load(path) as PackedScene).instantiate() as Node3D
	if root.has_meta(SolidGround.META):  # D-214: its ground is cut out under the paving, nothing to sink
		root.free()
		return 0
	var mi := root.get_node_or_null("Terrain/Mesh") as MeshInstance3D
	var st: SurfaceTool = _cells[c].terrain_st
	st.generate_tangents()
	var mesh := st.commit()
	var n := 0
	if mi and mesh.get_surface_count() > 0:
		mi.mesh = mesh
		n = 1 - _save_scene(root, path)
	root.free()
	return n


func _save_scene(root: Node, path: String) -> int:
	_set_owner(root, root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, path, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("CELLS: saving %s failed (%d)" % [path, err])
		return 1
	return 0


# --- helpers ----------------------------------------------------------------------------

func _add_mesh(parent: Node, node_name: String, st: SurfaceTool, mat: Material, shadows := true, visible_m := 0.0) -> void:
	var mesh := st.commit()
	if mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if visible_m > 0.0:
		mi.visibility_range_end = visible_m
		mi.visibility_range_end_margin = 20.0
	parent.add_child(mi)


func _add_trimesh(body: StaticBody3D, faces: PackedVector3Array, called := "") -> void:
	if faces.is_empty():
		return
	var shape := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	concave.backface_collision = true
	concave.set_faces(faces)
	shape.shape = concave
	if called != "":
		shape.name = called
	body.add_child(shape)


func _set_owner(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		_set_owner(c, owner_node)


func _finish(message: String) -> void:
	print(message)
	await get_tree().create_timer(20.0).timeout
	get_tree().quit()
