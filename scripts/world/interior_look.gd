# InteriorLook — D-144 runtime interior overlay for one landmark listed in data/art/interiors.json (LandmarkLoader
# adds it as the landmark's child; the scene itself is never edited). At load it finds the rooms (the colliders of
# ceiling nodes, floor by a ray down) and adds, per room: a ReflectionProbe baked once (interior ambient = darker corners, local
# reflections; tier interior_probes), up to max_per_room dusty sunbeams through openings found by horizontal rays,
# peeling-paint decals on the walls; plus one merged mess mesh for the whole building (InteriorMesh). Of the
# landmark's own lights a seeded share goes dead and a share flickers. _process only runs the flicker and turns the
# sunbeams (every 2 s) while a camera is within active_m; nothing is allocated per frame.
# D-171: the probes' ambient follows the daylight (bright-ish by day, dark at night, so people indoors aren't black
# shapes and nights aren't grey); the nearest few (graphics tier light_shadows) of the landmark's lamps cast soft
# shadows (doors, furniture), re-picked every 0.5 s; flicker eases instead of snapping. A building entry with
# "lighting_only" (generated landmarks: the scene must not change but for its light) gets no clutter or peel, and
# "slab_rooms" finds rooms from thin flat colliders (roofs / upper floors) since generated scenes don't name ceilings.
# Light switches: each room with lamps gets a switch on its nearest wall (E, a "sport_spots" use target); the host
# flips the room's lamps and tells every peer (late joiners ask for the state); the rocker eases over.
# 12-12: the clutter's chairs / tables / shelves / boxes are real models now (data/art/interiors.json clutter.models ->
# a role in data/art/prop_catalog.json), and every building (lighting_only ones too, unless "no_decor") gets decor:
# small things on tables and counters, bigger ones on the floor (interiors.json decor), capped per room and per building.
# Planned once at load into a PropStream child "Decor" that builds them only near a camera (D-189; PropLod: short
# visibility range, shadows only on big pieces).
# D-190: only the nearest probes (interiors.json probe.max_live within live_m) are on at a time.
# D-207: probe boxes are grown by grow_m and blend over blend_m, so the sky ambient no longer leaks in as a bright strip
# along every floor, ceiling and wall (the blend used to happen inside the room).
# Depends on: DataLoader, InteriorMesh, PropFit, PropStream, Graphics (tier), DayNight (group "daynight", night()), the "Sun" light.
class_name InteriorLook
extends Node3D

const DATA_PATH := "res://data/art/interiors.json"

static var _cfg: Dictionary = {}
static var _catalog: Dictionary = {}
static var _by_role: Dictionary = {}  # role -> Array of ids
var _decor_left := 0
var _placed: Array[Vector3] = []  # D-191 decor / clutter models placed so far: x, footprint radius, z (local)
static var _all_probes: Array[ReflectionProbe] = []  # D-190: every interior's probes; only the nearest few are on
static var _rank_at := -1.0
var props: PropStream  # D-189: the swapped furniture, clutter models and decor, built only near a camera

var rooms: Array[AABB] = []          # landmark-local
var probes: Array[ReflectionProbe] = []
var shafts: Array[MeshInstance3D] = []
var _shaft_out: Array[Vector3] = []  # outward direction (world) of each shaft's opening
var _shaft_at: Array[Vector3] = []   # the opening (world)
var _flick: Array[Light3D] = []
var _flick_base := PackedFloat32Array()
var _flick_hz := PackedFloat32Array()
var dead := 0
var mess: MeshInstance3D
var _t := 0.0
var _turn_in := 0.0
var _shaft_mat: ShaderMaterial
var _sun: DirectionalLight3D
var _lamps: Array[Light3D] = []      # D-171 the landmark's working lights (shadow candidates)
var _flick_on := PackedFloat32Array()
var _shadow_in := 0.0
var _bcfg: Dictionary = {}
var room_on := PackedByteArray()      # switches: 1 = the room's lamps on (host decides, every peer mirrors)
var _room_lamps: Array = []           # room index -> Array[Light3D]
var _rockers: Array[Node3D] = []
var _rock_t := PackedFloat32Array()   # rocker angle now (eases toward on / off)


static func config() -> Dictionary:
	if _cfg.is_empty():
		_cfg = DataLoader.load_json(DATA_PATH)
	return _cfg


