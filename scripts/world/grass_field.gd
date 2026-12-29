# GrassField — 3D grass around the camera (D-115). Main child "Grass", group "grass", every peer (presentation
# only; nothing networked, nothing collides).
# The ground around the camera is split into chunk_m squares; every chunk within the graphics tier's radius_m
# gets one MultiMesh of grass clumps (pooled nodes, built a slice of build_ms a frame, nearest first).
# Where clumps go: density per m2 x the cell's grass mask (tools/map_import/build_grass_masks: low on roads,
# none on buildings / water / greens), then a ray down onto the cell's "Terrain" body - if it hits anything else
# (a building, a landmark floor, a car) there is no clump. A chunk is seeded from its coordinates, so it looks the
# same every time it is rebuilt. Low tier: off. Masks load and unload with their cells (WorldStreamer signals).
# D-219: a clump is a tuft of real blades (3 cards from the plant atlas); which kind grows where, how high and how thick
# comes from two noises over the map and grass.json zones: rough lawn with clover, meadow, seed heads, dead straw.
# Perf: one draw call per chunk, no shadows; ~250 rays per chunk build, only when the camera reaches new ground.
# D-227: mask values inside grass.json mown.band are mown turf: short tufts, also on the solid paint ("Paving"), the value says how tall.
# D-219: bending, trails and shots come from PlantReactor (shaders/plant_react.gdshaderinc).
# Depends on: DataLoader, data/tuning/grass.json, shaders/grass.gdshader, Graphics autoload, WorldStreamer.
class_name GrassField
extends Node3D

const TUNING := "res://data/tuning/grass.json"
const SHADER := preload("res://shaders/grass.gdshader")
const TERRAIN_MASK := 1

var _reading := {}  # D-221 F mask file -> cell
var _stands: Array = []  # D-222 [Vector2, radius] of the vendors
var built_count := 0  # chunks built so far (tests)
var build_ms := 0.0  # time the last chunk build took (tests / perf)
var active: Dictionary = {}  # Vector2i chunk -> MultiMeshInstance3D

var _t: Dictionary
var _density := 0.0
var _radius := 0.0
var _chunk := 16.0
var _streamer: Node
var _masks: Dictionary = {}  # Vector2i cell -> PackedByteArray
var _mask_n := 256
var _queue: Array[Vector2i] = []
var _pool: Array[MultiMeshInstance3D] = []
var _mesh: ArrayMesh
var _mat: ShaderMaterial
var _update_in := 0.0
var _buf := PackedFloat32Array()
var _job := {}         # the chunk being built: ch, rng, i (next try), side
var _layer_room := 0
var _counts := PackedInt32Array()
var _built_us := 0
var _q := PhysicsRayQueryParameters3D.new()
var _fill := 0          # low tufts round every clump (tier)
var _zones: Array = []  # D-219 grass.json zones: what grows in which patch
var _mown: Array = []   # D-227 [low, high (mask 0..1), factor at low, at high, density, species, their sum, fill species, their sum, highest value of a line, density there]
var _kind_noise := FastNoiseLite.new()
var _thick_noise := FastNoiseLite.new()


func _ready() -> void:
	add_to_group("grass")
	_t = DataLoader.load_json(TUNING)
	_chunk = float(_t.chunk_m)
	_q.collision_mask = TERRAIN_MASK
	_mesh = _tuft_mesh()
	_read_species()
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("atlas", load("res://assets/plants/ground_plants.png"))
	_mat.set_shader_parameter("wind_m", float(_t.wind_m))
	var g := get_node_or_null("/root/Graphics")
	if g:
		g.tier_changed.connect(_apply_tier)
		_apply_tier(str(g.tier))
	else:
		_apply_tier("medium")


func _apply_tier(tier: String) -> void:
	var tt: Dictionary = _t.tiers.get(tier, _t.tiers.medium)
	_density = float(tt.density)
	_radius = float(tt.radius_m)
	_fill = int(tt.get("fill", 0))
	_mat.set_shader_parameter("fade_end_m", _radius)
	_mat.set_shader_parameter("fade_start_m", _radius * (1.0 - float(_t.fade_share)))
	for ch: Vector2i in active.keys():
		_release(ch)
	_queue.clear()
	_job.clear()


