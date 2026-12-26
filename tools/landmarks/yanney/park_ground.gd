# ParkGround - D-219: the height of the ground as the map cells draw it, from data/landmarks/yanney_ground.json (tools/yanney/ground_grid.py), so the Yanney
# landmarks can lay paths, beds and stones on it. After changing a pad in landmarks.json: ground_grid.py, then the landmarks, then the cells. Tool time only.
# Depends on: DataLoader.
extends RefCounted

var d: Dictionary
var origin := Vector2.ZERO  # map position of the landmark that asks
var zero := 0.0             # its height


func _init(key: String) -> void:
	d = DataLoader.load_json("res://data/landmarks/yanney_ground.json")
	var lm: Dictionary = DataLoader.load_json("res://data/map/landmarks.json")[key]
	var cfg := DataLoader.load_json("res://data/map/import_config.json")
	origin = MapProjection.new(float(cfg.center_lat), float(cfg.center_lon)).to_local(float(lm.lat), float(lm.lon))
	zero = float(d.zero[key])


# Height of the drawn ground at a point of the landmark (local metres), relative to its zero.
func y(lx: float, lz: float) -> float:
	var s := float(d.step)
	var fx := (lx + origin.x - float(d.x0)) / s
	var fz := (lz + origin.y - float(d.z0)) / s
	var i := clampi(floori(fx), 0, int(d.nx) - 2)
	var j := clampi(floori(fz), 0, int(d.nz) - 2)
	var u := fx - i
	var v := fz - j
	var a := _at(i, j)
	var c := _at(i + 1, j + 1)
	if u > v:
		var b := _at(i + 1, j)
		return a + (b - a) * u + (c - b) * v - zero
	var e := _at(i, j + 1)
	return a + (c - e) * u + (e - a) * v - zero


func _at(i: int, j: int) -> float:
	return float(d.y[j * int(d.nx) + i])


# Water level at a point (local), or NAN on land; the lake is level.
func water(lx: float, lz: float) -> float:
	var w = d.water[roundi((lz + origin.y - float(d.z0)) / float(d.step)) * int(d.nx) + roundi((lx + origin.x - float(d.x0)) / float(d.step))]
	return NAN if w == null else float(w) - zero