func _ready() -> void:
	name = "InteriorLook"  # same path on every peer for the switch RPCs
	await get_tree().physics_frame  # the landmark's colliders must be in the space for the rays
	await get_tree().physics_frame
	var cfg := config()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(get_parent().name))
	var lm := get_parent() as Node3D
	_bcfg = cfg.buildings.get(str(lm.name), {})
	props = PropStream.new()
	props.name = "Decor"
	_find_rooms(lm, cfg)
	_lights(lm, cfg, rng)
	var items: Array = []
	var lit_only := bool(_bcfg.get("lighting_only", false))
	for room in rooms:
		_probe(room, cfg)
		_shafts(lm, room, cfg)
		if not lit_only:
			_peel(lm, room, cfg, rng)
			_clutter(lm, room, cfg, rng, items)
	_swap_named(lm)
	_decor_left = int(cfg.get("decor", {}).get("max_per_building", 0))
	for room in rooms:
		if not bool(_bcfg.get("no_decor", false)):
			_decor(lm, room, cfg, rng)
	add_child(props)
	_switches(lm, cfg)
	NetState.on_join(self, func(peer: int) -> void:  # D-221 (landmarks are built before there is a host to ask; an empty array would arrive as no argument)
		if not room_on.is_empty():
			_set_rooms.rpc_id(peer, room_on))
	var m := InteriorMesh.build(items, rng, cfg)
	if m:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.9
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mess = MeshInstance3D.new()
		mess.name = "InteriorMess"
		mess.mesh = m
		mess.material_override = mat
		mess.visibility_range_end = float(cfg.active_m) + 15.0
		add_child(mess)
	set_process(true)


func _find_rooms(lm: Node3D, cfg: Dictionary) -> void:
	# The ceilings' colliders, not their meshes: landmark meshes may be merged away at load (StaticMeshMerger).
	var inv := lm.global_transform.affine_inverse()
	var space := get_world_3d().direct_space_state
	for n: Node in lm.find_children("*", "CollisionShape3D", true, false):
		var body_name := str(n.get_parent().name)
		var hit := false
		for p: String in cfg.ceiling_prefixes:
			hit = hit or body_name.begins_with(p)
		var cs := n as CollisionShape3D
		if cs.shape == null:
			continue
		if not hit and bool(_bcfg.get("slab_rooms", false)) and cs.shape is BoxShape3D:
			var bs: Vector3 = (cs.shape as BoxShape3D).size
			hit = bs.y <= 0.45 and bs.x * bs.z >= 8.0  # a roof / floor slab is a ceiling for the room under it
		if not hit:
			continue
		var a: AABB = (inv * cs.global_transform) * cs.shape.get_debug_mesh().get_aabb()
		var top := lm.global_transform * Vector3(a.get_center().x, a.position.y - 0.05, a.get_center().z)
		var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 8.0, 1))
		if down.is_empty():
			continue
		var floor_y: float = (inv * (down.position as Vector3)).y
		if n.get_parent().has_meta("floor_y"):  # D-218 B the room says so itself (the ray may have hit a table)
			floor_y = float(n.get_parent().get_meta("floor_y"))
		if a.position.y - floor_y < 1.8:
			continue
		rooms.append(AABB(Vector3(a.position.x, floor_y, a.position.z), Vector3(a.size.x, a.position.y - floor_y, a.size.z)))
	var cap := int(_bcfg.get("max_rooms", cfg.get("max_rooms", 24)))  # D-218 S: a big school has more rooms
	if rooms.size() > cap:  # the biggest rooms keep a probe
		rooms.sort_custom(func(x: AABB, y: AABB) -> bool: return x.size.x * x.size.z > y.size.x * y.size.z)
		rooms.resize(cap)


func _probe(room: AABB, cfg: Dictionary) -> void:
	if not bool(Graphics.setting("interior_probes", true)):
		return
	var p: Dictionary = cfg.probe
	var rp := ReflectionProbe.new()
	rp.interior = true
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	rp.size = room.size + Vector3.ONE * 2.0 * float(p.get("grow_m", 0.0))  # D-207: the blend edge sits outside the room
	rp.position = room.get_center()
	rp.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	rp.ambient_color = Color(p.ambient[0], p.ambient[1], p.ambient[2])
	rp.ambient_color_energy = float(p.ambient_energy)
	rp.intensity = float(p.intensity)
	rp.blend_distance = float(p.blend_m)
	rp.max_distance = maxf(room.size.x, room.size.z) * 1.5
	rp.visible = false  # D-190: _rank_probes turns on the nearest (the renderer's probe atlas holds 16; more crashed it)
	add_child(rp)
	probes.append(rp)
	_all_probes.append(rp)


