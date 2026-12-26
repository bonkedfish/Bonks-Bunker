# KearneyHigh - builds Kearney High School (D-055, rebuilt D-218 with a second floor) into a LandmarkKit: collisions, slabs, the brick outside, then every
# room and corridor of data/landmarks/kearney_high_plan.json as its own block of meshes (KhsCtx) that culls by itself: surfaces by KhsSkin in the room's own
# colours (kearney_high_looks.json), content by tools/landmarks/khs/rooms_*.gd (one function per room, named like it). The gym is KhsGym.build(k, d, rng).
# Signs, loot, NPCs and enemy markers come from data/landmarks/kearney_high.json as before.
# Depends on: LandmarkKit, tools/landmarks/khs/*, tools/landmarks/khs_gym.gd, WornMaterials, PropStream, SignMaker, scenes/loot_container.tscn, resident_npc.tscn.
extends RefCounted

const DIR := "res://tools/landmarks/khs/"
const LOOT := preload("res://scenes/loot_container.tscn")
const NPC := preload("res://scenes/resident_npc.tscn")
const Plan := preload("res://tools/landmarks/khs/khs_plan.gd")
const Ctx := preload("res://tools/landmarks/khs/khs_ctx.gd")
const Merge_ := preload("res://tools/landmarks/khs/khs_merge.gd")
const Mesh_ := preload("res://tools/landmarks/khs/khs_mesh.gd")
const Skn := preload("res://tools/landmarks/khs/khs_skin.gd")
const Shell := preload("res://tools/landmarks/khs/khs_shell.gd")
const Halls := preload("res://tools/landmarks/khs/khs_halls.gd")
const Mats := preload("res://tools/landmarks/khs/khs_materials.gd")
const GYM := "res://tools/landmarks/khs_gym.gd"
const Props_ := preload("res://tools/landmarks/khs/khs_props.gd")
const FILL_NOT := ["cafeteria", "auditorium", "booth", "exam", "wrestling", "shelter", "lookout", "planetarium"]  # full, or their emptiness is the point
const FILL := {"lobby": ["plaster", "bag", "papers", "boxes", "bin"], "kitchen": ["crate", "plaster", "bin", "crate", "boxes"], "library": ["books", "books", "chair", "papers", "bin"], "band": ["chair", "papers", "boxes", "plaster", "bag"],
	"lounge": ["papers", "bin", "books", "plaster", "boxes"], "principal": ["books", "papers", "boxes", "plaster"], "trophy": ["bag", "crate", "boxes", "bag", "books"], "camp": ["crate", "bag", "boxes", "bag", "bin"], "tv_studio": ["crate", "papers", "chair", "plaster"],
	"greenhouse": ["crate", "bin", "crate"], "dorm": ["bag", "crate", "books"], "shop": ["crate", "plaster", "bin", "crate"], "boiler": ["crate", "bin", "crate"], "weights": ["bin", "bag"], "art": ["crate", "papers", "stack", "bin"], "scene_dock": ["crate", "boxes", "crate"],
	"boys_lockers": ["bag", "plaster", "bin"], "girls_lockers": ["bag", "plaster", "bin"], "janitor": ["crate", "bin", "boxes"], "collapsed": ["chair", "books", "plaster", "bag"], "store": ["boxes", "bag", "boxes"], "restrooms": ["plaster", "bin", "papers"],
	"front_office": ["bag", "papers", "boxes", "bag", "plaster"]}
const FAR := {"hall": 95.0, "stair": 58.0, "room": 62.0}


