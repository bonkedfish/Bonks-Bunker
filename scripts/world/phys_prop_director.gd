# PhysPropDirector — D-153 physics props (cans, bottles, boxes, lawn chairs, bikes, glass panes) from the cells'
# PhysSpots (map import). Host-authoritative: the host alone simulates them as RigidBody3D (layer `layer`, asleep
# until touched) within active_m of any player, at most per_cell_max per cell and total_max overall; players and
# zombies ("hittable") walking into one kick it, CombatWorld.host_fire calls host_shot() so shots push them and
# break glass, D-155 HordeMotion calls host_horde() so a pushing horde breaks glass / tips shelves; a hard impact makes a noise zombies hear (ZombieDirector.host_noise) and fast enough breaks glass.
# Clients only draw them (MeshInstance3D per prop within active_m of their camera) and move them from the host's
# snapshots (unreliable, snapshot_hz, interpolated); where a moved prop came to rest and which ones broke go out
# reliably (and to late joiners). Session state only - props are clutter, not saved.
# Main adds it as "PhysProps" (group "phys_props"); fixed name so its RPCs have the same path on every peer.
# D-173: kinds listed in from_clutter also come from the cells' clutter MultiMeshes (curbside trash cans): every peer
# turns those instances into spots, drops their static collider, and hides the static instance while the prop is
# drawn (or for good once it has moved). A kind with "spill" that comes to rest tipped over leaves a litter fan at
# its mouth (decoration, every peer, pooled).
# Numbers: data/tuning/physics_props.json. Depends on: DataLoader, WorldStreamer (near_loaded, cells' PhysSpots),
# ZombieDirector (group "zombie_director", host_noise), Sfx, groups "players" / "hittable".
class_name PhysPropDirector
extends Node3D

const DATA_PATH := "res://data/tuning/physics_props.json"
const MADE_AT_ONCE := 3

var t: Dictionary
var noise_events := 0          # host: impacts that made a noise (tests)
var breaks := 0                # glass broken this session (every peer)
var _bodies := {}              # host: id -> RigidBody3D
var _visuals := {}             # clients: id -> Node3D
var _targets := {}             # clients: id -> Transform3D from the last snapshot
var _rest := {}                # id -> Transform3D where a moved prop came to rest
var _broken := {}              # id -> true
var _spots := {}               # id -> [kind, Transform3D (body centre)]
var _spot_cell := {}           # id -> Vector2i
var _by_cell := {}             # D-227 Vector2i -> ids: only the cells round people are looked through (thousands of spots twice a second before)
var _seen_cells := {}          # Vector2i -> the cell node's instance id when its spots were read
var _speed := {}               # host: id -> speed last physics tick
var _noise_cd := {}            # host: id -> seconds until it may make a noise again
var _last := {}                # host: mover instance id -> last position
var _meshes := {}              # kind -> Mesh
var _mats := {}                # kind -> Array[Material]
var _shapes := {}              # kind -> Shape3D
var _half := {}                # kind -> half height
var _scan_in := 0.0
var _snap_in := 0.0
var _ids := PackedInt32Array()
var _xf := PackedFloat32Array()
var _q := PhysicsRayQueryParameters3D.new()
var _streamer: Node
var _shards: Array[GPUParticles3D] = []
var _shard_i := 0
var _clutter_src := {}         # D-173 id -> [MultiMeshInstance3D, instance index, Transform3D] (spots from clutter)
var _spilled := {}             # id -> true
var _spills: Array[MultiMeshInstance3D] = []
var _spill_i := 0


func _ready() -> void:
	add_to_group("phys_props")
	t = DataLoader.load_json(DATA_PATH)
	if t.is_empty():
		set_process(false)
		set_physics_process(false)
		return
	for k: String in t.kinds:
		_build_kind(k, t.kinds[k])
	_q.collision_mask = int(t.layer)
	for i in 4:
		_shards.append(_shard_emitter())
	NetState.on_join(self, _on_peer_connected)  # D-221