# Openings: rays out from the room centre at window heights; one that leaves the room box without hitting anything
# is a gap in the wall (window or door) - a beam goes there, pointed along the sun later.
func _shafts(lm: Node3D, room: AABB, cfg: Dictionary) -> void:
	var s: Dictionary = cfg.shafts
	var space := get_world_3d().direct_space_state
	var c := room.get_center()
	var reach := room.size.length()
	var added := 0
	for h: float in s.heights_m:
		for i in int(s.rays):
			if added >= int(s.max_per_room):
				return
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / float(s.rays))
			var from := lm.global_transform * Vector3(c.x, room.position.y + h, c.z)
			var dw := lm.global_basis * d
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dw * reach, 1))
			if not hit.is_empty():
				continue
			var edge := _box_exit(Vector3(c.x, room.position.y + h, c.z), d, room)
			var gw := lm.global_transform * edge
			var near := false
			for k in _shaft_at.size():
				near = near or _shaft_at[k].distance_to(gw) < 1.5
			if near:
				continue
			_add_shaft(gw, dw, s)
			added += 1


func _box_exit(p: Vector3, d: Vector3, room: AABB) -> Vector3:
	var t := INF
	for axis: int in [0, 2]:
		if absf(d[axis]) > 0.0001:
			var lim: float = room.end[axis] if d[axis] > 0.0 else room.position[axis]
			t = minf(t, (lim - p[axis]) / d[axis])
	return p + d * t


func _add_shaft(at: Vector3, out: Vector3, s: Dictionary) -> void:
	if _shaft_mat == null:
		_shaft_mat = ShaderMaterial.new()
		_shaft_mat.shader = load("res://shaders/light_shaft.gdshader")
		_shaft_mat.set_shader_parameter("color", Color(s.color[0], s.color[1], s.color[2]))
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	mi.mesh = bm
	mi.material_override = _shaft_mat.duplicate()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	mi.global_position = at
	shafts.append(mi)
	_shaft_out.append(out)
	_shaft_at.append(at)


func _peel(lm: Node3D, room: AABB, cfg: Dictionary, rng: RandomNumberGenerator) -> void:
	var p: Dictionary = cfg.peel
	var tex := load("res://assets/textures/decals/%s.png" % p.texture) as Texture2D
	var space := get_world_3d().direct_space_state
	var c := room.get_center()
	for i in int(p.per_room):
		var d := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
		var from := lm.global_transform * Vector3(c.x, room.position.y + rng.randf_range(float(p.heights_m[0]), float(p.heights_m[1])), c.z)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + lm.global_basis * d * room.size.length(), 1))
		if hit.is_empty():
			continue
		var n: Vector3 = hit.normal
		var dc := Decal.new()
		dc.texture_albedo = tex
		var s := rng.randf_range(float(p.size_m[0]), float(p.size_m[1]))
		dc.size = Vector3(s, 0.1, s)
		var side := n.cross(Vector3.UP).normalized()
		add_child(dc)
		dc.global_transform = Transform3D(Basis(side, n, side.cross(n)), hit.position)
		dc.distance_fade_enabled = true
		dc.distance_fade_begin = float(cfg.active_m)
		dc.distance_fade_length = 8.0


func _clutter(lm: Node3D, room: AABB, cfg: Dictionary, rng: RandomNumberGenerator, items: Array) -> void:
	var c: Dictionary = cfg.clutter
	var n := mini(int(room.size.x * room.size.z * float(c.per_m2)), int(c.max_per_room))
	var total := 0.0
	for k: String in c.mix:
		total += float(c.mix[k])
	var space := get_world_3d().direct_space_state
	var inv := global_transform.affine_inverse()
	for i in n:
		var pick := rng.randf() * total
		var kind := "litter"
		for k: String in c.mix:
			pick -= float(c.mix[k])
			if pick <= 0.0:
				kind = k
				break
		var local := Vector3(rng.randf_range(room.position.x + 0.4, room.end.x - 0.4), room.end.y - 0.1, rng.randf_range(room.position.z + 0.4, room.end.z - 0.4))
		var top := lm.global_transform * local
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * (room.size.y + 0.5), 1))
		if hit.is_empty() or absf((lm.global_transform.affine_inverse() * (hit.position as Vector3)).y - room.position.y) > 0.3:
			continue  # landed on furniture or nothing: skip rather than stack
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), inv * (hit.position as Vector3) + Vector3.UP * 0.005)
		var role := str(c.get("models", {}).get(kind, ""))
		if role != "":  # D-191: a real model against a wall, or nothing (no more box furniture in the middle of rooms)
			var w := _wall_near(hit.position as Vector3, float(cfg.get("decor", {}).get("wall_m", 1.2)))
			if not w.is_empty():
				_add_model(role, Transform3D(t.basis, inv * (w[0] as Vector3)), rng, cfg, inv.basis * (w[1] as Vector3))
			continue
		items.append([kind, t])


