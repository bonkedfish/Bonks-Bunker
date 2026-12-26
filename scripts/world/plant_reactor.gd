# PlantReactor - D-219 plants answer to what happens: bodies part them, trails stay flat for a while, corn snaps, shots
# and blasts tear and shake. Looks and sounds only; every peer works it out for itself from positions it already has
# (nothing is sent). Main child "PlantReactor".
# What it feeds (shader globals, read through shaders/plant_react.gdshaderinc):
#   push_a..h      the 8 bodies nearest the camera, every frame (players, companions, zombies, raiders, animals)
#   trample_map    a square texture round the camera, texel_m a texel, that wraps round (a spot of ground always has the same
#                  texel, so moving copies nothing): which way plants lie x how flat, how much is broken, when. The shader
#                  works out the fading from the time, so the CPU only touches texels somebody steps on.
#   shake_a..d     the last four shots / blasts, for leaves that shiver
# Calls for everybody (static, safe when there is no reactor):
#   PlantReactor.disturb(pos, radius, strength)   something heavy lands / pushes: flattens outwards; strength 0..1
#   PlantReactor.shot(from, to)                   a bullet: breaks stalks on its way, shakes, throws bits
#   PlantReactor.blast(pos, radius)               flattens everything outwards, breaks corn
#   PlantReactor.shake(pos, radius, strength)     only leaves shivering (a hit tree)
#   PlantReactor.bits(kind, pos, count, push)     flying bits (PlantBits.KINDS): leaf_green, leaf_dry, husk, chaff, seed, bark
# What grows where (sounds, bits, breaking): PlantCover + GrassField. Broken stalks are remembered per cell until it unloads.
# Cost: <= 0.3 ms with 48 bodies walking (tests/plant_react_test); nothing is allocated per frame.
# Depends on: data/tuning/plant_react.json, PlantCover, PlantBits, Graphics, WorldStreamer signals, Sfx,
# groups "players", "hittable", "animals", "grass".
class_name PlantReactor
extends Node3D

const TUNING := "res://data/tuning/plant_react.json"
const PUSH := [&"push_a", &"push_b", &"push_c", &"push_d", &"push_e", &"push_f", &"push_g", &"push_h"]
const SHAKE := [&"shake_a", &"shake_b", &"shake_c", &"shake_d"]
const MID := 128.0 / 255.0
const MAX := 72

static var _me: PlantReactor

var cover := PlantCover.new()
var flying: PlantBits
var cost_us := 0          # the last frame's work (tests)
var stamps := 0           # texels written (tests)
var snaps := 0            # corn broken (tests)

var _t: Dictionary
var _n := 0               # map texels a side, 0 = no map
var _img: Image
var _tex: ImageTexture
var _dirty := false
var _upload_in := 0.0
var _texel := 0.25
var _now := 0.0
var _origin := Vector2i.ZERO   # the window's low corner in ground texels
var _sweep := 0
var _sweep_in := 0.0
var _broken := {}         # Vector2i cell -> { Vector2i ground texel -> crush 0..1 }
var _broken_n := 0

var _count := 0
var _cap := 40
var _nodes: Array[Node3D] = []
var _kind := PackedByteArray()        # 0 person, 1 zombie
var _last := PackedVector3Array()     # last frame
var _stamped := PackedVector3Array()  # where it last flattened
var _rustled := PackedFloat32Array()  # metres since the last rustle
var _speed := PackedFloat32Array()
var _old := {}                        # instance id -> index, reused
var _list_in := 0.0
var _near: Array[Vector4] = []
var _near_d := PackedFloat32Array()
var _shakes: Array[Vector4] = []
var _shake_at := PackedFloat32Array()
var _shake_power := PackedFloat32Array()
var _shake_next := 0
var _clock := 0.0
var _shot_at := -1.0
var _rustle_budget := 0.0
var _sound := true
var _animals: Node
var _grass: Node
var _streamer: Node
var _floor_y := 0.0
var _rng := RandomNumberGenerator.new()
var _px := Color()
# tuning, read once
var _body_r := 0.3
var _flat := 0.6
var _step_m := 0.22
var _run := 4.6
var _run_flat := 0.85
var _ride := 7.5
var _ride_r := 0.5
var _reach := 36.0
var _hold := 45.0
var _gone := 115.0