func _build_kind(k: String, d: Dictionary) -> void:
	var mats: Array[Material] = []
	var mesh: Mesh
	var shape: Shape3D
	var half := 0.0
	match str(d.mesh):
		"cylinder":
			var c := CylinderMesh.new()
			c.top_radius = float(d.size[0])
			c.bottom_radius = float(d.size[0])
			c.height = float(d.size[1])
			c.radial_segments = 8
			c.rings = 1
			mesh = c
			var cs := CylinderShape3D.new()
			cs.radius = float(d.size[0])
			cs.height = float(d.size[1])
			shape = cs
			half = float(d.size[1]) * 0.5
		"box":
			var b := BoxMesh.new()
			b.size = Vector3(d.size[0], d.size[1], d.size[2])
			mesh = b
			var bs := BoxShape3D.new()
			bs.size = b.size
			shape = bs
			half = float(d.size[1]) * 0.5
		"shelf":  # D-155 a metal store shelf with junk on it, centred like the box
			mesh = _shelf_mesh(Vector3(d.size[0], d.size[1], d.size[2]))
			var bs := BoxShape3D.new()
			bs.size = Vector3(d.size[0], d.size[1], d.size[2])
			shape = bs
			half = float(d.size[1]) * 0.5
		"clutter", "res":  # D-173 clutter: the source MultiMesh's own mesh (set per prop in _mesh_node)
			mesh = load(str(d.res)) as Mesh if d.has("res") else null
			var bs := BoxShape3D.new()
			bs.size = Vector3(d.shape[0], d.shape[1], d.shape[2])
			shape = bs
			half = float(d.shape[1]) * 0.5
	for col: Array in d.get("colors", [[1.0, 1.0, 1.0]]):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(float(col[0]), float(col[1]), float(col[2]), float(d.get("alpha", 1.0)))
		m.metallic = float(d.get("metallic", 0.0))
		m.roughness = 0.35 if bool(d.glass) else 0.8
		if float(d.get("alpha", 1.0)) < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mats.append(m)
	_meshes[k] = mesh
	_mats[k] = mats
	_shapes[k] = shape
	_half[k] = half