func _process(delta: float) -> void:
	if _streamer == null:
		_streamer = get_tree().get_first_node_in_group("world_streamer")
		if _streamer and _streamer.get("grid") != null:
			_streamer.cell_loaded.connect(_on_cell_loaded)
			_streamer.cell_unloaded.connect(_on_cell_unloaded)
			for c: Vector2i in _streamer.near_loaded:
				_on_cell_loaded(c)
		else:
			_streamer = null
			return
	if not _reading.is_empty():
		_take_masks()
	var cam := get_viewport().get_camera_3d()
	if cam == null or _density <= 0.0:
		return
	_update_in -= delta
	if _update_in <= 0.0:
		_update_in = float(_t.update_s)
		_plan(cam.global_position)
	if _job.is_empty():
		if _queue.is_empty():
			return
		_start(_queue.pop_front())
	var near := _centre(_job.ch).distance_to(Vector2(cam.global_position.x, cam.global_position.z)) < _chunk
	_build(cam.global_position, int(float(_t.build_near_ms if near else _t.build_ms) * 1000.0))


# Which chunks should exist: release the far ones, queue the missing ones nearest first.
func _plan(at: Vector3) -> void:
	var here := Vector2(at.x, at.z)
	var keep := (_radius + _chunk) * (_radius + _chunk)
	for ch: Vector2i in active.keys():
		if _centre(ch).distance_squared_to(here) > keep:
			_release(ch)
	var r := ceili(_radius / _chunk)
	var c0 := Vector2i(floori(at.x / _chunk), floori(at.z / _chunk))
	var want: Array[Vector2i] = []
	var building: Vector2i = _job.get("ch", Vector2i(1 << 28, 0))
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var ch := c0 + Vector2i(dx, dz)
			if not active.has(ch) and ch != building and _centre(ch).distance_to(here) < _radius + _chunk * 0.71:
				want.append(ch)
	for ch: Vector2i in active:
		_thin(ch, _centre(ch).distance_to(here))
	want.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return _centre(a).distance_squared_to(here) < _centre(b).distance_squared_to(here))
	_queue = want


func busy() -> bool:
	return not _queue.is_empty() or not _job.is_empty()


# One chunk is built a slice a frame (budget in microseconds), so that no frame waits for it. Its tufts are kept in layers
# (0 = the high ones, 1.. = the carpet), written one after the other in the end: a chunk some way off draws fewer layers.
func _start(ch: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(ch)
	var side := ceili(sqrt(_density) * _chunk)  # D-219 one try in every square of a fine grid: no bald spots by chance
	_job = {"ch": ch, "rng": rng, "i": 0, "side": side}
	_layer_room = side * side
	_buf.resize(_layer_room * 20 * (1 + _fill))
	_counts.resize(1 + _fill)
	_counts.fill(0)
	_built_us = 0


func _build(cam_pos: Vector3, budget: int) -> void:
	var t0 := Time.get_ticks_usec()
	var rng: RandomNumberGenerator = _job.rng
	var space := get_world_3d().direct_space_state
	var side: int = _job.side
	var grain := _chunk / side
	var origin := Vector2(_job.ch) * _chunk
	var least := float(_t.thin_least)
	var i: int = _job.i
	while i < _layer_room:
		if i % 16 == 0 and Time.get_ticks_usec() - t0 > budget:
			_job.i = i
			_built_us += Time.get_ticks_usec() - t0
			return
		var x := origin.x + (i % side + rng.randf()) * grain
		var z := origin.y + (i / side + rng.randf()) * grain
		i += 1
		var m := mask_at(x, z)
		var roll := rng.randf()
		var mown := m >= float(_mown[0]) and m <= float(_mown[1])
		if roll > (float(_mown[10]) if m <= float(_mown[9]) else float(_mown[4])) if mown else (m < 0.25 or roll > m):  # (the soft rim of the mask is paving)
			continue
		_q.from = Vector3(x, cam_pos.y + 80.0, z)
		_q.to = Vector3(x, cam_pos.y - 80.0, z)
		var hit := space.intersect_ray(_q)
		if hit.is_empty() or not (str((hit.collider as Node).name) == "Terrain" or mown and str((hit.collider as Node).name) == "Paving"):
			continue
		if mown:
			_short(hit, m, rng)
			continue
		var thick := clampf(0.62 + _thick_noise.get_noise_2d(x, z) * 1.5, least, 1.0)  # thin and thick patches
		var p: Vector3 = hit.position
		var zone: Array = _zones[-1]
		var kn := _kind_noise.get_noise_2d(x, z) + rng.randf_range(-0.08, 0.08)
		for zo: Array in _zones:
			if kn < zo[0]:
				zone = zo
				break
		if roll < m * thick:  # the high ones in patches and drifts, the carpet everywhere
			_tuft(0, p, zone[1], rng.randf() * float(zone[2]), (0.65 + 0.35 * m) * (0.6 + 0.4 * thick), rng)
		var up: Vector3 = hit.normal
		if up.y < 0.75:
			continue
		for f in _fill:  # D-219 low tufts round it on the same slope: closes the gaps without another ray
			var off := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.1, 0.5)
			if mask_at(x + off.x, z + off.y) < 0.6:
				continue
			var at := p + Vector3(off.x, -(up.x * off.x + up.z * off.y) / up.y, off.y)
			_tuft(f + 1, at, zone[3], rng.randf() * float(zone[4]), 0.75 + 0.25 * thick, rng)
	_finish()
	_built_us += Time.get_ticks_usec() - t0
	build_ms = _built_us / 1000.0


