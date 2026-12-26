# ChillersHq — builds the Chillers' HQ in the Nebraskan Student Union at UNK into a LandmarkKit (D-053): a two-storey
# brick block with window strips and a flat roof, north + south doors, and a walkable ground floor: the lounge
# (couches, rugs, tapestries, string lights, fire barrel, dining counters + bookstore along the north wall), the
# grow room in the old ballroom (east: soil beds of plants under glowing grow lights) and Meekachu's throne room
# (west: dais, beanbag throne, snack machine). Outside on the south lawn: the campus camp (tents, bonfire, logs, the
# van) and the CHILLERS signs. Loot containers and the Chillers (ResidentNpc) come from the data file.
# D-218: rebuilt in the worn style: shell, rooms and camp in tools/landmarks/chillers/. Doors, walls, NPC and loot places are the old ones.
# Origin = middle of the main block on the ground, x east, z south. Depends on: LandmarkKit, scenes/loot_container.tscn,
# scenes/resident_npc.tscn.
extends RefCounted

const LOOT := preload("res://scenes/loot_container.tscn")
const NPC := preload("res://scenes/resident_npc.tscn")
const Shell := preload("res://tools/landmarks/chillers/chillers_shell.gd")
const Rooms := preload("res://tools/landmarks/chillers/chillers_rooms.gd")
const Camp := preload("res://tools/landmarks/chillers/chillers_camp.gd")


static func build(k: LandmarkKit, d: Dictionary, palettes: Dictionary, rng: RandomNumberGenerator) -> void:
	var b: Dictionary = d.building
	k.floors = [0.05, 4.8]   # D-218
	k.cell_m = 130.0
	Shell.build(k, b)
	WornTrim.indoor(k, d.get("indoor", []))
	Rooms.lounge(k, b, rng)
	Rooms.grow_room(k, b, palettes.weed, rng)
	Rooms.throne_room(k, b)
	Camp.build(k, d.camp, rng)
	for s: Dictionary in d.signs:
		SignMaker.make(k.root, s, "Sign_%d" % k.root.get_child_count(), "banner")  # D-197 painted bedsheet banners
	var i := 0
	for ld: Dictionary in d.lights:
		var p: Array = ld.pos
		var c: Array = ld.color
		var light := OmniLight3D.new()
		light.name = "Light_%d" % i
		light.position = Vector3(p[0], p[1], p[2])
		light.light_color = Color(c[0], c[1], c[2])
		light.light_energy = float(ld.energy)
		light.omni_range = float(ld.range)
		light.shadow_enabled = false
		light.distance_fade_enabled = true
		light.distance_fade_begin = 60.0
		light.distance_fade_length = 20.0
		k.root.add_child(light)
		i += 1
	for l: Dictionary in d.loot:
		var p: Array = l.pos
		var sz: Array = l.size
		k.place(LOOT, Transform3D(Basis(), Vector3(p[0], p[1], p[2])), {"container_id": "chillers_" + str(l.id),
			"display_name": str(l.name), "loot_table": str(l.table), "size": Vector3(sz[0], sz[1], sz[2]),
			"color": Color(0.4, 0.34, 0.28)}, "Loot_" + str(l.id))
	for n: Dictionary in d.npcs:
		var p: Array = n.pos
		k.place(NPC, Transform3D(Basis(Vector3.UP, deg_to_rad(float(n.yaw_deg))), Vector3(p[0], p[1], p[2])),
			{"npc_id": str(n.npc_id)}, str(n.name))
	preload("res://tools/landmarks/landmark_parts.gd").fills(k, d, 0.05)   # D-218