# 12-12: hand-made scenes (bonk_house, bonk_bunker) draw furniture as named boxes; each one named in
# interior_props.json name_roles keeps its collision but its box mesh is hidden and real models stand in (PropFit).
func _swap_named(lm: Node3D) -> void:
	var nr: Dictionary = PropFit.cfg().get("name_roles", {})
	if nr.is_empty() or PropFit.catalog().is_empty():
		return
	var inv := global_transform.affine_inverse()
	for child: Node in lm.get_children():
		var base := str(child.name)
		var cut := base.rfind("_")
		if cut > 0 and base.substr(cut + 1).is_valid_int():
			base = base.substr(0, cut)
		if not nr.has(base):
			continue
		var mi: MeshInstance3D = child if child is MeshInstance3D else child.get_node_or_null("Mesh") as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var r: Dictionary = nr[base]
		var t := inv * mi.global_transform
		var box := mi.mesh.get_aabb()
		var sz := box.size * t.basis.get_scale()
		var ax := t.basis.x.normalized()
		var az := t.basis.z.normalized()
		var o := t * box.get_center()
		var plan := PropFit.plan(str(r.role), o, ax, az, -sz * 0.5, sz * 0.5, r.get("ids", []), bool(r.get("tile", true)))
		if plan.is_empty():
			continue
		mi.visible = false
		for p: Array in plan:
			props.add(str(p[0]), p[1], p[2], p[3])


# 12-12 decor: rays down from below the ceiling; a hit on the floor gets a floor piece, a hit on a surface between
# table_h_m [min, max] above it gets a tabletop piece; anything else is skipped.
func _decor(lm: Node3D, room: AABB, cfg: Dictionary, rng: RandomNumberGenerator) -> void:
	var dc: Dictionary = cfg.get("decor", {})
	if dc.is_empty() or _decor_left <= 0:
		return
	var n := mini(int(room.size.x * room.size.z * float(dc.per_m2)), int(dc.max_per_room))
	var space := get_world_3d().direct_space_state
	var inv := global_transform.affine_inverse()
	var lm_inv := lm.global_transform.affine_inverse()
	var th: Array = dc.table_h_m
	var set_cfg: Dictionary = dc.get("sets", {}).get(str(_bcfg.get("decor_set", "")), dc)  # D-193: per building kind
	var floor_mix: Dictionary = set_cfg.get("floor_mix", dc.floor_mix)
	var table_mix: Dictionary = set_cfg.get("table_mix", dc.table_mix)
	var got := 0
	for i in n * int(dc.get("tries_each", 6)):  # D-191: most random spots don't fit (no wall near, no room), so retry
		if _decor_left <= 0 or got >= n:
			return
		var local := Vector3(rng.randf_range(room.position.x + 0.3, room.end.x - 0.3), room.end.y - 0.1, rng.randf_range(room.position.z + 0.3, room.end.z - 0.3))
		var top := lm.global_transform * local
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * (room.size.y + 0.5), 1))
		if hit.is_empty():
			continue
		var up := (lm_inv * (hit.position as Vector3)).y - room.position.y
		var mix: Dictionary
		if absf(up) < 0.2:
			mix = floor_mix
		elif up > float(th[0]) and up < float(th[1]) and (hit.normal as Vector3).y > 0.9:
			mix = table_mix
		else:
			continue
		var at := inv * (hit.position as Vector3)
		var wall := Vector3.ZERO
		if mix == floor_mix:  # D-191: floor pieces stand against a wall, not in the middle of the room
			var w := _wall_near(hit.position as Vector3, float(dc.get("wall_m", 1.2)))
			if w.is_empty():
				continue
			at = inv * (w[0] as Vector3)
			wall = inv.basis * (w[1] as Vector3)
		if _add_model(_pick_weighted(mix, rng), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at), rng, cfg, wall):
			_decor_left -= 1
			got += 1