# D-227 one clump of mown turf with its low tufts round it.
func _short(hit: Dictionary, m: float, rng: RandomNumberGenerator) -> void:
	var p: Vector3 = hit.position
	var up: Vector3 = hit.normal
	_tuft(0, p, _mown[5], rng.randf() * float(_mown[6]), _mown_high(m), rng)
	for f in _fill:
		var off := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.1, 0.55)
		var n := mask_at(p.x + off.x, p.z + off.y)
		if n <= float(_mown[9]) or n > float(_mown[1]):
			continue
		_tuft(f + 1, p + Vector3(off.x, -(up.x * off.x + up.z * off.y) / up.y, off.y), _mown[7], rng.randf() * float(_mown[8]), _mown_high(n), rng)


func _mown_high(m: float) -> float:
	return remap(m, _mown[0], _mown[1], _mown[2], _mown[3])


func _finish() -> void:
	var mmi: MultiMeshInstance3D = _pool.pop_back() if not _pool.is_empty() else _new_node()
	var mm := mmi.multimesh
	var all := PackedFloat32Array()
	var ends := PackedInt32Array()
	var n := 0
	for k in _counts.size():
		all.append_array(_buf.slice(k * _layer_room * 20, (k * _layer_room + _counts[k]) * 20))
		n += _counts[k]
		ends.append(n)
	mm.instance_count = n
	if n > 0:
		mm.buffer = all
	mmi.visible = n > 0
	mmi.set_meta("layers", ends)
	active[_job.ch] = mmi
	built_count += 1
	_job.clear()


# How many layers a chunk this far away still shows; the shader has shrunk the others to nothing by then (COLOR.a).
func _thin(ch: Vector2i, dist: float) -> void:
	var mmi: MultiMeshInstance3D = active[ch]
	var ends: PackedInt32Array = mmi.get_meta("layers", PackedInt32Array())
	if ends.is_empty():
		return
	var near := dist - _chunk * 0.75
	var k := 0
	while k < ends.size() - 1 and near < _radius * (0.5 + 0.5 * _layer_a(k + 1, 1.0)):
		k += 1
	mmi.multimesh.visible_instance_count = ends[k]


func _layer_a(layer: int, roll: float) -> float:
	return 1.0 if layer == 0 else clampf((_fill - layer + roll) / float(_fill), 0.0, 1.0) * 0.8