static func build(k: LandmarkKit, d: Dictionary, rng: RandomNumberGenerator) -> void:
	var plan := Plan.new(DataLoader.load_json("res://data/landmarks/kearney_high_plan.json"))
	var looks := DataLoader.load_json("res://data/landmarks/kearney_high_looks.json")
	var mats := Mats.make(looks.materials)
	var shell := Shell.new(k, plan)
	shell.build()
	var builders: Array = []
	for f: String in ["rooms_north", "rooms_south", "rooms_hub", "rooms_west", "rooms_upper", "outside"]:
		if FileAccess.file_exists(DIR + f + ".gd"):
			builders.append(load(DIR + f + ".gd"))
	for l: Dictionary in d.loot:  # nothing else goes on a wall where a container stands
		_claim(plan, l)
	var props := PropStream.new()
	props.name = "Props"
	var keep_free: Array = []  # x, z, half size: where somebody stands, wakes up or opens something
	for s: Array in d.spawns:
		keep_free.append([s[2][0], s[2][1], 0.7])
	for n: Dictionary in d.npcs:
		keep_free.append([n.pos[0], n.pos[2], 0.9])
	for l: Dictionary in d.loot:
		keep_free.append([l.pos[0], l.pos[2], maxf(l.size[0], l.size[2]) * 0.5 + 0.5])
	var tris := 0
	var meshes := 0
	var lamp := 0
	for id: String in plan.order:
		if plan.rooms[id].kind == "gym":
			continue
		var c := Ctx.new(k, plan, id, props)
		c.m = Mesh_.new()
		for q: Array in keep_free:
			c.taken.append(Rect2(q[0] - q[2], q[1] - q[2], q[2] * 2.0, q[2] * 2.0))
		Skn.build(c, looks.rooms[id])
		if plan.rooms[id].kind in ["hall", "stair"]:
			Halls.build(c)
		else:
			for b: GDScript in builders:
				if b.get_script_method_list().any(func(x: Dictionary) -> bool: return x.name == id):
					b.call(id, c)
			if not id in FILL_NOT:
				Props_.fill(c, FILL.get(id, ["plaster", "chair", "boxes", "books", "bag", "stack", "papers", "bin"]), 1.0 if c.w * c.l < 300.0 else 0.7)
		var node := Node3D.new()
		node.name = "Room_" + id
		k.root.add_child(node)
		meshes += c.m.finish(node, mats, {"*": {"visible_m": FAR[plan.rooms[id].kind]}, "posters": {"visible_m": 40.0}, "signs": {"visible_m": 30.0}})
		tris += c.m.tris
		if "--tris" in OS.get_cmdline_user_args():
			print("TRIS %s %d lamps %d meshes %d" % [id, c.m.tris, c.lights.size(), c.m.sts.size()])
			for mi: MeshInstance3D in node.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D):
				print("MAT %s %d" % [str(mi.name).trim_prefix("Mesh_"), (mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3])
		for l: Array in c.lights:
			_light(node, l, "Lamp_%s_%d" % [id, lamp])
			lamp += 1
	for b: GDScript in builders:
		if b.resource_path.ends_with("outside.gd"):
			b.call("build", shell, k, props)
	tris += shell.finish(k.root, mats)
	k.root.add_child(props)
	if FileAccess.file_exists(GYM):
		(load(GYM) as GDScript).call("build", k, d, rng)
	_place(k, d)
	var joined: Vector2i = Merge_.run(k.root, 4.2)
	print("KearneyHigh: %d room meshes joined to %d" % [joined.x, joined.y])
	print("KearneyHigh: %d room meshes, %d tris, %d lamps, %d props" % [meshes, tris, lamp, props.props.size()])


static func _claim(plan: RefCounted, l: Dictionary) -> void:
	var p: Array = l.pos
	var id: String = plan.covered(p[0], p[2], "U" if float(p[1]) > 4.0 else "G")
	if id == "":
		return
	var c := Ctx.new(null, plan, id, null)
	for s: String in ["n", "s", "w", "e"]:
		var at: Vector3 = c.wall_xf(s).affine_inverse() * Vector3(p[0], c.fy, p[2])
		if at.z < 1.0:
			plan.rooms[id].get_or_add("_used", []).append([s, at.x, maxf(l.size[0], l.size[2]) + 0.1])


static func _light(parent: Node3D, l: Array, node_name: String) -> void:
	var o := OmniLight3D.new()
	o.name = node_name
	o.position = l[0]
	o.light_color = l[1]
	o.light_energy = l[2]
	o.omni_range = l[3]
	o.omni_attenuation = 1.1
	o.shadow_enabled = false
	o.distance_fade_enabled = true
	o.distance_fade_begin = 38.0
	o.distance_fade_length = 10.0
	parent.add_child(o)


# Signs, loot containers, NPCs and enemy spawn markers from the data file; a third number in pos / a spawn's xz is the height of its floor.
static func _place(k: LandmarkKit, d: Dictionary) -> void:
	var fy := float(d.dims.floor_y)
	var i := 0
	for s: Dictionary in d.signs:
		SignMaker.make(k.root, s, "Sign_%d" % i, "institution")  # D-197
		i += 1
	for l: Dictionary in d.loot:
		var p: Array = l.pos
		var sz: Array = l.size
		k.place(LOOT, Transform3D(Basis(Vector3.UP, deg_to_rad(float(l.get("yaw_deg", 0.0)))), Vector3(p[0], p[1], p[2])), {"container_id": "khs_" + str(l.id),
			"display_name": str(l.name), "loot_table": str(l.table), "size": Vector3(sz[0], sz[1], sz[2]),
			"color": Color(0.32, 0.34, 0.4)}, "Loot_" + str(l.id))
	for n: Dictionary in d.npcs:
		var p: Array = n.pos
		k.place(NPC, Transform3D(Basis(Vector3.UP, deg_to_rad(float(n.yaw_deg))), Vector3(p[0], p[1], p[2])),
			{"npc_id": str(n.npc_id)}, str(n.name))
	for s: Array in d.spawns:  # [name, enemy, [x, z] or [x, z, floor], requires?]
		var mk := Marker3D.new()
		mk.name = "khs_" + str(s[0])
		var xz: Array = s[2]
		mk.position = Vector3(xz[0], (float(xz[2]) if xz.size() > 2 else fy) + 0.05, xz[1])
		mk.set_meta("enemy", str(s[1]))
		if s.size() > 3:
			mk.set_meta("requires", str(s[3]))
		mk.add_to_group("lair_spawns", true)
		k.root.add_child(mk)
