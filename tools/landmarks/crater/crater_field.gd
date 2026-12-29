# CraterField - D-224 C: the field the bomb crater lies in, as the map builder sees it: heights from the elevation file with the roads' even bed (so the crater's
# outer line fits the map cells to the millimetre), the scorched layer's material, and the check that data/map/landmarks.json agrees with the shape.
# Tool time only. Depends on: HeightField, TiffReader, MapProjection, road_net.gd, road_grade.gd, bridge_decks.gd.
extends RefCounted

const RoadNet := preload("res://tools/map_import/road_net.gd")
const RoadGrade := preload("res://tools/map_import/road_grade.gd")
const BridgeDecks := preload("res://tools/map_import/bridge_decks.gd")


# (x, z from the crater's middle) -> height over the crater's origin. An invalid Callable without the elevation file.
static func natural(map: Vector2) -> Callable:
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var proj := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon))
	var path := str(cfg.elevation_path)
	var meta := DataLoader.load_json(path + ".json")
	if meta.is_empty() or not FileAccess.file_exists(path):
		return Callable()
	var tif := TiffReader.read_f32(FileAccess.get_file_as_bytes(path))
	if tif.has("error"):
		return Callable()
	var field := HeightField.new(tif.width, tif.height, tif.values, meta.bbox, proj)
	var y0 := snappedf(field.sample(map.x, map.y), 0.001)
	var src := DataLoader.load_json(str(cfg.source_path))
	var streets := DataLoader.load_json("res://data/art/streets.json")
	var ways := RoadNet.read(src, proj)
	var walk_m := float(streets.sidewalk.parkway_m) + float(streets.sidewalk.width_m)
	var decks := BridgeDecks.new(ways, field.sample, streets.bridges, 4.0, streets.sidewalk_kinds, walk_m)
	field.grade = RoadGrade.new(ways, field.sample, streets.grade, streets.sidewalk_kinds, walk_m, Rect2(map, Vector2.ZERO).grow(400.0), decks)
	return func(x: float, z: float) -> float: return field.sample(map.x + x, map.y + z) - y0


# The burnt layer over the field's ground, soft at its edge.
static func paint() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ground_paint.gdshader")
	m.set_shader_parameter("albedo_tex", load("res://assets/textures/dirt/albedo.jpg"))
	m.set_shader_parameter("normal_tex", load("res://assets/textures/dirt/normal.jpg"))
	m.set_shader_parameter("has_normal", true)
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.02
	n.fractal_octaves = 3
	var img := n.get_seamless_image(256, 256)
	img.generate_mipmaps()
	m.set_shader_parameter("noise_tex", ImageTexture.create_from_image(img))
	m.set_shader_parameter("tint", Color(0.30, 0.31, 0.33))
	m.set_shader_parameter("tile_m", 3.0)
	m.set_shader_parameter("edge_m", 26.0)
	m.set_shader_parameter("noise_m", 23.0)
	m.set_shader_parameter("breakup", 1.0)
	return m


# What is wrong with the landmark's entry, [] = nothing.
static func check(lm: Dictionary, shape: CraterShape) -> PackedStringArray:
	var out := PackedStringArray()
	if lm.is_empty():
		out.append("bomb_crater is not in data/map/landmarks.json")
		return out
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	var at := MapProjection.new(float(cfg.center_lat), float(cfg.center_lon)).to_local(float(lm.lat), float(lm.lon))
	if at.distance_to(shape.map) > 0.0005:
		out.append("landmarks.json has it at %s, the shape at %s" % [at, shape.map])
	var want := shape.rects()
	if JSON.stringify(want) != JSON.stringify(lm.get("ground_holes", [])):
		out.append("landmarks.json ground_holes are not the shape's (run with --rects)")
	return out


static func rows_text(shape: CraterShape) -> String:
	var rows := PackedStringArray()
	for r: Array in shape.rects():
		rows.append("[%d, %d, %d, %d]" % r)
	return "\"ground_holes\": [%s]" % ", ".join(rows)