# Writes one tuft into the buffer: a species picked from the list, size and shade by chance.
func _tuft(layer: int, p: Vector3, list: Array, pick: float, high: float, rng: RandomNumberGenerator) -> void:
	var n := layer * _layer_room + _counts[layer]
	_counts[layer] += 1
	var sp: Array = list[-1]
	for one: Array in list:
		if pick <= one[5]:
			sp = one
			break
	var h := rng.randf_range(sp[2], sp[3]) * high
	var w := h * float(sp[1]) * rng.randf_range(0.95, 1.3) * (1.0 if layer == 0 else 1.15)
	var b := Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(w if rng.randf() < 0.5 else -w, h, w))
	var k := n * 20
	_buf[k] = b.x.x; _buf[k + 1] = b.y.x; _buf[k + 2] = b.z.x; _buf[k + 3] = p.x
	_buf[k + 4] = b.x.y; _buf[k + 5] = b.y.y; _buf[k + 6] = b.z.y; _buf[k + 7] = p.y - 0.01 - h * (0.1 if layer > 0 else 0.0)
	_buf[k + 8] = b.x.z; _buf[k + 9] = b.y.z; _buf[k + 10] = b.z.z; _buf[k + 11] = p.z
	var v := rng.randf_range(0.82, 1.15)
	var tint: Color = sp[4]
	_buf[k + 12] = tint.r * v; _buf[k + 13] = tint.g * v; _buf[k + 14] = tint.b * v; _buf[k + 15] = _layer_a(layer, rng.randf())
	var pic: Color = sp[0]
	_buf[k + 16] = pic.r; _buf[k + 17] = pic.g; _buf[k + 18] = pic.b; _buf[k + 19] = pic.a


func _new_node() -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _mesh
	mmi.multimesh = mm
	mmi.material_override = _mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi


func _release(ch: Vector2i) -> void:
	var mmi: MultiMeshInstance3D = active[ch]
	active.erase(ch)
	mmi.visible = false
	mmi.multimesh.visible_instance_count = -1
	mmi.multimesh.instance_count = 0
	_pool.append(mmi)


func _centre(ch: Vector2i) -> Vector2:
	return (Vector2(ch) + Vector2(0.5, 0.5)) * _chunk


# 0..1 grass density at world x/z (0 where no mask is loaded).
func mask_at(x: float, z: float) -> float:
	if _streamer == null:
		return 0.0
	var grid = _streamer.grid
	var c: Vector2i = grid.cell_of(Vector3(x, 0.0, z))
	var data: PackedByteArray = _masks.get(c, PackedByteArray())
	if data.is_empty():
		return 0.0
	var r: Rect2 = grid.rect_of(c)
	var m := float(_t.mask_m)
	var px := clampi(int((x - r.position.x) / m), 0, _mask_n - 1)
	var pz := clampi(int((z - r.position.y) / m), 0, _mask_n - 1)
	return data[pz * _mask_n + px] / 255.0


func _on_cell_loaded(c: Vector2i) -> void:
	var path := "%s/cell_%d_%d.res" % [_t.mask_dir, c.x, c.y]
	if not ResourceLoader.exists(path):
		return
	if ResourceLoader.load_threaded_request(path) == OK:  # D-221 F read beside the game
		_reading[path] = c


# A mask that has arrived, one a frame.
func _take_masks() -> void:
	for path: String in _reading:
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var c: Vector2i = _reading[path]
		_reading.erase(path)
		if _streamer.near_loaded.has(c):
			_use_mask(c, ResourceLoader.load_threaded_get(path) as Image)
		else:
			ResourceLoader.load_threaded_get(path)
		return


func _use_mask(c: Vector2i, img: Image) -> void:
	if img:
		_mask_n = img.get_width()
		_masks[c] = _trodden(c, img.get_data())
	for ch: Vector2i in active.keys():  # chunks built before their mask arrived
		if _streamer.grid.cell_of(Vector3(_centre(ch).x, 0.0, _centre(ch).y)) == c:
			_release(ch)