func _pick_weighted(mix: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k: String in mix:
		total += float(mix[k])
	var pick := rng.randf() * total
	for k: String in mix:
		pick -= float(mix[k])
		if pick <= 0.0:
			return k
	return str(mix.keys()[0])


# A random model of `role` standing at t (local to this node; t.origin on the surface), size-jittered, into the
# PropStream. D-191: with wall_n (local, pointing into the room) it stands with its long side along that wall, backed
# onto it; it is only placed if all four corners of its footprint rest on the same surface (no overhang, no floating,
# not into furniture) and it doesn't overlap anything placed before. False if it didn't fit.
func _add_model(role: String, t: Transform3D, rng: RandomNumberGenerator, cfg: Dictionary, wall_n := Vector3.ZERO) -> bool:
	if _catalog.is_empty():
		if not FileAccess.file_exists("res://data/art/prop_catalog.json"):
			return false
		_catalog = DataLoader.load_json("res://data/art/prop_catalog.json").get("models", {})
		for id: String in _catalog:
			var r := str(_catalog[id].role)
			if not _by_role.has(r):
				_by_role[r] = []
			(_by_role[r] as Array).append(id)
	var ids: Array = _by_role.get(role, [])
	if ids.is_empty():
		return false
	var kinds := int(cfg.get("decor", {}).get("kinds_per_role", 0))
	if kinds > 0 and ids.size() > kinds:  # D-189: a building uses a few models per role (fewer textures in memory)
		var off := absi(hash(str(get_parent().name) + role)) % ids.size()
		ids = range(kinds).map(func(i: int) -> String: return ids[(off + i * 7) % ids.size()])
	var id: String = ids[rng.randi() % ids.size()]
	var m: Dictionary = _catalog[id]
	var mc: Array = m.centre
	var ms: Array = m.size
	var dc: Dictionary = cfg.get("decor", {})
	var jit: Array = dc.get("scale_jitter", [0.9, 1.1])
	var sc := rng.randf_range(float(jit[0]), float(jit[1]))
	var rot := t.basis
	var origin := t.origin
	if wall_n != Vector3.ZERO:
		var n := Vector3(wall_n.x, 0, wall_n.z).normalized()
		var along := n.cross(Vector3.UP)
		var x_long := float(ms[0]) >= float(ms[2])
		# long side along the wall; both bases right-handed (Z = X x Y)
		rot = Basis(along, Vector3.UP, along.cross(Vector3.UP)) if x_long else Basis(n, Vector3.UP, along)
		origin += n * (minf(float(ms[0]), float(ms[2])) * sc * 0.5 + 0.03)
	var hx := float(ms[0]) * sc * 0.5
	var hz := float(ms[2]) * sc * 0.5
	var foot := Vector2(origin.x, origin.z)
	var rad := maxf(hx, hz)
	for p: Vector3 in _placed:  # x, radius, z
		if foot.distance_to(Vector2(p.x, p.z)) < rad + p.y + float(dc.get("gap_m", 0.15)):
			return false
	var space := get_world_3d().direct_space_state
	for k in 4:  # every footprint corner must land on the surface the piece stands on (gravity, no overhang)
		var cl := origin + rot * Vector3(hx * (1.0 if k & 1 else -1.0) * 0.9, 0, hz * (1.0 if k & 2 else -1.0) * 0.9)
		var from := global_transform * (cl + Vector3.UP * 0.6)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.0, 1))
		if hit.is_empty() or absf((global_transform.affine_inverse() * (hit.position as Vector3)).y - origin.y) > 0.025:
			return false
	var from_up := global_transform * (origin + Vector3.UP * 0.05)
	var clear := space.intersect_ray(PhysicsRayQueryParameters3D.create(from_up, from_up + Vector3.UP * float(ms[1]) * sc, 1))
	if not clear.is_empty():
		return false  # something (a shelf, the table above) is in the way
	_placed.append(Vector3(foot.x, rad, foot.y))
	var rot_sc := rot.scaled(Vector3.ONE * sc)
	var shadows := maxf(float(ms[0]), maxf(float(ms[1]), float(ms[2]))) * sc > float(dc.get("shadow_min_m", 0.9))
	props.add(str(m.path), Transform3D(rot_sc.scaled(Vector3.ONE * float(m.get("base", 1.0))),
		origin + Vector3.UP * 0.003 - rot_sc * Vector3(float(mc[0]), float(mc[1]), float(mc[2]))),
		shadows, float(dc.get("visible_m", 22.0)))
	return true


