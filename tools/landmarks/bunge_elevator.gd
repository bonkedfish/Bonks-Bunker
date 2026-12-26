# BungeElevator - D-219 builds the grain elevator by 27th Street and Grand Avenue from data/landmarks/bunge_elevator.json (LiDAR numbers): concrete, steel,
# yard, three ladder runs, Dorn's camp on the annex roof, markers for his quest (DornSpot, BroadcastSpot, DefendSpot, WaveSouth ...).
# Tool time only. Depends on: LandmarkKit, landmark_parts.gd, tools/landmarks/elevator/*.gd, shaders/silo_concrete.gdshader.
extends RefCounted

const Parts := preload("res://tools/landmarks/landmark_parts.gd")
const Concrete := preload("res://tools/landmarks/elevator/concrete.gd")
const Steel := preload("res://tools/landmarks/elevator/steel.gd")
const Yard := preload("res://tools/landmarks/elevator/yard.gd")
const Camp := preload("res://tools/landmarks/elevator/camp.gd")
const Run := preload("res://tools/landmarks/elevator/ladder_run.gd")


static func build(k: LandmarkKit, d: Dictionary) -> void:
	k.floors = [0.0, float(d.measured.silos.roof_y), float(d.measured.headhouse[4])]
	k._mats["silo"] = _silo_material(d)
	k._worn["silo"] = ""
	var grate := ShaderMaterial.new()
	grate.shader = load("res://shaders/steel_grate.gdshader")
	grate.set_shader_parameter("mask", load("res://assets/textures/w_mask/mask.png"))
	k._mats["grate"] = grate
	Concrete.build(k, d)
	Steel.build(k, d)
	Yard.build(k, d)
	Camp.build(k, d)
	var l: Dictionary = d.ladders
	Run.build(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(l.a.face, 0, l.a.at)), l.a.levels, "LadderA", l.mats)
	Run.build(k, Transform3D(Basis(), Vector3(l.b.at, 0, l.b.face)), l.b.levels, "LadderB", l.mats)
	Run.build(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(l.c.face, 0, l.c.at)), l.c.levels, "LadderC", l.mats)
	Parts.signs(k, d.signs)
	Parts.lights(k, d.lights)
	Parts.loot(k, "bunge_elevator", d.loot, 0.0)
	Parts.spawns(k, "bunge_elevator", d.spawns, 0.0)
	WornTrim.indoor(k, d.indoor)
	for id: String in d.markers:
		var m := Marker3D.new()
		m.name = id
		var p: Array = d.markers[id]
		m.position = Vector3(p[0], p[1], p[2])
		m.rotation.y = deg_to_rad(float(p[3]))
		k.root.add_child(m)


static func _silo_material(d: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/silo_concrete.gdshader")
	var t := "res://assets/textures/"
	m.set_shader_parameter("albedo_tex", load(t + "silo_form/albedo.jpg"))
	m.set_shader_parameter("normal_tex", load(t + "silo_form/normal.jpg"))
	m.set_shader_parameter("mask", load(t + "w_mask/mask.png"))
	m.set_shader_parameter("letters", load(t + "elevator_art/letters.png"))
	m.set_shader_parameter("top_y", float(d.measured.silos.roof_y))
	var s: Dictionary = d.measured.silos   # the word stands on silos 9 to 13, one letter each
	var z := float(s.first_z) + 7.5 * float(s.pitch)
	m.set_shader_parameter("letters_box", Vector4(z, z + 5.0 * float(s.pitch), 27.2, 33.8))
	return m