static func _shelf_mesh(sz: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := sz * 0.5
	var w := Color(1, 1, 1)
	for sx: float in [-1.0, 1.0]:
		for sz2: float in [-1.0, 1.0]:
			InteriorMesh._box(st, Transform3D(), Vector3(sx * (h.x - 0.02), 0.0, sz2 * (h.z - 0.02)), Vector3(0.02, h.y, 0.02), w)
	for k in 4:
		var y := -h.y + 0.1 + k * (sz.y - 0.2) / 3.0
		InteriorMesh._box(st, Transform3D(), Vector3(0, y, 0), Vector3(h.x, 0.012, h.z), w * 0.9)
		for j in 3:  # junk on the shelf
			if (k + j) % 2 == 0:
				InteriorMesh._box(st, Transform3D(), Vector3(-h.x * 0.6 + j * h.x * 0.6, y + 0.09, 0.0), Vector3(0.1, 0.08, 0.1), Color(0.6, 0.45, 0.3))
	st.generate_normals()
	return st.commit()


func _process(delta: float) -> void:
	if _streamer == null:
		_streamer = get_tree().get_first_node_in_group("world_streamer")
		if _streamer == null:
			return
	_scan_in -= delta
	if _scan_in <= 0.0:
		_scan_in = 0.5
		_read_spots()
		if multiplayer.is_server():
			_host_activate()
		else:
			_client_show()
	if not multiplayer.is_server():
		var k := minf(1.0, delta * 12.0)
		for id: int in _targets:
			var v: Node3D = _visuals.get(id)
			if v:
				v.transform = v.transform.interpolate_with(_targets[id], k)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or _bodies.is_empty():
		return
	_kicks(delta)
	for id: int in _bodies:
		var b: RigidBody3D = _bodies[id]
		_speed[id] = b.linear_velocity.length()
		if _noise_cd.has(id):
			_noise_cd[id] = float(_noise_cd[id]) - delta
	_snap_in -= delta
	if _snap_in <= 0.0:
		_snap_in = 1.0 / float(t.snapshot_hz)
		_send_snapshot()


# --- spots ------------------------------------------------------------------------

# D-221 the spots of cells that are gone are forgotten (a long ride left thousands behind, looked through twice a second); not those of props
# that were moved or broken: they must be so when somebody comes back.
func _forget_spots() -> void:
	var gone := {}
	for c: Vector2i in _seen_cells.keys():
		if not _streamer.near_loaded.has(c):
			gone[c] = true
			_seen_cells.erase(c)
	if gone.is_empty():
		return
	for id: int in _spots.keys():
		if gone.has(_spot_cell[id]) and not (_rest.has(id) or _broken.has(id) or _bodies.has(id) or _visuals.has(id)):
			(_by_cell.get(_spot_cell[id], []) as Array).erase(id)
			_spots.erase(id)
			_spot_cell.erase(id)
			_clutter_src.erase(id)


func _read_spots() -> void:
	_forget_spots()
	var read := false
	for c: Vector2i in _streamer.near_loaded:
		var cell: Node = _streamer.near_loaded[c]
		if int(_seen_cells.get(c, 0)) == cell.get_instance_id():
			continue  # read already (a reloaded cell is a new node: read again, its clutter copies are new)
		if read:
			_scan_in = 0.0  # D-227 one new cell a frame
			return
		if not _places_known(cell):
			continue  # D-227 the places of its trash cans are on their way from the graphics card
		var holder := cell.get_node_or_null("PhysSpots")
		read = true
		_seen_cells[c] = cell.get_instance_id()
		_read_clutter(c, cell)
		if holder == null:
			continue
		var list: Array = holder.get_meta("spots", [])
		for i in list.size():
			var s: Array = list[i]
			var kind := str(s[0])
			if not t.kinds.has(kind):
				continue
			var id := _id(c, i)
			var basis := Basis(Vector3.UP, float(s[2])) * Basis(Vector3.RIGHT, -float(s[3]))
			_spots[id] = [kind, Transform3D(basis, (s[1] as Vector3) + Vector3.UP * float(_half[kind]))]
			if not _spot_cell.has(id):
				_by_cell.get_or_add(c, []).append(id)
			_spot_cell[id] = c


func _solid_at(solid: Dictionary, p: Vector3) -> CollisionShape3D:
	for x in [-1, 0, 1]:
		for z in [-1, 0, 1]:
			for cs: Node in solid.get(Vector2i(floori(p.x) + x, floori(p.z) + z), []):
				var s := cs as CollisionShape3D
				if s and not s.disabled and Vector2(s.global_position.x - p.x, s.global_position.z - p.z).length() < 0.35:
					return s
	return null


func _loose_kind(m: Node) -> String:
	var fc: Dictionary = t.get("from_clutter", {})
	var kind := ""
	for prefix: String in fc:
		if str(m.name).begins_with(prefix):
			kind = str(fc[prefix])
	return kind if t.kinds.has(kind) else ""


func _places_known(cell: Node) -> bool:
	var clutter := cell.get_node_or_null("Clutter")
	var all := true
	for m: Node in clutter.get_children() if clutter else []:
		if m is MultiMeshInstance3D and _loose_kind(m) != "":
			all = MeshPlaces.known((m as MultiMeshInstance3D).multimesh) and all
	return all


# D-173 clutter instances of the from_clutter kinds become spots 700.. of their cell; their static colliders go.
func _read_clutter(c: Vector2i, cell: Node) -> void:
	var fc: Dictionary = t.get("from_clutter", {})
	var clutter := cell.get_node_or_null("Clutter")
	if fc.is_empty() or clutter == null:
		return
	var solid := {}  # D-227 square metre -> colliders there (every can looked through all 700 of the cell before)
	var holder := clutter.get_node_or_null("Colliders")
	var n := 700
	for m: Node in clutter.get_children():
		var mmi := m as MultiMeshInstance3D
		if mmi == null:
			continue
		var kind := _loose_kind(m)
		if kind == "":
			continue
		for j in mmi.multimesh.instance_count:
			if n >= 999:
				return
			var xf := mmi.global_transform * MeshPlaces.at(mmi.multimesh, j)
			var id := _id(c, n)
			n += 1
			_spots[id] = [kind, Transform3D(Basis(Vector3.UP, xf.basis.get_euler().y), xf.origin + Vector3.UP * float(_half[kind]))]
			if not _spot_cell.has(id):
				_by_cell.get_or_add(c, []).append(id)
			_spot_cell[id] = c
			_clutter_src[id] = [mmi, j, MeshPlaces.at(mmi.multimesh, j)]
			if holder and solid.is_empty():
				for cs: Node in holder.get_children():
					var q := (cs as Node3D).global_position
					solid.get_or_add(Vector2i(floori(q.x), floori(q.z)), []).append(cs)
			var s := _solid_at(solid, xf.origin)
			if s:
				s.disabled = true
			if _rest.has(id) or _bodies.has(id) or _visuals.has(id):
				_hide_static(id, true)


# D-173 the static clutter copy of a prop hides while the prop is drawn, and for good once it has moved.
func _hide_static(id: int, hide_it: bool) -> void:
	var src: Array = _clutter_src.get(id, [])
	if src.is_empty() or not is_instance_valid(src[0]):
		return
	if not hide_it and _rest.has(id):
		return
	var mm: MultiMesh = (src[0] as MultiMeshInstance3D).multimesh
	MeshPlaces.move(mm, int(src[1]), Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), (src[2] as Transform3D).origin) if hide_it else src[2])