# D-191: the nearest wall (any vertical collider) within `reach` of a floor point (world), searched at knee height in 8
# directions: [the floor point at its foot (world), its normal pointing back into the room], or [] if none.
func _wall_near(floor_p: Vector3, reach: float) -> Array:
	var space := get_world_3d().direct_space_state
	var from := floor_p + Vector3.UP * 0.4
	var best: Dictionary = {}
	var best_d := INF
	for k in 8:
		var d := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 8.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * reach, 1))
		if hit.is_empty() or absf((hit.normal as Vector3).y) > 0.3:
			continue
		var dist := from.distance_to(hit.position as Vector3)
		if dist < best_d:
			best_d = dist
			best = hit
	if best.is_empty():
		return []
	var n := Vector3((best.normal as Vector3).x, 0, (best.normal as Vector3).z).normalized()
	return [Vector3((best.position as Vector3).x, floor_p.y, (best.position as Vector3).z), n]


func _lights(lm: Node3D, cfg: Dictionary, rng: RandomNumberGenerator) -> void:
	var l: Dictionary = (cfg.lights as Dictionary).merged(_bcfg.get("lights", {}), true)  # D-218 S: a building may set its own shares
	for n: Node in lm.find_children("*", "Light3D", true, false):
		if n is DirectionalLight3D or n.has_meta("own_light"):  # D-218 F: lamps a fight switches itself
			continue
		var r := rng.randf()
		if r < float(l.dead):
			(n as Light3D).visible = false
			n.set_meta("interior_dead", true)
			dead += 1
		elif r < float(l.dead) + float(l.flicker):
			_flick.append(n as Light3D)
			_flick_base.append((n as Light3D).light_energy)
			_flick_hz.append(rng.randf_range(float(l.flicker_hz[0]), float(l.flicker_hz[1])))
			_flick_on.append(1.0)
		if not n.has_meta("interior_dead"):
			var lamp := n as Light3D
			lamp.shadow_blur = float(cfg.light_shadows.blur)
			lamp.shadow_bias = float(cfg.light_shadows.bias)
			# D-172/173 not the map cells (layer 11) nor people (layer 12, CharacterAnimator): the shadow then only
			# re-renders when a door or prop moves instead of every frame an animated person is in range (~2 ms)
			lamp.shadow_caster_mask = 0xFFFFF & ~(1024 | 2048)
			if lamp is OmniLight3D:
				(lamp as OmniLight3D).omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
			_lamps.append(lamp)


# One switch per room that has working lamps, on the wall nearest the room's centre at switch height.
func _switches(lm: Node3D, cfg: Dictionary) -> void:
	var sw: Dictionary = cfg.get("switch", {})
	if sw.is_empty():
		return
	var space := get_world_3d().direct_space_state
	var inv := lm.global_transform.affine_inverse()
	for ri in rooms.size():
		var room := rooms[ri]
		var lamps: Array[Light3D] = []
		for lamp in _lamps:
			var lp := inv * lamp.global_position
			if room.grow(0.3).has_point(lp):
				lamps.append(lamp)
		_room_lamps.append(lamps)
		room_on.append(1)
		if lamps.is_empty():
			_rockers.append(null)
			_rock_t.append(0.0)
			continue
		var best: Dictionary = {}
		var best_d := INF
		for off: Vector2 in [Vector2.ZERO, Vector2(0.25, 0.25), Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25)]:
			var c := lm.global_transform * Vector3(room.get_center().x + room.size.x * off.x, room.position.y + float(sw.height_m), room.get_center().z + room.size.z * off.y)
			for k in 4:
				var d := lm.global_basis * Vector3.FORWARD.rotated(Vector3.UP, k * PI * 0.5)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(c, c + d * room.size.length(), 1))
				if hit.is_empty() or absf((hit.normal as Vector3).dot(d)) < 0.5:   # (no normal: this place is inside something solid. D-227: a hotel's lift shaft)
					continue
				if c.distance_to(hit.position) < best_d:
					best_d = c.distance_to(hit.position)
					best = hit
			if not best.is_empty():
				break
		if best.is_empty():
			_rockers.append(null)
			_rock_t.append(0.0)
			continue
		var n: Vector3 = best.normal
		var body := StaticBody3D.new()
		body.collision_layer = 8  # interactables
		body.collision_mask = 0
		body.add_to_group("sport_spots")
		body.set_meta("target", self)
		body.set_meta("index", ri)
		body.set_meta("display_name", str(sw.label))
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.14, 0.18, 0.06)
		cs.shape = bs
		body.add_child(cs)
		var plate := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.08, 0.12, 0.012)
		plate.mesh = pm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(sw.color[0], sw.color[1], sw.color[2])
		mat.roughness = 0.6
		plate.material_override = mat
		body.add_child(plate)
		var rocker := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.022, 0.04, 0.012)
		rocker.mesh = rm
		rocker.material_override = mat
		rocker.position = Vector3(0, 0, 0.01)
		body.add_child(rocker)
		add_child(body)
		var side := n.cross(Vector3.UP).normalized()
		body.global_transform = Transform3D(Basis(-side, Vector3.UP, n), (best.position as Vector3) + n * 0.008)
		_rockers.append(rocker)
		_rock_t.append(1.0)


