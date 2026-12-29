# WardMachine - D-226 one of the machines that keep Bed Nine alive: a tall cabinet with a bellows that breathes, a green screen, tubes along the floor; dark and still once it is off.
# An E spot (group "sport_spots") while it runs; the fight decides. Looks and prompt only. Depends on: WardNineFight (target), GymLook, Sfx.
class_name WardMachine
extends StaticBody3D

const BREATH_S := 3.4

var fight: Node
var _running := true
var _screen: MeshInstance3D
var _bellows: MeshInstance3D
var _hiss := 0.0
static var _on: StandardMaterial3D
static var _dark: StandardMaterial3D


func setup(owner_fight: Node, index: int, d: Dictionary) -> void:
	fight = owner_fight
	add_to_group("sport_spots")
	add_to_group("no_merge")
	collision_layer = 9
	collision_mask = 0
	set_meta("target", fight)
	set_meta("index", index)
	set_meta("display_name", "Switch off the %s" % str(d.name))
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.86, 1.8, 0.62)
	cs.shape = b
	cs.position.y = 0.9
	add_child(cs)
	if _on == null:
		_on = StandardMaterial3D.new()
		_on.albedo_color = Color(0.03, 0.10, 0.05)
		_on.emission_enabled = true
		_on.emission = Color(0.25, 1.0, 0.45)
		_on.emission_energy_multiplier = 1.5
		_dark = StandardMaterial3D.new()
		_dark.albedo_color = Color(0.02, 0.025, 0.025)
		_dark.roughness = 0.15
	var p := GymLook.Parts.new()
	var skin := GymLook.mat("w_metal", Color(0.72, 0.73, 0.68), 1.2, 0.6, 0.1, true)
	var iron := GymLook.mat("", Color(0.10, 0.10, 0.105), 1.0, 0.6, 0.3)
	var steel := GymLook.mat("", Color(0.6, 0.6, 0.6), 1.0, 0.35, 0.8)
	var rubber := GymLook.mat("", Color(0.05, 0.05, 0.05), 1.0, 0.85)
	p.box(Vector3(0, 0.55, 0.02), Vector3(0.80, 0.94, 0.54), skin)
	p.box(Vector3(0, 0.05, 0.02), Vector3(0.84, 0.10, 0.58), iron)
	p.box(Vector3(0, 1.05, 0.02), Vector3(0.86, 0.05, 0.60), steel)
	p.box(Vector3(-0.18, 1.36, 0.10), Vector3(0.44, 0.42, 0.30), skin)
	for i in 5:
		p.box(Vector3(-0.30 + i * 0.13, 0.74, -0.262), Vector3(0.055, 0.055, 0.03), iron)
	p.box(Vector3(0, 0.36, -0.256), Vector3(0.66, 0.30, 0.012), iron)
	for x: float in [0.14, 0.36]:
		p.tube(Vector3(x, 1.06, 0.0), Vector3(x, 1.76, 0.0), 0.012, steel, 6)
	p.box(Vector3(0.25, 1.78, 0.0), Vector3(0.30, 0.04, 0.26), steel)
	for i in 3:
		var a := Vector3(-0.3 + i * 0.2, 0.62, -0.26)
		p.tube(a, a + Vector3(0.03 * i, -0.25, -0.24), 0.016, rubber, 6)
		p.tube(a + Vector3(0.03 * i, -0.25, -0.24), Vector3(a.x + 0.1, 0.03, -0.80 - 0.1 * i), 0.016, rubber, 6)
		p.tube(Vector3(a.x + 0.1, 0.03, -0.80 - 0.1 * i), Vector3(a.x + 0.5 * (i - 1), 0.02, -2.0), 0.016, rubber, 6)
	var body := MeshInstance3D.new()
	body.mesh = p.mesh()
	body.visibility_range_end = 45.0
	add_child(body)
	_screen = MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(0.34, 0.26, 0.01)
	_screen.mesh = q
	_screen.position = Vector3(-0.18, 1.38, -0.055)
	_screen.material_override = _on
	_screen.visibility_range_end = 45.0
	add_child(_screen)
	_bellows = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.10
	c.bottom_radius = 0.10
	c.height = 0.5
	c.radial_segments = 14
	_bellows.mesh = c
	_bellows.material_override = rubber
	_bellows.position = Vector3(0.25, 1.33, 0.0)
	_bellows.visibility_range_end = 45.0
	add_child(_bellows)


func set_running(now: bool) -> void:
	_running = now
	_screen.material_override = _on if now else _dark
	if now and not is_in_group("sport_spots"):
		add_to_group("sport_spots")
	elif not now and is_in_group("sport_spots"):
		remove_from_group("sport_spots")


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_squared_to(global_position) > 1200.0:
		return
	var goal := 0.30
	if _running:
		var k := fposmod(Time.get_ticks_msec() / 1000.0 + float(get_meta("index", 0)) * 0.7, BREATH_S) / BREATH_S
		goal = lerpf(0.55, 1.35, smoothstep(0.0, 0.35, k) - smoothstep(0.45, 0.95, k))
		_hiss -= delta
		if _hiss <= 0.0:
			_hiss = BREATH_S
			Sfx.play_at("heartbeat", global_position + Vector3.UP, 1.0, -14.0)
	_bellows.scale.y = lerpf(_bellows.scale.y, goal, minf(1.0, delta * 6.0))
	_bellows.position.y = 1.08 + 0.25 * _bellows.scale.y