# D-173 a "spill" kind that came to rest tipped over leaves litter fanned out from its mouth (every peer, pooled).
func _spill(id: int, xf: Transform3D) -> void:
	var d: Dictionary = t.kinds[_spots[id][0]]
	if not d.has("spill") or _spilled.has(id) or xf.basis.y.normalized().dot(Vector3.UP) > 0.5:
		return
	_spilled[id] = true
	var sp: Dictionary = d.spill
	if _spills.is_empty():
		for i in int(t.get("spills_max", 8)):
			var mmi := MultiMeshInstance3D.new()
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			var bm := BoxMesh.new()
			bm.size = Vector3(0.14, 0.012, 0.1)
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.roughness = 0.9
			bm.material = mat
			mm.mesh = bm
			mm.instance_count = int(sp.count)
			mmi.multimesh = mm
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = float(t.despawn_m)
			mmi.top_level = true
			add_child(mmi)
			_spills.append(mmi)
	var node := _spills[_spill_i]
	_spill_i = (_spill_i + 1) % _spills.size()
	var out := xf.basis.y
	out.y = 0.0
	out = out.normalized() if out.length() > 0.01 else Vector3.FORWARD
	var mouth := xf.origin + out * float(_half[_spots[id][0]])
	var rng := RandomNumberGenerator.new()
	rng.seed = id
	var cols: Array = sp.colors
	var mm := node.multimesh
	for i in mm.instance_count:
		var r := rng.randf() * float(sp.reach_m)
		var a := rng.randf_range(-0.6, 0.6)
		var p := mouth + out.rotated(Vector3.UP, a) * r
		p.y = xf.origin.y - float(_half[_spots[id][0]]) + 0.01
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.4)), p - node.global_position))
		var col: Array = cols[i % cols.size()]
		mm.set_instance_color(i, Color(col[0], col[1], col[2]))
	node.global_transform = Transform3D.IDENTITY