static func disturb(pos: Vector3, radius: float, strength: float) -> void:
	if _me:
		_me._press(pos, radius, strength, strength * 0.35)


static func shot(from: Vector3, to: Vector3) -> void:
	if _me:
		_me._shot(from, to)


static func blast(pos: Vector3, radius: float) -> void:
	if _me:
		_me._press(pos, radius, 1.0, 1.1)
		_me._shiver(pos, radius * 2.5, 1.0)
		_me._burst(pos, 18, Vector3.UP * 4.0)


static func shake(pos: Vector3, radius: float, strength: float) -> void:
	if _me:
		_me._shiver(pos, radius, strength)


static func bits(kind: StringName, pos: Vector3, count: int, push := Vector3.ZERO, spread := 0.3) -> void:
	if _me and _me.flying:
		_me.flying.throw(kind, pos, count, push, spread)


func _ready() -> void:
	_me = self
	_t = DataLoader.load_json(TUNING)
	_rng.randomize()
	_texel = float(_t.texel_m)
	_body_r = float(_t.body.radius_m)
	_flat = float(_t.body.flat)
	_step_m = float(_t.body.step_m)
	_run = float(_t.run_mps)
	_run_flat = float(_t.run_flat)
	_ride = float(_t.ride_mps)
	_ride_r = float(_t.ride_radius_m)
	_reach = float(_t.reach_m)
	_hold = float(_t.hold_s)
	_gone = float(_t.gone_s)
	_nodes.resize(MAX)
	_kind.resize(MAX)
	_last.resize(MAX)
	_stamped.resize(MAX)
	_rustled.resize(MAX)
	_speed.resize(MAX)
	_near.resize(8)
	_near_d.resize(8)
	_shakes.resize(4)
	_shakes.fill(Vector4.ZERO)
	_shake_at.resize(4)
	_shake_at.fill(-99.0)
	_shake_power.resize(4)
	flying = PlantBits.new()
	flying.name = "Bits"
	add_child(flying)
	var g := get_node_or_null("/root/Graphics")
	if g:
		g.tier_changed.connect(_apply_tier)
	_apply_tier(str(g.tier) if g else "medium")


func _exit_tree() -> void:
	if _me == self:
		_me = null
	RenderingServer.global_shader_parameter_set(&"trample_info", Vector4.ZERO)
	for k in 8:
		RenderingServer.global_shader_parameter_set(PUSH[k], Vector4.ZERO)