# D-222 no grass where the vendors' stands are, with a soft rim: written into the mask once, when it is read.
func _trodden(c: Vector2i, data: PackedByteArray) -> PackedByteArray:
	if _stands.is_empty():
		_stands = VendorDirector.bare_spots()
	var r: Rect2 = _streamer.grid.rect_of(c)
	var m := float(_t.mask_m)
	for s: Array in _stands:
		var at: Vector2 = s[0]
		var far := float(s[1]) + 1.0
		if not r.grow(far).has_point(at):
			continue
		for pz in range(maxi(0, int((at.y - far - r.position.y) / m)), mini(_mask_n, int((at.y + far - r.position.y) / m) + 1)):
			for px in range(maxi(0, int((at.x - far - r.position.x) / m)), mini(_mask_n, int((at.x + far - r.position.x) / m) + 1)):
				var d := at.distance_to(r.position + Vector2(px + 0.5, pz + 0.5) * m) - float(s[1])
				var i := pz * _mask_n + px
				data[i] = mini(data[i], int(255.0 * clampf(d, 0.0, 1.0)))
	return data


func _on_cell_unloaded(c: Vector2i) -> void:
	_masks.erase(c)


# D-219 one tuft: 3 bent cards through one point, 1 m high and wide, UV 0..1 inside whatever picture the instance says.
func _tuft_mesh() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 115
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in 3:
		var yaw := c * PI / 3.0 + rng.randf_range(-0.2, 0.2)
		var side := Vector3(cos(yaw), 0.0, sin(yaw)) * 0.5
		var out := Vector3(-sin(yaw), 0.0, cos(yaw))
		var at := out * (0.26 if c != 1 else -0.26) * rng.randf_range(0.6, 1.0)  # round a middle, not through it: no star from above
		var lean := rng.randf_range(0.05, 0.16) * (1.0 if c % 2 == 0 else -1.0)
		if c == 1:  # one card hangs right over: cover for eyes that look down
			lean = 0.55
		for s in 2:
			var f0 := s * 0.5
			var f1 := f0 + 0.5
			var a := at + out * lean * f0 * f0 + Vector3.UP * f0
			var b := at + out * lean * f1 * f1 + Vector3.UP * f1
			var pts := [a - side, a + side, b + side, b - side]
			var uvs := [Vector2(0, 1.0 - f0), Vector2(1, 1.0 - f0), Vector2(1, 1.0 - f1), Vector2(0, 1.0 - f1)]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(uvs[k])
				st.set_normal(Vector3.UP)
				st.add_vertex(pts[k])
	st.index()
	return st.commit()


# D-219 the pictures of each patch kind: zones -> [Color(u, v, w, h) in the atlas, width / height, least m, most m, tint] and
# the running weights to pick by.
func _read_species() -> void:
	var a: Dictionary = DataLoader.load_json("res://data/art/plant_atlas.json")
	var size := float(a.size)
	for zone: Dictionary in _t.zones:
		var main := _species_list(zone.species, a.regions, size)
		var low := _species_list(zone.fill, a.regions, size)
		_zones.append([float(zone.up_to), main, main[-1][5], low, low[-1][5]])
	var mo: Dictionary = _t.mown
	var short := _species_list(mo.species, a.regions, size)
	var low := _species_list(mo.fill, a.regions, size)
	_mown = [float(mo.band[0]) / 255.0, float(mo.band[1]) / 255.0, float(mo.tall[0]), float(mo.tall[1]), float(mo.density), short, short[-1][5], low, low[-1][5], float(mo.line_max) / 255.0, float(mo.line_density)]
	_kind_noise.seed = 219
	_kind_noise.frequency = 1.0 / float(_t.zone_m)
	_kind_noise.fractal_octaves = 3
	_thick_noise.seed = 220
	_thick_noise.frequency = 1.0 / float(_t.thick_m)
	_thick_noise.fractal_octaves = 2


func _species_list(from: Array, regions: Dictionary, size: float) -> Array:
	var list := []
	var sum := 0.0
	for sp: Dictionary in from:
		var r: Array = regions[sp.pic]
		var tint: Array = sp.get("tint", _t.tints.get(sp.pic, [1.0, 1.0, 1.0]))
		sum += float(sp.weight)
		list.append([Color((r[0] + 1.0) / size, (r[1] + 1.0) / size, (r[2] - 2.0) / size, (r[3] - 2.0) / size), float(r[2]) / float(r[3]),
			float(sp.height_m[0]), float(sp.height_m[1]), Color(tint[0], tint[1], tint[2]), sum])
	return list
