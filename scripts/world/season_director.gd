# SeasonDirector — "Season" node added by Main (group "season", same path on every peer) (D-161).
# The season is a world setting: the host picks it from the pause menu (request_season), it is saved with the world
# (SaveDirector sub-director "season") and sent to everyone (on change and to each peer that joins). Every peer then
# blends the global shader values of shaders/season.gdshaderinc toward the season's numbers (data/art/seasons.json)
# over blend_s - presentation only, nothing in the gameplay rules reads it. While there is snow the shared pitched
# roof material gets the snow overlay as its next pass (none in summer, so it costs nothing), and a Footprints child
# leaves a decal trail behind each player.
# Depends on: DataLoader, data/art/seasons.json, shaders/snow_overlay.gdshader, Footprints, the baked cell materials.
class_name SeasonDirector
extends Node

const DATA_PATH := "res://data/art/seasons.json"
const PITCHED_ROOF := "res://world/generated/cells/materials/pitched_roof.tres"
const KEYS := ["autumn", "leaf_drop", "snow", "freeze"]

var season := "summer"
var values := {"autumn": 0.0, "leaf_drop": 0.0, "snow": 0.0, "freeze": 0.0}  # now, blended

var _d: Dictionary
var _target: Dictionary = {}
var _roof: Material
var _overlay: ShaderMaterial


func _ready() -> void:
	add_to_group("season")
	_d = DataLoader.load_json(DATA_PATH)
	season = str(_d.get("default", "summer"))
	_target = _d.seasons[season]
	var ac: Array = _d.autumn_colors
	for i in 3:
		var c: Array = ac[i]
		RenderingServer.global_shader_parameter_set(["autumn_a", "autumn_b", "autumn_c"][i], Vector3(c[0], c[1], c[2]))
	var st: Array = _d.autumn_straw
	RenderingServer.global_shader_parameter_set("autumn_straw", Vector3(st[0], st[1], st[2]))
	var sc: Array = _d.snow_color
	RenderingServer.global_shader_parameter_set("snow_color", Vector3(sc[0], sc[1], sc[2]))
	for k: String in KEYS:
		values[k] = float(_target[k])
		RenderingServer.global_shader_parameter_set(k, values[k])
	_overlay = ShaderMaterial.new()
	_overlay.shader = load("res://shaders/snow_overlay.gdshader")
	if ResourceLoader.exists(PITCHED_ROOF):
		_roof = load(PITCHED_ROOF)
	_apply_overlay()
	var fp := Footprints.new()
	fp.name = "Footprints"
	add_child(fp)
	multiplayer.peer_connected.connect(_on_peer_connected)


# Pause menu (host): ask for a season; the host checks it is a real one and tells everyone.
@rpc("any_peer", "call_local", "reliable")
func request_season(new_season: String) -> void:
	if not multiplayer.is_server() or not _d.seasons.has(new_season):
		return
	_set_season.rpc(new_season)


func next_season() -> String:
	var order: Array = _d.order
	return str(order[(order.find(season) + 1) % order.size()])


func host_save_state() -> Dictionary:
	return {"season": season}


func host_load_state(state: Dictionary) -> void:
	var s := str(state.get("season", _d.get("default", "summer")))
	if _d.seasons.has(s):
		_set_season.rpc(s)


func _on_peer_connected(peer: int) -> void:
	if multiplayer.is_server():
		_set_season.rpc_id(peer, season)


@rpc("authority", "call_local", "reliable")
func _set_season(new_season: String) -> void:
	if not _d.seasons.has(new_season):
		return
	season = new_season
	_target = _d.seasons[season]


func _process(delta: float) -> void:
	var step := delta / maxf(float(_d.blend_s), 0.01)
	for k: String in KEYS:
		var v: float = values[k]
		var t := float(_target[k])
		if is_equal_approx(v, t):
			continue
		values[k] = move_toward(v, t, step)
		RenderingServer.global_shader_parameter_set(k, values[k])
		if k == "snow":
			_apply_overlay()


func _apply_overlay() -> void:
	if _roof == null:
		return
	var want: Material = _overlay if float(values.snow) > 0.001 else null
	if _roof.next_pass != want:
		_roof.next_pass = want