func _id(c: Vector2i, i: int) -> int:
	return ((c.x + 100) * 1000 + (c.y + 100)) * 1000 + i


func _start_xf(id: int) -> Transform3D:
	return _rest.get(id, _spots[id][1])


# --- host ---------------------------------------------------------------------------

func _host_activate() -> void:
	var players := get_tree().get_nodes_in_group("players")
	var active_m := float(t.active_m)
	var despawn_m := float(t.despawn_m)
	for id: int in _bodies.keys():
		var b: RigidBody3D = _bodies[id]
		if _near_any(players, b.global_position, despawn_m) or not b.sleeping:
			continue
		_bodies.erase(id)
		_speed.erase(id)
		b.queue_free()
		_hide_static(id, false)
	var per_cell := {}
	for id: int in _bodies:
		per_cell[_spot_cell[id]] = int(per_cell.get(_spot_cell[id], 0)) + 1
	var made := 0
	for c: Vector2i in _cells_near(players.map(func(p: Node3D) -> Vector3: return p.global_position), active_m):
		for id: int in _by_cell.get(c, []):
			if _bodies.size() >= int(t.total_max):
				return
			if int(per_cell.get(c, 0)) >= int(t.per_cell_max):
				break
			if _bodies.has(id) or _broken.has(id):
				continue
			var xf := _start_xf(id)
			if not _near_any(players, xf.origin, active_m):
				continue
			_bodies[id] = _make_body(id, xf)
			_hide_static(id, true)
			per_cell[c] = int(per_cell.get(c, 0)) + 1
			made += 1
			if made >= MADE_AT_ONCE:   # D-227 the rest in the next frames
				_scan_in = 0.0
				return


# The loaded cells with anything within r (and a little for props that were kicked over the border) of these places.
func _cells_near(places: Array, r: float) -> Array:
	return _streamer.near_loaded.keys().filter(func(c: Vector2i) -> bool:
		var box: Rect2 = _streamer.grid.rect_of(c).grow(r + 10.0)
		return places.any(func(p: Vector3) -> bool: return box.has_point(Vector2(p.x, p.z))))


func _near_any(players: Array, p: Vector3, r: float) -> bool:
	for pl in players:
		if (pl as Node3D).global_position.distance_to(p) < r:
			return true
	return false


func _make_body(id: int, xf: Transform3D) -> RigidBody3D:
	var kind: String = _spots[id][0]
	var d: Dictionary = t.kinds[kind]
	var b := RigidBody3D.new()
	b.name = "P%d" % id
	b.mass = float(d.mass)
	b.collision_layer = int(t.layer)
	b.collision_mask = 1 | int(t.layer)
	b.can_sleep = true
	b.contact_monitor = true
	b.max_contacts_reported = 1
	var col := CollisionShape3D.new()
	col.shape = _shapes[kind]
	b.add_child(col)
	b.add_child(_mesh_node(id, kind))
	b.continuous_cd = bool(d.glass)  # thin panes / bottles must not tunnel through the ground
	add_child(b)
	_q.from = xf.origin + Vector3.UP * 1.0  # stand it on what's really there (a raised sidewalk, a curb), not the
	_q.to = xf.origin + Vector3.DOWN * 1.0  # height field the import used, so it doesn't start buried
	_q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(_q)
	_q.collision_mask = int(t.layer)
	if not hit.is_empty():
		xf.origin.y = float(hit.position.y) + float(_half[kind]) + 0.01
	b.global_transform = xf
	b.sleeping = true
	b.body_entered.connect(_impact.bind(id))
	b.sleeping_state_changed.connect(_on_sleep.bind(id))
	return b