# E on a switch (player -> host): the host flips that room and tells everyone.
@rpc("any_peer", "call_local", "reliable")
func request_use(index: int) -> void:
	if not multiplayer.is_server() or index < 0 or index >= room_on.size():
		return
	room_on[index] = 0 if room_on[index] == 1 else 1
	_set_rooms.rpc(room_on)


@rpc("authority", "call_local", "reliable")
func _set_rooms(state: PackedByteArray) -> void:
	for ri in mini(state.size(), _room_lamps.size()):
		room_on[ri] = state[ri]
		for lamp: Light3D in _room_lamps[ri]:
			lamp.visible = state[ri] == 1 and not lamp.has_meta("interior_dead")


# Before / after for tests: the whole overlay off (lights back as built) or on.
func set_overlay(on: bool) -> void:
	for c in get_children():
		if c is ReflectionProbe or c is Decal or c == mess:
			(c as Node3D).visible = on
	for mi in shafts:
		mi.visible = on and mi.visible
	if not on:
		for i in _flick.size():
			_flick[i].light_energy = _flick_base[i]
		for lamp in _lamps:
			lamp.shadow_enabled = false
	for n: Node in get_parent().find_children("*", "Light3D", true, false):
		if n.has_meta("interior_dead"):
			(n as Light3D).visible = not on
	set_process(on)


func _exit_tree() -> void:
	for rp in probes:
		_all_probes.erase(rp)


# D-190: more than 16 reflection probes on screen overflowed the renderer's probe atlas and crashed the game (dense
# areas: downtown, the campus, Centennial). Every check_s the nearest max_live probes within live_m of the camera are
# on and every other one is off, whichever building they belong to.
static func _rank_probes(at: Vector3) -> void:
	var p: Dictionary = config().probe
	var live_m := float(p.get("live_m", 60.0))
	var hyst := float(p.get("hysteresis_m", 15.0))  # D-191: a shown probe re-renders (a hitch), so don't flip-flop
	var near: Array = []
	for rp in _all_probes:
		var d := _box_distance(rp, at) - (hyst if rp.visible else 0.0)
		if d < live_m:
			near.append([d, rp])
		else:
			_switch_probe(rp, false)
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var cap := int(p.get("max_live", 12))
	for i in range(cap, near.size()):  # off first: their slots are needed
		_switch_probe(near[i][1], false)
	for i in mini(cap, near.size()):
		_switch_probe(near[i][1], true)


# D-218: distance to the room's box (0 inside, a long hall counts from its near end), the centre only breaks ties.
static func _box_distance(rp: ReflectionProbe, at: Vector3) -> float:
	var l := rp.global_transform.affine_inverse() * at
	var out := (l.abs() - rp.size * 0.5).max(Vector3.ZERO)
	return out.length() + l.length() * 0.02


# D-218: a hidden probe KEEPS its slot in the renderer's atlas (16 slots), so after a few places the slots ran out and the
# game crashed. Taking it out of the scenario gives the slot back.
static func _switch_probe(rp: ReflectionProbe, on: bool) -> void:
	if rp.visible == on and rp.has_meta("placed"):
		return
	rp.set_meta("placed", true)
	rp.visible = on
	RenderingServer.instance_set_scenario(rp.get_instance(), rp.get_world_3d().scenario if on else RID())


