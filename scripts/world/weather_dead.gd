# WeatherDead — D-224 W the zombies in the weather (child of WeatherDirector, every peer). A few of them a tick: is this one outside? In a radiation storm it then
# walks and runs faster (Zombie.storm_speed, on every PC, because the nearest player's PC runs it), takes less damage (host) and glows (the nearest glow_max bodies
# carry the char_weather overlay with its `glow` value: no new material, one more draw each); in acid rain the host lets it lose a little health, never the last third.
# When it is over everything is put back. Bosses fight indoors by their own rules and are left alone. Tuning: data/tuning/weather_hazards.json.
# Depends on: WeatherDirector (parent), HazardRules, Zombie (group "hittable": net_enemy, net_active, storm_speed, health), shaders/char_weather.gdshader.
class_name WeatherDead
extends Node

const PER_TICK := 4
const NEAR_M := 150.0

static var storming := false

var _t: Dictionary
var _w: WeatherDirector
var _list: Array[Node] = []
var _next := 0
var _touched := {}       # zombie -> outside share now (0 or 1)
var _acid_at := {}       # host: zombie -> ms of its last acid step
var _glow := {}          # zombie -> its meshes with the overlay
var _glow_in := 0.0
var _mat: ShaderMaterial
var _level := 0.0


# Host: the most a runner's PC may have made one faster (it can know of the storm a moment before or after the host).
static func top_speed() -> float:
	return float(HazardRules.tuning().rad.zombies.speed) if storming else 1.0


func _ready() -> void:
	_t = HazardRules.tuning()
	_w = get_parent()


func _physics_process(delta: float) -> void:
	var rad := _w.air[1]
	var acid := _w.air[0]
	storming = rad > 0.0
	if rad <= 0.02 and acid <= 0.02:
		if not _touched.is_empty() or not _glow.is_empty():
			_let_go()
		return
	if _next >= _list.size():
		_next = 0
		_list = get_tree().get_nodes_in_group("hittable").filter(func(z: Node) -> bool: return "storm_speed" in z and not bool(z.def.get("boss", false)))
	var host := multiplayer.has_multiplayer_peer() and multiplayer.is_server()
	for i in mini(PER_TICK, _list.size() - _next):
		var z: Variant = _list[_next]
		_next += 1
		if not is_instance_valid(z) or not z.net_active or z.health.is_dead():
			continue
		_one(z, rad, acid, host)
	_glow_in -= delta
	if _glow_in <= 0.0:
		_glow_in = 0.4
		_pick_glow(rad)
	_level = move_toward(_level, rad, delta)
	var beat := 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.003)
	for z: Variant in _glow:
		for m: Variant in _glow[z]:
			if is_instance_valid(m):
				(m as MeshInstance3D).set_instance_shader_parameter("glow", _level * beat)


func _one(z: Node, rad: float, acid: float, host: bool) -> void:
	var out := _w.is_outside(z.global_position)
	_touched[z] = 1.0 if out else 0.0
	var by := HazardRules.rad_zombie(rad if out else 0.0, _t)
	z.storm_speed = by.x
	if not host:
		return
	z.health.damage_mult = by.y
	var now := Time.get_ticks_msec()
	var was := int(_acid_at.get(z, now))
	_acid_at[z] = now
	if out and acid > 0.02 and now > was:
		var hurt := HazardRules.acid_on_zombie(acid, minf((now - was) / 1000.0, 3.0), z.health.current, z.health.max_health, _t)
		if hurt > 0.0:
			z.health.current -= hurt  # no blood, no stagger, no scream: it only smokes


# The nearest ones outside glow.
func _pick_glow(rad: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var want: Array = []
	if cam and rad > 0.05:
		var far := float(_t.rad.zombies.glow_m)
		for z: Variant in _touched:
			if is_instance_valid(z) and z.net_active and _touched[z] > 0.0 and z.global_position.distance_squared_to(cam.global_position) < far * far:
				want.append(z)
		if want.size() > int(_t.rad.zombies.glow_max):
			var eye := cam.global_position
			want.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(eye) < b.global_position.distance_squared_to(eye))
			want.resize(int(_t.rad.zombies.glow_max))
	for z: Variant in _glow.keys():
		if not is_instance_valid(z) or not want.has(z):
			_unglow(z)
	for z: Node in want:
		if not _glow.has(z):
			_glow[z] = _put_on(z)


func _put_on(z: Node) -> Array:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/char_weather.gdshader")
	var out: Array = []
	for m: Node in z.body.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.skin != null and mi.material_overlay == null:
			mi.material_overlay = _mat
			mi.set_instance_shader_parameter("body_h", mi.mesh.get_aabb().end.y if mi.mesh else 1.8)
			mi.set_instance_shader_parameter("glow", 0.0)
			out.append(mi)
	return out


func _unglow(z: Variant) -> void:
	for m: Variant in _glow[z]:
		if is_instance_valid(m) and (m as MeshInstance3D).material_overlay == _mat:
			(m as MeshInstance3D).material_overlay = null
	_glow.erase(z)


func _let_go() -> void:
	for z: Variant in _touched:
		if is_instance_valid(z):
			z.storm_speed = 1.0
			z.health.damage_mult = 1.0
	for z: Variant in _glow.keys():
		_unglow(z)
	_touched.clear()
	_acid_at.clear()
	_list.clear()
	_next = 0