func _mesh_node(id: int, kind: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[kind]
	var mats: Array = _mats[kind]
	if str(t.kinds[kind].mesh) == "clutter" and _clutter_src.has(id) and is_instance_valid(_clutter_src[id][0]):
		mi.mesh = ((_clutter_src[id][0] as MultiMeshInstance3D).multimesh).mesh  # its own look, materials included
	else:
		mi.material_override = mats[id % mats.size()]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if float(_half[kind]) < 0.2 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.visibility_range_end = float(t.active_m) + 10.0
	if str(t.kinds[kind].mesh) in ["res", "clutter"]:
		mi.position.y = -float(_half[kind])
	return mi


# Players and zombies walking into a prop kick it along their own motion.
func _kicks(delta: float) -> void:
	var reach := float(t.kick_reach_m)
	for m in get_tree().get_nodes_in_group("hittable"):
		var mover := m as Node3D
		if mover == null:
			continue
		var key := mover.get_instance_id()
		var p := mover.global_position
		var last: Vector3 = _last.get(key, p)
		_last[key] = p
		var v := (p - last) / maxf(delta, 0.001)
		v.y = 0.0
		if v.length_squared() < 0.5 or v.length_squared() > 225.0:
			continue  # standing still, or a teleport / spawn (not walking)
		for id: int in _bodies:
			var b: RigidBody3D = _bodies[id]
			var bp := b.global_position
			if absf(bp.y - p.y) > 1.2 or Vector2(bp.x - p.x, bp.z - p.z).length() > reach + float(_half[_spots[id][0]]):
				continue
			var hv := b.linear_velocity
			if Vector2(hv.x, hv.z).length() > v.length() * 0.8:
				continue  # already going
			b.sleeping = false
			b.apply_central_impulse((v * float(t.kick_mult) + Vector3.UP * 1.2) * b.mass)
			b.apply_torque_impulse(Vector3(v.z, 0.0, -v.x) * b.mass * 0.05)


# D-155 HordeMotion: where horde_min zombies stand within horde_m of a prop it gets pushed from their middle - glass
# breaks, a shelf tips over (an impulse at its top), anything else is shoved. zombies = their positions.
func host_horde(zombies: PackedVector3Array) -> int:
	var pushed := 0
	var r := float(t.horde_m)
	for id: int in _bodies.keys():
		var b: RigidBody3D = _bodies.get(id)
		if b == null:
			continue
		var bp := b.global_position
		var n := HordeRules.crowd(zombies, bp, r)
		if n < int(t.horde_min):
			continue
		var d: Dictionary = t.kinds[_spots[id][0]]
		pushed += 1
		if bool(d.glass):
			_host_break(id)
			continue
		var away := bp - HordeRules.centre(zombies, bp, r)
		away.y = 0.0
		away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
		b.sleeping = false
		if str(_spots[id][0]) == "shelf":
			b.apply_impulse(away * b.mass * float(t.horde_tip), Vector3.UP * float(_half["shelf"]) * 0.9)
		else:
			b.apply_central_impulse((away * 2.0 + Vector3.UP * 0.5) * b.mass)
	return pushed


# CombatWorld.host_fire: a shot from `from` to `to` pushes the first prop on the line and breaks glass.
func host_shot(from: Vector3, to: Vector3) -> void:
	if _bodies.is_empty():
		return
	_q.from = from
	_q.to = to + (to - from).normalized() * 0.2
	var hit := get_world_3d().direct_space_state.intersect_ray(_q)
	if hit.is_empty():
		return
	var b := hit.collider as RigidBody3D
	if b == null:
		return
	var id := int(str(b.name).trim_prefix("P"))
	if not _bodies.has(id):
		return
	if bool(t.kinds[_spots[id][0]].glass):
		_host_break(id)
		return
	b.sleeping = false
	b.apply_impulse((to - from).normalized() * float(t.shot_impulse), hit.position - b.global_position)


# D-224 host: the tornado pulls loose things in and up. push = m/s a call at the middle, nothing at reach_m; glass breaks near it.
func host_wind(at: Vector3, reach_m: float, push: float) -> void:
	for id: int in _bodies.keys():
		var b: RigidBody3D = _bodies[id]
		var off := at - b.global_position
		off.y = 0.0
		var d := off.length()
		if d > reach_m:
			continue
		var k := 1.0 - d / reach_m
		if bool(t.kinds[_spots[id][0]].glass) and k > 0.6:
			_host_break(id)
			continue
		var pull := off / maxf(d, 0.1)
		b.sleeping = false
		b.apply_central_impulse((pull * push + Vector3(-pull.z, 0.0, pull.x) * push * 1.2 + Vector3.UP * push * 1.6 * k) * k * b.mass)


func _impact(_other: Node, id: int) -> void:
	if not _bodies.has(id):
		return
	var d: Dictionary = t.kinds[_spots[id][0]]
	var s := float(_speed.get(id, 0.0))
	if bool(d.glass) and s > float(d.break_speed):
		_host_break.call_deferred(id)
		return
	if s > float(d.noise_speed) and float(_noise_cd.get(id, 0.0)) <= 0.0:
		_noise_cd[id] = 0.6
		_host_noise((_bodies[id] as Node3D).global_position, float(d.noise_m))
		_fx_hit.rpc((_bodies[id] as Node3D).global_position, str(d.sound))


func _host_noise(at: Vector3, r: float) -> void:
	noise_events += 1
	var zd := get_tree().get_first_node_in_group("zombie_director")
	if zd and zd.has_method("host_noise"):
		zd.host_noise(at, r)


func _host_break(id: int) -> void:
	if not _bodies.has(id):
		return
	var b: RigidBody3D = _bodies[id]
	var at := b.global_position
	var d: Dictionary = t.kinds[_spots[id][0]]
	_bodies.erase(id)
	b.queue_free()
	_host_noise(at, float(d.get("break_noise_m", d.noise_m)))
	_fx_break.rpc(id, at)


func _on_sleep(id: int) -> void:
	var b: RigidBody3D = _bodies.get(id)
	if b == null or not b.sleeping:
		return
	var xf := b.global_transform
	if xf.origin.distance_to((_spots[id][1] as Transform3D).origin) < 0.05 and not _rest.has(id):
		return
	_rest[id] = xf
	_fx_rest.rpc(id, xf)
	_hide_static(id, true)
	_spill(id, xf)


func _send_snapshot() -> void:
	_ids.resize(0)
	_xf.resize(0)
	for id: int in _bodies:
		var b: RigidBody3D = _bodies[id]
		if b.sleeping:
			continue
		var xf := b.global_transform
		var q := xf.basis.get_rotation_quaternion()
		_ids.append(id)
		_xf.append_array([xf.origin.x, xf.origin.y, xf.origin.z, q.x, q.y, q.z, q.w])
	if _ids.is_empty() or multiplayer.get_peers().is_empty():
		return
	for p: Node3D in get_tree().get_nodes_in_group("players"):  # D-221 only the props near each guest, 30 a packet
		var peer := int(p.get("peer_id"))
		if peer <= 1 or not peer in multiplayer.get_peers():
			continue
		var ids := PackedInt32Array()
		var xf := PackedFloat32Array()
		for i in _ids.size():
			var o := i * 7
			if Vector3(_xf[o], _xf[o + 1], _xf[o + 2]).distance_to(p.global_position) > float(t.despawn_m):
				continue
			ids.append(_ids[i])
			xf.append_array(_xf.slice(o, o + 7))
			if ids.size() == 30:
				_snap.rpc_id(peer, ids, xf)
				ids = PackedInt32Array()
				xf = PackedFloat32Array()
		if not ids.is_empty():
			_snap.rpc_id(peer, ids, xf)


func _on_peer_connected(peer: int) -> void:
	if not multiplayer.is_server():
		return
	var ids := PackedInt32Array()
	var xfs: Array = []
	for id: int in _rest:
		ids.append(id)
		xfs.append(_rest[id])
	_sync_state.rpc_id(peer, ids, xfs, PackedInt32Array(_broken.keys()))


# --- every peer / clients ------------------------------------------------------------

func _client_show() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var active_m := float(t.active_m)
	for id: int in _visuals.keys():
		var v: Node3D = _visuals[id]
		if v.global_position.distance_to(eye) > float(t.despawn_m) or _broken.has(id) or not _streamer.near_loaded.has(_spot_cell[id]):
			_visuals.erase(id)
			_targets.erase(id)
			v.queue_free()
			_hide_static(id, false)
	var per_cell := {}
	for id: int in _visuals:
		per_cell[_spot_cell[id]] = int(per_cell.get(_spot_cell[id], 0)) + 1
	var made := 0
	for c: Vector2i in _cells_near([eye], active_m):
		for id: int in _by_cell.get(c, []):
			if _visuals.size() >= int(t.total_max):
				return
			if int(per_cell.get(c, 0)) >= int(t.per_cell_max):
				break
			if _visuals.has(id) or _broken.has(id):
				continue
			var xf := _start_xf(id)
			if xf.origin.distance_to(eye) > active_m:
				continue
			var holder := Node3D.new()
			holder.add_child(_mesh_node(id, _spots[id][0]))
			add_child(holder)
			holder.transform = xf
			_visuals[id] = holder
			_hide_static(id, true)
			per_cell[c] = int(per_cell.get(c, 0)) + 1
			made += 1
			if made >= MADE_AT_ONCE:
				_scan_in = 0.0
				return


@rpc("authority", "call_remote", "unreliable")
func _snap(ids: PackedInt32Array, xf: PackedFloat32Array) -> void:
	for i in ids.size():
		var o := i * 7
		_targets[ids[i]] = Transform3D(Basis(Quaternion(xf[o + 3], xf[o + 4], xf[o + 5], xf[o + 6])), Vector3(xf[o], xf[o + 1], xf[o + 2]))


@rpc("authority", "call_remote", "reliable")
func _fx_rest(id: int, xf: Transform3D) -> void:
	_rest[id] = xf
	_targets[id] = xf
	_hide_static(id, true)
	if _spots.has(id):
		_spill(id, xf)


@rpc("authority", "call_remote", "reliable")
func _sync_state(ids: PackedInt32Array, xfs: Array, broken: PackedInt32Array) -> void:
	for i in ids.size():
		_rest[ids[i]] = xfs[i]
		_targets[ids[i]] = xfs[i]
		_hide_static(ids[i], true)
		if _spots.has(ids[i]):
			_spill(ids[i], xfs[i])
	for id in broken:
		_broken[id] = true


@rpc("authority", "call_local", "reliable")
func _fx_break(id: int, at: Vector3) -> void:
	_broken[id] = true
	breaks += 1
	var v: Node3D = _visuals.get(id)
	if v:
		_visuals.erase(id)
		_targets.erase(id)
		v.queue_free()
	var p := _shards[_shard_i]
	_shard_i = (_shard_i + 1) % _shards.size()
	p.global_position = at
	p.restart()
	Sfx.play_at("glass_break", at)


@rpc("authority", "call_local", "unreliable")
func _fx_hit(at: Vector3, sound: String) -> void:
	Sfx.play_at(sound, at)


# A one-shot burst of glass shards (pooled, 4 alive at most).
func _shard_emitter() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 24
	p.lifetime = 1.2
	p.explosiveness = 1.0
	p.top_level = true
	p.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 80.0
	pm.initial_velocity_min = 1.5
	pm.initial_velocity_max = 4.0
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.04, 0.03)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.85, 0.9, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.metallic = 0.5
	m.roughness = 0.1
	q.material = m
	p.draw_pass_1 = q
	add_child(p)
	return p
