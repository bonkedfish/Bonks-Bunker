# SeasonDirector — "Season" node added by Main (group "season", same path on every peer) (D-161).
# The season is a world setting: the host picks it from the pause menu (request_season), it is saved with the world
# (SaveDirector sub-director "season") and sent to everyone (on change and to each peer that joins). Every peer then
# blends the global shader values of shaders/season.gdshaderinc toward the season's numbers (data/art/seasons.json)
# over blend_s - presentation only, nothing in the gameplay rules reads it. While there is snow the
# cars' materials get the snow overlay as their next pass (none in summer, so it costs nothing; roofs have it in their own shader, D-224), and a Footprints child
# leaves a decal trail behind each player.
# D-224: set_weather_cover(): snow or ash that fell in the weather lies over whatever the season has (the thicker one shows); lying() = both together (Footprints).
# Depends on: DataLoader, data/art/seasons.json, shaders/snow_overlay.gdshader, Footprints, shaders/house_roof.gdshader.
class_name SeasonDirector
extends Node

const DATA_PATH := "res://data/art/seasons.json"
const KEYS := ["autumn", "leaf_drop", "snow", "freeze"]

var season := "summer"
var values := {"autumn": 0.0, "leaf_drop": 0.0, "snow": 0.0, "freeze": 0.0}  # now, blended

var _d: Dictionary
var _target: Dictionary = {}
var _overlay: ShaderMaterial
var _fallen := 0.0            # D-224 weather snow / ash on the ground
var _fallen_color := Color.WHITE
var _snowed := false
var _look_in := 0.0
var _cars: Array[Material] = []  # wearing the overlay now
var _seen := {}                  # cells looked through since it began to lie
var _white := Color.WHITE     # the season's own snow
var _sent := Vector4(-1, -1, -1, -1)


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
	_white = Color(sc[0], sc[1], sc[2])
	for k: String in KEYS:
		values[k] = float(_target[k])
		RenderingServer.global_shader_parameter_set(k, values[k])
	_overlay = ShaderMaterial.new()
	_overlay.shader = load("res://shaders/snow_overlay.gdshader")
	_apply_overlay()
	var fp := Footprints.new()
	fp.name = "Footprints"
	add_child(fp)
	NetState.on_join(self, _on_peer_connected)  # D-221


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
		if k != "snow":
			RenderingServer.global_shader_parameter_set(k, values[k])
	_send_snow()
	if _snowed:
		_snow_cars(delta)
	elif not _seen.is_empty():
		_seen.clear()


# D-224: amount 0..1 of what the weather dropped and its colour (WeatherDirector, whenever it changes).
func set_weather_cover(amount: float, color: Color) -> void:
	_fallen = amount
	_fallen_color = color


# How much lies on the ground now, the season's and the weather's.
func lying() -> float:
	return maxf(float(values.snow), _fallen)


# Only when it moved: a global shader value is an upload.
func _send_snow() -> void:
	var most := lying()
	var c := _white.lerp(_fallen_color, clampf(_fallen / maxf(float(values.snow) + _fallen * 0.5, 0.001), 0.0, 1.0))
	var now := Vector4(snappedf(most, 0.002), snappedf(c.r, 0.004), snappedf(c.g, 0.004), snappedf(c.b, 0.004))
	if now == _sent:
		return
	if now.x != _sent.x:
		RenderingServer.global_shader_parameter_set("snow", now.x)
	RenderingServer.global_shader_parameter_set("snow_color", Vector3(c.r, c.g, c.b))
	_sent = now
	_apply_overlay()


func _apply_overlay() -> void:
	var on := lying() > 0.001
	if on != _snowed:
		_snowed = on
		_look_in = 0.0
		if not on:
			for m: Material in _cars:
				m.next_pass = null
			_cars.clear()


# D-224: snow (or ash) on the cars too: their materials are shared per model, so a handful of them take the same overlay while it lies. New cells every 2 s.
func _snow_cars(delta: float) -> void:
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = 2.0
	var streamer := get_tree().get_first_node_in_group("world_streamer")
	for cell: Node in streamer.near_loaded.values() if streamer else get_tree().get_nodes_in_group("snow_cells"):
		var id := cell.get_instance_id()
		var clutter := cell.get_node_or_null("Clutter")
		if clutter == null or _seen.has(id):
			continue
		_seen[id] = true
		for n: Node in clutter.get_children():
			if not n is MultiMeshInstance3D or not (_d.snow_on as Array).any(func(p: String) -> bool: return str(n.name).begins_with(p)):
				continue
			var mesh := (n as MultiMeshInstance3D).multimesh.mesh
			for i in mesh.get_surface_count():
				var m := mesh.surface_get_material(i) as BaseMaterial3D
				if m and m.next_pass == null and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
					m.next_pass = _overlay
					_cars.append(m)
