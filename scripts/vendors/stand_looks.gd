# StandLooks - D-222 the drawn part of a vendor's stand (world/vendors/<kind>.scn, made by tools/vendors/build_vendor_stands.tscn), and its
# solid part (<kind>_solid.scn: one StaticBody3D, always there). The picture is read in the background when a camera comes within NEAR_M
# and let go beyond FAR_M; stands of one kind share their meshes. At night its lamps burn: "Bulbs" meshes glow and two warm lights without
# shadows come on: over the counter (marker "Lamp") and a weaker one in front, for the signs. Looks only, each peer for itself. Depends on: DayNight (group "daynight"), the two scenes.
class_name StandLooks
extends Node3D

const DIR := "res://world/vendors/%s%s.scn"
const NEAR_M := 190.0
const FAR_M := 240.0
const CHECK_S := 0.5
const LIGHT_M := 55.0
const NIGHT := 0.25     # DayNight.night() above which the lamps burn
const FRONT := Vector3(0, 2.3, -2.7)
const GLOW := Color(1.0, 0.72, 0.38)

static var _on: StandardMaterial3D
static var _off: StandardMaterial3D

var kind := ""
var body: StaticBody3D

var _look: Node3D
var _lights: Array[OmniLight3D] = []
var _asked := false
var _lit := -1
var _wait := 0.0


func _init(stand_kind := "") -> void:
	kind = stand_kind
	name = "Stand"
	_wait = randf() * CHECK_S
	if kind == "":
		return
	var solid := load(DIR % [kind, "_solid"]) as PackedScene
	if solid:
		body = solid.instantiate()
		body.name = "Solid"
		add_child(body)


func is_drawn() -> bool:
	return _look != null


# At once, without waiting for a camera (tests, pictures).
func draw_now() -> void:
	if _look == null:
		_show(load(DIR % [kind, ""]))


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = CHECK_S
	var cam := get_viewport().get_camera_3d()
	var d := cam.global_position.distance_to(global_position) if cam else INF
	if _look == null and d < NEAR_M:
		var path := DIR % [kind, ""]
		if not _asked:
			_asked = true
			ResourceLoader.load_threaded_request(path, "PackedScene")
		elif ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			_show(ResourceLoader.load_threaded_get(path))
		elif ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_asked = ResourceLoader.exists(path) == false  # somebody else took it: ask again
	elif _look and d > FAR_M:
		_look.queue_free()
		_look = null
		_lights.clear()
		_asked = false
		_lit = -1
	if _look:
		_lamps()


func _show(scene: PackedScene) -> void:
	if scene == null:
		return
	_look = scene.instantiate()
	add_child(_look)
	var lamp := _look.get_node_or_null("Lamp") as Node3D
	if lamp:
		_add_light(lamp.position, 1.1, 6.5)
		_add_light(FRONT, 0.8, 4.5)
	_lit = -1
	_lamps()


func _add_light(at: Vector3, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = GLOW
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = LIGHT_M - 10.0
	l.distance_fade_length = 10.0
	l.visible = false
	l.position = at
	_look.add_child(l)
	_lights.append(l)


func _lamps() -> void:
	var clock := get_tree().get_first_node_in_group("daynight")
	var on := 1 if clock and clock.night() > NIGHT else 0
	if on == _lit:
		return
	_lit = on
	for l in _lights:
		l.visible = on == 1
	for m in _look.find_children("*Bulbs*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = _bulb(on == 1)


static func _bulb(on: bool) -> StandardMaterial3D:
	if _on == null:
		_on = StandardMaterial3D.new()
		_on.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_on.albedo_color = Color(1.0, 0.78, 0.45)
		_on.emission_enabled = true
		_on.emission = GLOW
		_on.emission_energy_multiplier = 2.5
		_off = StandardMaterial3D.new()
		_off.albedo_color = Color(0.72, 0.68, 0.56)
		_off.roughness = 0.2
	return _on if on else _off