# Probes built into a landmark (WornTrim.indoor) take part in the ranking too.
static func adopt_probes(lm: Node3D) -> void:
	for rp: ReflectionProbe in lm.find_children("Indoor_*", "ReflectionProbe", true, false):
		rp.visible = false
		_all_probes.append(rp)
		rp.tree_exiting.connect(func() -> void: _all_probes.erase(rp))


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		var now := Time.get_ticks_msec() * 0.001
		if now - _rank_at > float(config().probe.get("check_s", 0.5)):
			_rank_at = now
			_rank_probes(cam.global_position)
	if cam == null or cam.global_position.distance_to(global_position) > float(config().active_m):
		return
	_t += delta
	var low := float(config().lights.flicker_low)
	var k_ease := 1.0 - exp(-delta * float(config().lights.get("flicker_ease", 40.0)))
	for i in _flick.size():  # bursts of stutter between steady stretches; the filament eases, it doesn't snap
		var f := _flick_hz[i]
		var burst := sin(_t * 0.7 + f) > 0.55
		var on := not burst or fmod(_t * f + i * 0.37, 1.0) > 0.45
		_flick_on[i] = lerpf(_flick_on[i], 1.0 if on else low, k_ease)
		_flick[i].light_energy = _flick_base[i] * _flick_on[i]
	for i in _rockers.size():  # switch rockers ease over (anticipation-free flick, slight overshoot settle)
		if _rockers[i] != null:
			_rock_t[i] = lerpf(_rock_t[i], float(room_on[i]), 1.0 - exp(-delta * 18.0))
			_rockers[i].rotation.x = deg_to_rad(lerpf(14.0, -14.0, _rock_t[i]))
	_shadow_in -= delta
	if _shadow_in <= 0.0:
		_shadow_in = 0.5
		_pick_shadows(cam.global_position)
	_turn_in -= delta
	if _turn_in <= 0.0:
		_turn_in = 2.0
		_day_ambient()
		if not shafts.is_empty():
			_aim_shafts()


# D-171 the nearest `count` (tier) lit lamps that reach the camera cast shadows; the rest don't (no per-frame cost).
func _pick_shadows(at: Vector3) -> void:
	var count := int(Graphics.setting("light_shadows", 0))
	var picked := 0
	var used: Array[Light3D] = []
	while picked < count:
		var best: Light3D = null
		var best_d := INF
		for lamp in _lamps:
			if lamp in used or not lamp.visible:
				continue
			var reach := (lamp as OmniLight3D).omni_range if lamp is OmniLight3D else (lamp as SpotLight3D).spot_range
			var d := lamp.global_position.distance_to(at)
			if d < reach + 2.0 and d < best_d:
				best_d = d
				best = lamp
		if best == null:
			break
		used.append(best)
		picked += 1
	for lamp in _lamps:
		lamp.shadow_enabled = lamp in used


# D-171 the probes' flat ambient follows the daylight outside.
func _day_ambient() -> void:
	if probes.is_empty():
		return
	var p: Dictionary = config().probe
	var dn := get_tree().get_first_node_in_group("daynight")
	var night := float(dn.night()) if dn else 0.0
	var c := Color(p.ambient[0], p.ambient[1], p.ambient[2]).lerp(Color(p.ambient_night[0], p.ambient_night[1], p.ambient_night[2]), night)
	for rp in probes:
		rp.ambient_color = c * float(rp.get_meta("dim", 1.0))  # D-218 F: the lights are out in there


# Points every beam along the sunlight and sets its strength: none at night or when the sun is behind the opening.
func _aim_shafts() -> void:
	var s: Dictionary = config().shafts
	var dn := get_tree().get_first_node_in_group("daynight")
	if _sun == null:
		_sun = get_tree().root.find_child("Sun", true, false) as DirectionalLight3D
	var sun_dir := -_sun.global_basis.z if _sun else Vector3.DOWN  # the way the light travels
	var day := 1.0 - float(dn.night()) if dn else 1.0
	for i in shafts.size():
		var into := -_shaft_out[i]
		var facing := into.dot(sun_dir)
		var power := clampf(facing * 1.5, 0.0, 1.0) * day * float(s.energy)
		var mi := shafts[i]
		mi.visible = power > 0.01
		if not mi.visible:
			continue
		var length := float(s.length_m)
		var fwd := sun_dir.normalized()
		var up := Vector3.UP if absf(fwd.y) < 0.95 else Vector3.RIGHT
		var b := Basis.looking_at(fwd, up).scaled(Vector3(float(s.width_m), float(s.width_m) * 0.8, length))
		mi.global_transform = Transform3D(b, _shaft_at[i] + fwd * length * 0.5)  # from the opening inward
		(mi.material_override as ShaderMaterial).set_shader_parameter("strength", power)