func _apply_tier(tier: String) -> void:
	var tt: Dictionary = _t.tiers.get(tier, _t.tiers.medium)
	_cap = mini(int(tt.bodies), MAX)
	_count = mini(_count, _cap)
	_sound = bool(tt.sound)
	flying.set_cap(int(tt.bits))
	_n = int(tt.map)
	if _n > 0:
		_img = Image.create_empty(_n, _n, false, Image.FORMAT_RGBA8)
		_img.fill(Color(MID, MID, 0.0, 0.0))
		_tex = ImageTexture.create_from_image(_img)
		RenderingServer.global_shader_parameter_set(&"trample_map", _tex)
		_origin = Vector2i(1 << 28, 0)  # everything is new
	else:
		RenderingServer.global_shader_parameter_set(&"trample_info", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set(&"trample_fade", Vector4(_hold, _gone, 1.0 / _texel, 0.0))


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_clock += delta
	_now = fmod(_now + delta, 256.0)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	if _streamer == null:
		_find_streamer()
	cover.step(eye)
	_list_in -= delta
	if _list_in <= 0.0:
		_list_in = float(_t.list_s)
		_list(eye)
	if _n > 0:
		_scroll(eye)
	_rustle_budget = minf(_rustle_budget + delta * float(_t.rustle_per_s), 3.0)
	_bodies(delta, eye)
	_shake_globals()
	if _n > 0:
		_clean(delta)
		_upload_in -= delta
		if _dirty and _upload_in <= 0.0:
			_upload_in = float(_t.upload_s)
			_dirty = false
			_tex.update(_img)
		var half := (_n / 2 - 2) * _texel
		RenderingServer.global_shader_parameter_set(&"trample_info",
			Vector4((_origin.x + _n / 2) * _texel, (_origin.y + _n / 2) * _texel, half, _now))
	cost_us = Time.get_ticks_usec() - t0


func _find_streamer() -> void:
	_streamer = get_tree().get_first_node_in_group("world_streamer")
	if _streamer and _streamer.get("grid") != null:
		cover.streamer = _streamer
		_streamer.cell_unloaded.connect(_on_cell_unloaded)
		_streamer.cell_loaded.connect(cover.add_cell)
		for c: Vector2i in _streamer.near_loaded:
			cover.add_cell(c)
	else:
		_streamer = null


# --- bodies -------------------------------------------------------------------------------------------------------------

# Twice a second: who is near enough to matter. Bodies that were followed already keep their last spot.
func _list(eye: Vector3) -> void:
	if _grass == null or not is_instance_valid(_grass):
		_grass = get_tree().get_first_node_in_group("grass")
		cover.grass = _grass
	if _animals == null or not is_instance_valid(_animals):
		_animals = get_tree().get_first_node_in_group("animals")
	_old.clear()
	var kept := 0
	for i in _count:  # drop those gone or far, close the gaps
		var b := _nodes[i]
		if is_instance_valid(b) and b.is_inside_tree() and b.visible and b.global_position.distance_squared_to(eye) < _reach * _reach:
			_move(i, kept)
			_old[b.get_instance_id()] = true
			kept += 1
	for i in range(kept, _count):
		_nodes[i] = null
	_count = kept
	_add_group(&"players", 0, eye)
	_add_group(&"hittable", 1, eye)


func _move(from: int, to: int) -> void:
	if from == to:
		return
	_nodes[to] = _nodes[from]
	_kind[to] = _kind[from]
	_last[to] = _last[from]
	_stamped[to] = _stamped[from]
	_rustled[to] = _rustled[from]
	_speed[to] = _speed[from]


func _add_group(group: StringName, kind: int, eye: Vector3) -> void:
	for n: Node in get_tree().get_nodes_in_group(group):
		if _count >= _cap:
			return
		var b := n as Node3D
		if b == null or not b.visible or _old.has(b.get_instance_id()):
			continue
		var at := b.global_position
		if at.distance_squared_to(eye) > _reach * _reach * 0.9:
			continue
		_old[b.get_instance_id()] = true
		_nodes[_count] = b
		_kind[_count] = kind
		_last[_count] = at
		_stamped[_count] = at
		_rustled[_count] = 0.0
		_speed[_count] = 0.0
		_count += 1


# Every frame: the nearest eight part the plants, those that moved leave a trail and rustle.
func _bodies(delta: float, eye: Vector3) -> void:
	for k in 8:
		_near[k] = Vector4.ZERO
		_near_d[k] = 900.0
	var low := INF
	for i in _count:
		var b := _nodes[i]
		if not is_instance_valid(b) or not b.visible:
			continue
		var at := b.global_position
		var d := at.distance_squared_to(eye)
		var step := Vector2(at.x - _last[i].x, at.z - _last[i].z)
		var moved := step.length()
		_last[i] = at
		if moved > 3.0:  # carried off (respawn, fast travel, pooled body reused)
			_stamped[i] = at
			continue
		_speed[i] = lerpf(_speed[i], moved / maxf(delta, 0.001), minf(delta * 8.0, 1.0))
		var speed := _speed[i]
		var ride := speed > _ride
		if d < low and _kind[i] == 0:
			low = d
			_floor_y = at.y
		if d < _near_d[7]:
			_slot(Vector4(at.x, at.y, at.z, 1.5 if ride else 1.0), d)
		var way := Vector2(at.x - _stamped[i].x, at.z - _stamped[i].z)
		var gone := way.length()
		if gone < _step_m:
			continue
		_stamped[i] = at
		var grows := cover.kind_at(at.x, at.z)
		if grows == PlantCover.NOTHING:
			continue
		way /= gone
		if _n > 0:
			var crush := float(_t.crush_ride) if ride else (float(_t.crush_run) if speed > _run else
				float(_t.crush_zombie) if _kind[i] == 1 else float(_t.crush_walk))
			_trail(at, way, _ride_r if ride else _body_r, _run_flat if speed > _run else _flat, crush if grows == PlantCover.CORN else 0.0)
		_rustled[i] += gone
		if _rustled[i] > float(_t.rustle_step_m) * (0.8 if grows == PlantCover.CORN else 1.0):
			_rustled[i] = 0.0
			_rustle(at, grows, speed, d)
	_animal_bodies(eye)
	for k in 8:
		RenderingServer.global_shader_parameter_set(PUSH[k], _near[k])


func _slot(v: Vector4, d: float) -> void:
	for k in 8:
		if d < _near_d[k]:
			for m in range(7, k, -1):
				_near[m] = _near[m - 1]
				_near_d[m] = _near_d[m - 1]
			_near[k] = v
			_near_d[k] = d
			return


# Dogs, cats and birds are not nodes: their director keeps arrays. They only part the plants.
func _animal_bodies(eye: Vector3) -> void:
	if _animals == null or not is_instance_valid(_animals) or _near_d[7] < 900.0:
		return
	var state: PackedInt32Array = _animals._state
	var pos: PackedVector3Array = _animals._pos
	for i in state.size():
		if state[i] == AnimalDirector.IDLE or state[i] == AnimalDirector.FLEE:
			var d := pos[i].distance_squared_to(eye)
			if d < _near_d[7]:
				_slot(Vector4(pos[i].x, pos[i].y, pos[i].z, 0.55), d)


func _rustle(at: Vector3, grows: int, speed: float, d2: float) -> void:
	var near := float(_t.rustle_near_m)
	if d2 > near * near:
		return
	if _rustle_budget < 1.0:
		return
	_rustle_budget -= 1.0
	var ev: Dictionary = _t.events
	if _sound:
		var id: String = ev.corn if grows == PlantCover.CORN else (ev.bush if grows == PlantCover.BUSH else ev.grass)
		Sfx.play_at(id, at + Vector3.UP * 0.6, clampf(0.85 + speed * 0.05, 0.85, 1.2), clampf((speed - 3.0) * 1.6, -5.0, 3.0))
	if d2 < 140.0:
		match grows:
			PlantCover.CORN:
				flying.throw(&"husk", at + Vector3.UP * 1.3, 1 if speed < _run else 3, Vector3.UP * 0.4, 0.5)
			PlantCover.TALL, PlantCover.SOY:
				flying.throw(&"seed", at + Vector3.UP * 0.6, 2 if speed < _run else 4, Vector3.UP * 0.5, 0.4)
			PlantCover.BUSH:
				flying.throw(&"leaf_green", at + Vector3.UP * 0.8, 2, Vector3.UP * 0.4, 0.5)
			PlantCover.LAWN:
				if speed > _run:
					flying.throw(&"chaff", at + Vector3.UP * 0.2, 2, Vector3.UP * 0.7, 0.3)


# --- the trample map ----------------------------------------------------------------------------------------------------

# A body's step: the plants inside radius lie in the walking direction, those at the edge outwards.
func _trail(at: Vector3, way: Vector2, radius: float, flat: float, crush: float) -> void:
	var r := int(ceilf(radius / _texel))
	var c := Vector2i(floori(at.x / _texel), floori(at.z / _texel))
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var off := Vector2((c.x + dx + 0.5) * _texel - at.x, (c.y + dz + 0.5) * _texel - at.z)
			var dist := off.length()
			if dist > radius:
				continue
			var side := off / maxf(dist, 0.01)
			_mark(c + Vector2i(dx, dz), (way + side * 0.7 * dist / radius).normalized(), flat * (1.0 - 0.35 * dist / radius), crush, at)


# Something lands, falls or blows: outwards from the middle.
func _press(at: Vector3, radius: float, flat: float, crush: float) -> void:
	if _n == 0 or absf(at.x) > 1e5:
		return
	radius = minf(radius, 9.0)
	var r := int(ceilf(radius / _texel))
	var c := Vector2i(floori(at.x / _texel), floori(at.z / _texel))
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var off := Vector2(dx, dz) * _texel
			var dist := off.length()
			if dist > radius:
				continue
			var fall := 1.0 - (dist / radius) * (dist / radius)
			_mark(c + Vector2i(dx, dz), off / dist if dist > 0.01 else Vector2.RIGHT, flat * (0.4 + 0.6 * fall), crush * fall, at)


# One texel of ground: keeps the flatter of what was there (faded to now) and what comes. crush adds up.
func _mark(g: Vector2i, dir: Vector2, flat: float, crush: float, at: Vector3) -> void:
	var w := g - _origin
	if w.x < 0 or w.y < 0 or w.x >= _n or w.y >= _n:
		return
	var px := posmod(g.x, _n)
	var py := posmod(g.y, _n)
	var c := _img.get_pixel(px, py)
	var was := Vector2(c.r - MID, c.g - MID) * (255.0 / 127.0)
	var was_flat := was.length()
	if was_flat > 0.02:
		var age := fposmod(_now - c.a * 255.0, 256.0)
		was_flat *= 1.0 - smoothstep(_hold, _gone, age)
	var lie := dir * flat
	if was_flat > flat:
		lie = (was.normalized() * 0.4 + dir * 0.6).normalized() * was_flat
	var broken := c.b
	if crush > 0.0 and broken < 1.0:
		broken = minf(broken + crush, 1.0)
		_note_broken(g, broken, c.b, at)
	_px.r = lie.x * (127.0 / 255.0) + MID
	_px.g = lie.y * (127.0 / 255.0) + MID
	_px.b = broken
	_px.a = maxf(floorf(_now), 1.0) / 255.0
	_img.set_pixel(px, py, _px)
	_dirty = true
	stamps += 1


func _note_broken(g: Vector2i, now: float, before: float, at: Vector3) -> void:
	var x := (g.x + 0.5) * _texel
	var z := (g.y + 0.5) * _texel
	if cover.kind_at(x, z) != PlantCover.CORN:
		return
	var cell: Vector2i = _streamer.grid.cell_of(Vector3(x, 0.0, z)) if _streamer else Vector2i.ZERO
	if not _broken.has(cell):
		_broken[cell] = {}
	var rec: Dictionary = _broken[cell]
	if rec.has(g):
		rec[g] = now
	elif _broken_n < int(_t.broken_max):
		rec[g] = now
		_broken_n += 1
	if now > 0.45 and before <= 0.45:  # about here a stalk goes
		snaps += 1
		if _rng.randf() < 0.35 and _rustle_budget >= 1.0:
			_rustle_budget -= 1.0
			if _sound:
				Sfx.play_at(str(_t.events.snap), Vector3(x, at.y + 0.5, z), _rng.randf_range(0.85, 1.2))
			flying.throw(&"husk", Vector3(x, at.y + 1.2, z), 3, Vector3.UP * 0.8, 0.3)


func _on_cell_unloaded(c: Vector2i) -> void:
	cover.drop_cell(c)
	if _broken.has(c):
		_broken_n -= (_broken[c] as Dictionary).size()
		_broken.erase(c)


# The window follows the camera; texels of ground that just came in are wiped (they held ground on the other side) and
# get their broken stalks back.
func _scroll(eye: Vector3) -> void:
	var to := Vector2i(floori(eye.x / _texel) - _n / 2, floori(eye.z / _texel) - _n / 2)
	if to == _origin:
		return
	var d := to - _origin
	var was := _origin
	if absi(d.x) >= 48 or absi(d.y) >= 48:  # a jump: start again
		_origin = to
		_img.fill(Color(MID, MID, 0.0, 0.0))
		for cell: Vector2i in _broken:
			var rec: Dictionary = _broken[cell]
			for g: Vector2i in rec:
				if Rect2i(to, Vector2i(_n, _n)).has_point(g):
					_img.set_pixel(posmod(g.x, _n), posmod(g.y, _n), Color(MID, MID, float(rec[g]), 0.0))
		_dirty = true
		return
	if maxi(absi(d.x), absi(d.y)) < 8:
		return  # in strips of 2 m, not every frame
	_origin = to
	if d.x != 0:
		_wipe(Rect2i(was.x + _n if d.x > 0 else to.x, to.y, absi(d.x), _n))
	if d.y != 0:
		_wipe(Rect2i(to.x, was.y + _n if d.y > 0 else to.y, _n, absi(d.y)))
	_dirty = true


func _wipe(r: Rect2i) -> void:
	var clear := Color(MID, MID, 0.0, 0.0)
	var x0 := posmod(r.position.x, _n)
	var y0 := posmod(r.position.y, _n)
	for sx in 2:  # up to four pieces where the strip wraps round the texture
		var x := x0 if sx == 0 else 0
		var w := mini(r.size.x, _n - x0) if sx == 0 else r.size.x - mini(r.size.x, _n - x0)
		for sy in 2:
			var y := y0 if sy == 0 else 0
			var h := mini(r.size.y, _n - y0) if sy == 0 else r.size.y - mini(r.size.y, _n - y0)
			if w > 0 and h > 0:
				_img.fill_rect(Rect2i(x, y, w, h), clear)
	for cell: Vector2i in _broken:
		if _streamer and not (_streamer.grid.rect_of(cell) as Rect2).intersects(Rect2(Vector2(r.position) * _texel, Vector2(r.size) * _texel)):
			continue
		var rec: Dictionary = _broken[cell]
		if rec.size() < r.size.x * r.size.y:
			for g: Vector2i in rec:
				if r.has_point(g):
					_img.set_pixel(posmod(g.x, _n), posmod(g.y, _n), Color(MID, MID, float(rec[g]), 0.0))
		else:
			for gy in range(r.position.y, r.end.y):
				for gx in range(r.position.x, r.end.x):
					var v: Variant = rec.get(Vector2i(gx, gy))
					if v != null:
						_img.set_pixel(posmod(gx, _n), posmod(gy, _n), Color(MID, MID, float(v), 0.0))


# The time in the map wraps at 256 s, so trails that are long gone are cleared before it comes round again: the whole map
# once in about 80 s, a few texels a frame.
func _clean(delta: float) -> void:
	_sweep_in += delta * _n * _n / 80.0
	var n := mini(int(_sweep_in), 1200)
	_sweep_in -= n
	if n <= 0:
		return
	var clear := Color(MID, MID, 0.0, 0.0)
	while n > 0:
		var row := _sweep / _n
		var left := mini(n, _n - _sweep % _n)
		for x in range(_sweep % _n, _sweep % _n + left):
			var c := _img.get_pixel(x, row)
			if c.a > 0.0 and fposmod(_now - c.a * 255.0, 256.0) > _gone:
				clear.b = c.b
				_img.set_pixel(x, row, clear)
		n -= left
		_sweep = (_sweep + left) % (_n * _n)


# --- shots and blasts ---------------------------------------------------------------------------------------------------

func _shot(from: Vector3, to: Vector3) -> void:
	if _clock - _shot_at < float(_t.shot_gap_s) or _n == 0:
		return
	_shot_at = _clock
	var way := to - from
	var length := way.length()
	if length < 0.5:
		return
	way /= length
	var flat_way := Vector2(way.x, way.z).normalized()
	var reach := minf(length, float(_t.shot_reach_m))
	var step := float(_t.shot_step_m)
	var hits := 0
	var s := 0.8
	while s < reach and hits < 7:
		s += step * _rng.randf_range(0.7, 1.3)
		var p := from + way * s
		var h := p.y - _floor_y
		if h > 2.3 or h < -0.6:
			continue
		var grows := cover.kind_at(p.x, p.z)
		if grows == PlantCover.CORN and _rng.randf() < 0.4:  # a stalk in the way
			hits += 1
			_mark(Vector2i(floori(p.x / _texel), floori(p.z / _texel)), flat_way, 0.5, 0.75, Vector3(p.x, p.y - 1.0, p.z))
			flying.throw(&"husk", p, 3, way * 1.5 + Vector3.UP * 0.6, 0.15)
		elif grows == PlantCover.TALL and h < 0.8:
			hits += 1
			flying.throw(&"seed", p, 3, way * 1.5 + Vector3.UP * 0.6, 0.15)
		elif grows == PlantCover.BUSH and h < 1.7 and _rng.randf() < 0.6:
			hits += 1
			flying.throw(&"leaf_green", p, 4, way * 1.2 + Vector3.UP * 0.5, 0.25)
			_shiver(p, 1.6, 0.8)
	if hits > 0:
		_shiver(from + way * minf(reach, 6.0), 4.0, 0.5)
	# where it ends
	if length < 60.0 and to.y - _floor_y < 0.6 and cover.kind_at(to.x, to.z) != PlantCover.NOTHING:
		_mark(Vector2i(floori(to.x / _texel), floori(to.z / _texel)), flat_way, 0.7, 0.0, to)
		flying.throw(&"chaff", to, 5, Vector3.UP * 1.8 - way * 0.5, 0.12)
		_shiver(to, 1.2, 1.0)


func _burst(pos: Vector3, count: int, push: Vector3) -> void:
	match cover.kind_at(pos.x, pos.z):
		PlantCover.NOTHING:
			return
		PlantCover.CORN:
			flying.throw(&"husk", pos + Vector3.UP, count, push, 1.2)
		_:
			flying.throw(&"chaff", pos + Vector3.UP * 0.3, count, push, 1.2)


func _shiver(pos: Vector3, radius: float, strength: float) -> void:
	var k := _shake_next
	for i in 4:  # the same spot again: refresh it
		if _clock - _shake_at[i] < 0.6 and Vector3(_shakes[i].x, _shakes[i].y, _shakes[i].z).distance_squared_to(pos) < 1.0:
			k = i
			break
	if k == _shake_next:
		_shake_next = (_shake_next + 1) % 4
	_shakes[k] = Vector4(pos.x, pos.y, pos.z, radius)
	_shake_at[k] = _clock
	_shake_power[k] = clampf(strength, 0.0, 1.5)
	RenderingServer.global_shader_parameter_set(SHAKE[k], _shakes[k])


func _shake_globals() -> void:
	RenderingServer.global_shader_parameter_set(&"shake_age",
		Vector4(_clock - _shake_at[0], _clock - _shake_at[1], _clock - _shake_at[2], _clock - _shake_at[3]))
	RenderingServer.global_shader_parameter_set(&"shake_power",
		Vector4(_shake_power[0], _shake_power[1], _shake_power[2], _shake_power[3]))
