# FutsalCourt - builds the 3v3 futsal arena of West Lincolnway Park (D-198 downtown, D-227 moved to the park and worn down) into a LandmarkKit: what you bump into
# (lincolnway/arena_solids.gd, unchanged since D-226), the worn pitch and cage (arena_cage.gd), what stands round it (arena_yard.gd), four lamps, then the FutsalMatch
# node (scenes/futsal_match.tscn) at the centre spot, which runs the game. One mesh per material: "out" is seen from afar, "d" (small things) from near.
# Local frame: x across, z along, origin = centre spot on the ground. Depends on: LandmarkKit, PlaceMesh, FutsalRules (court size), data/landmarks/futsal_court.json.
extends RefCounted

const MATCH := preload("res://scenes/futsal_match.tscn")
const Solids := preload("res://tools/landmarks/lincolnway/arena_solids.gd")
const Cage := preload("res://tools/landmarks/lincolnway/arena_cage.gd")
const Yard := preload("res://tools/landmarks/lincolnway/arena_yard.gd")
const TIRED := "res://scripts/world/tired_lamp.gd"


static func build(k: LandmarkKit, d: Dictionary) -> void:
	var c: Dictionary = FutsalRules.tuning().court
	Solids.build(k, c, d)
	var r := PlaceMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 227
	r.setup(k, rng)
	# a match is where every draw counts: few materials, and only what is big throws a shadow
	r.swap = {"black": "tyre", "rubber": "tyre", "iron": "rust", "wood": "plank", "plastic": "paint", "vinyl": "cloth", "corrugated": "paint", "alum": "paint", "steel": "paint", "chrome": "rust"}
	r.no_shade = ["turf", "concrete", "tyre", "cloth", "arena"]
	r.zone = "out"
	Cage.build(r, c, d)
	r.zone = "d"
	Yard.build(r, c, d)
	assert(r._stack.is_empty())
	print("FUTSAL: %d meshes, %d triangles" % [r.finish_place(k.root), r.tris])
	for i in (d.lights as Array).size():
		var l: Array = d.lights[i]
		var lamp := OmniLight3D.new()
		lamp.name = "Lamp_%d" % i
		lamp.position = Vector3(float(l[0]) * 0.7, float(d.light_h) - 1.2, float(l[1]) * 0.72)
		lamp.omni_range = 26.0
		lamp.light_energy = 6.0  # D-227 the turf is darker now, ball and lines must stay clear
		lamp.light_color = Color(1.0, 0.95, 0.85)
		lamp.shadow_enabled = false
		if i == int(d.tired_light):
			lamp.set_script(load(TIRED))
		k.root.add_child(lamp)
	k.place(MATCH, Transform3D(Basis.IDENTITY, Vector3(0, float(d.turf_y), 0)), {}, "FutsalMatch")
