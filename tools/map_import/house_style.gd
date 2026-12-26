# HouseStyle - D-218: how one generated building looks: paint and cladding number for the wall shader, trim, shutters, window type,
# door, porch, roof. Always the same for the same footprint centre. Numbers: data/art/house_styles.json.
# Offline map import only. Depends on: BuildingLooks (rand01), DataLoader.
class_name HouseStyle
extends RefCounted

static var data: Dictionary = {}


static func load_data() -> Dictionary:
	if data.is_empty():
		data = DataLoader.load_json("res://data/art/house_styles.json")
	return data


# wall_kind: 1 siding, 2 brick, 3 masonry, 0 plain (building_looks.json "kind").
static func of(centre: Vector2, wall_kind: int) -> Dictionary:
	var d := load_data()
	var r := func(salt: int) -> float: return BuildingLooks.rand01(centre, salt)
	var clad: int = [0, 0, 1, 1, 2, 3, 3, 0][int(r.call(201) * 7.99)] if wall_kind == 1 else int(r.call(201) * 3.99)
	var more := int(r.call(202) * 3.99)  # bits: 1 brick skirt (siding) / whitewash (brick), 2 other cladding in the gable
	if wall_kind == 1 and (more & 1) == 1 and r.call(203) < 0.4:
		more &= 2
	var number := int(r.call(204) * 15.99) + 16 * (clad + 4 * more)
	var win := "standard"
	var x: float = r.call(205)
	for id: String in d.window_types:
		x -= float(d.window_types[id].share)
		if x <= 0.0:
			win = id
			break
	var bars: Array = d.window_types[win].bars
	var kind_x: float = r.call(207)
	var roof_kind := 0
	for i in (d.roof_kinds as Array).size():
		kind_x -= float(d.roof_kinds[i])
		if kind_x <= 0.0:
			roof_kind = i
			break
	return {"number": number, "win": win, "bars": int(bars[int(r.call(206) * bars.size()) % bars.size()]), "roof_kind": roof_kind,
		"trim": pick(d.trims, r.call(208)), "shutters": pick(d.shutters, r.call(209)) if r.call(210) < float(d.shutter_chance) and win != "slider" else null,
		"door": 4 + int(r.call(211) * 2.99), "porch": int(r.call(212) * 2.99), "wide_porch": r.call(213) < float(d.wide_porch_chance),
		"post": int(r.call(214) * 2.99), "roof": pick(d.roofs, r.call(215)), "rail": r.call(216) < 0.7}


# The number as the wall mesh's COLOR.g: a little over n / 255, so that it survives 8 bits whichever way it is rounded.
static func green(number: int) -> float:
	return (number + 0.25) / 255.0


# D-218 what a wall looks like from far away (linear, for the far shells' vertex colours): its paint with the shader's average wear.
static func far_wall(wall_kind: int, number: int) -> Color:
	var id: String = ["siding", "siding", "brick", "masonry"][wall_kind]
	var c: Array = load_data().paints[id][number & 15]
	return Color(c[0], c[1], c[2]).srgb_to_linear() * float(data.far_shade[id])


static func pick(list: Array, x: float) -> Color:
	var c: Array = list[mini(int(x * list.size()), list.size() - 1)]
	return Color(c[0], c[1], c[2])
