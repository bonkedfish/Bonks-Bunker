# GymBreaker - the breaker panel by the gym's doors (D-218). While Hunter has the lights out it is an E spot ("Reset the breaker") and a red
# beacon turns above it; DetentionFight decides (request_use). Placed by tools/landmarks/khs_gym.gd as "GymBreaker", front = +Z.
# Depends on: GymLook, SignMaker (font), DetentionFight.
class_name GymBreaker
extends StaticBody3D

var _handle: Node3D
var _beacon: MeshInstance3D
var _lamp: OmniLight3D
var _dark := false
var _t := 0.0


func _ready() -> void:
	add_to_group("no_merge")
	collision_layer = 9  # world + interactables
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.0, 1.3, 0.24)
	cs.shape = b
	cs.position = Vector3(0, 0, 0.12)
	add_child(cs)
	var grey := GymLook.mat("metal_panel", Color(0.5, 0.55, 0.52), 1.2, 0.8, 0.5)
	var dark := GymLook.mat("metal_panel", Color(0.16, 0.17, 0.17), 1.2, 0.8, 0.5)
	var p := GymLook.Parts.new()
	p.box(Vector3(0, 0, 0.09), Vector3(0.92, 1.2, 0.18), grey)
	p.box(Vector3(0.04, 0, 0.186), Vector3(0.6, 1.02, 0.02), dark)
	p.box(Vector3(-0.62, 0.05, 0.34), Vector3(0.36, 1.18, 0.02), grey, Vector3(0, 62, 0))  # its door, hanging open
	for i in 10:
		p.box(Vector3(-0.1 + (i % 2) * 0.28, 0.4 - (i / 2) * 0.14, 0.2), Vector3(0.2, 0.09, 0.03), GymLook.mat("", Color(0.05, 0.05, 0.055), 1.0, 0.5))
	for x: float in [-0.25, 0.0, 0.22]:
		p.tube(Vector3(x, 0.6, 0.09), Vector3(x, 6.0, 0.05), 0.022, grey, 6)
	p.box(Vector3(0, 0.78, 0.13), Vector3(0.2, 0.06, 0.2), dark)
	var mi := MeshInstance3D.new()
	mi.mesh = p.mesh()
	add_child(mi)
	_handle = Node3D.new()
	_handle.position = Vector3(0.4, -0.18, 0.2)
	add_child(_handle)
	var h := GymLook.Parts.new()
	var red := GymLook.mat("", Color(0.65, 0.05, 0.03), 1.0, 0.45)
	h.tube(Vector3.ZERO, Vector3(0, 0.3, 0.05), 0.02, dark)
	h.tube(Vector3(-0.07, 0.3, 0.05), Vector3(0.07, 0.3, 0.05), 0.028, red, 10)
	var hm := MeshInstance3D.new()
	hm.mesh = h.mesh()
	_handle.add_child(hm)
	_beacon = MeshInstance3D.new()
	var dome := GymLook.Parts.new()
	dome.tube(Vector3(0, 0.81, 0.13), Vector3(0, 0.93, 0.13), 0.075, GymLook.glow(Color(1.0, 0.07, 0.03), 1.6), 14)
	_beacon.mesh = dome.mesh()
	_beacon.visible = false
	add_child(_beacon)
	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(0, 0.9, 0.5)
	_lamp.light_color = Color(1.0, 0.12, 0.06)
	_lamp.omni_range = 7.0
	_lamp.light_energy = 0.0
	_lamp.visible = false
	_lamp.set_meta("own_light", true)
	add_child(_lamp)
	var l := Label3D.new()
	l.text = "GYM MAIN\nDO NOT TOUCH. THIS MEANS YOU"
	l.font = SignMaker.font("oswald")
	l.font_size = 34
	l.pixel_size = 0.0016
	l.modulate = Color(0.95, 0.85, 0.3)
	l.outline_size = 0
	l.shaded = true
	l.position = Vector3(0.04, -0.47, 0.2)
	add_child(l)
	set_process(false)


func setup(fight: Node) -> void:
	set_meta("target", fight)
	set_meta("index", 0)
	set_meta("display_name", "Reset the breaker")


func show_power(on: bool) -> void:
	if _dark == not on:
		return
	_dark = not on
	if _dark:
		add_to_group("sport_spots")
	else:
		remove_from_group("sport_spots")
	_beacon.visible = _dark
	_lamp.visible = _dark
	set_process(_dark)
	create_tween().tween_property(_handle, "rotation:x", deg_to_rad(115.0 if _dark else 0.0), 0.12 if _dark else 0.2)


func _process(delta: float) -> void:
	_t += delta
	_lamp.light_energy = 1.1 + 0.9 * sin(_t * 3.2)  # half a turn a second: seen from everywhere, no strobe
