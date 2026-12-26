# BloodDecals — D-139 pooled blood splatter, presentation only (every peer makes its own from what it sees): a
# fixed pool of Decal nodes (size by quality tier) made once, with a few splat textures generated once in code (no
# downloads). splat() puts one on the ground or a wall: the oldest free / expired one is reused, and no more than
# per_cell live in one map cell (the oldest there goes first). Each fades after life_s over fade_s; _process only
# walks the live ones and allocates nothing. Created on first use (BloodDecals.of) under the current scene.
# Numbers: data/art/zombie_look.json "decals". Depends on: ZombieLook (tuning), Graphics (tier).
class_name BloodDecals
extends Node3D

static var _textures: Array[ImageTexture] = []

var _pool: Array[Decal] = []
var _born: PackedFloat64Array = PackedFloat64Array()  # seconds since start, -1 = free
var _cell: PackedInt64Array = PackedInt64Array()     # packed map cell of each decal
var _rng := RandomNumberGenerator.new()
var _t: Dictionary
var _clock := 0.0
var _live := 0


static func of(tree: SceneTree) -> BloodDecals:
	var bd := tree.get_first_node_in_group("blood_decals") as BloodDecals
	if bd == null and tree.current_scene:
		bd = BloodDecals.new()
		bd.name = "BloodDecals"
		tree.current_scene.add_child(bd)
	return bd


func _ready() -> void:
	add_to_group("blood_decals")
	_t = ZombieLook.data().decals
	_rng.randomize()
	if _textures.is_empty():
		_make_textures()
	var n := int(_t.pool_by_tier.get(str(Graphics.tier), 32))
	_born.resize(n)
	_cell.resize(n)
	for i in n:
		var d := Decal.new()
		d.texture_albedo = _textures[i % _textures.size()]
		d.distance_fade_enabled = true
		d.distance_fade_begin = float(_t.draw_m)
		d.distance_fade_length = 10.0
		d.upper_fade = 0.2
		d.lower_fade = 0.2
		d.visible = false
		add_child(d)
		_pool.append(d)
		_born[i] = -1.0


# A splat centred on `at`, flat against the surface with normal `n`, `size` metres across.
func splat(at: Vector3, n: Vector3, size: float) -> void:
	if _pool.is_empty():
		return
	var key := _key(at)
	var in_cell := 0
	var oldest_cell := -1
	var oldest := -1
	var free := -1
	for i in _pool.size():
		if _born[i] < 0.0:
			if free < 0:
				free = i
			continue
		if oldest < 0 or _born[i] < _born[oldest]:
			oldest = i
		if _cell[i] == key:
			in_cell += 1
			if oldest_cell < 0 or _born[i] < _born[oldest_cell]:
				oldest_cell = i
	var i := oldest_cell if in_cell >= int(_t.per_cell) else (free if free >= 0 else oldest)
	var d := _pool[i]
	var up := n.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.y) > 0.9 else Vector3.UP).normalized()
	var b := Basis(side, up, side.cross(up)).rotated(up, _rng.randf() * TAU)
	d.global_transform = Transform3D(b, at)
	d.size = Vector3(size, float(_t.depth_m), size)
	d.modulate = Color(1, 1, 1, 1)
	d.visible = true
	if _born[i] < 0.0:
		_live += 1
	_born[i] = _clock
	_cell[i] = key


func _process(delta: float) -> void:
	_clock += delta
	if _live == 0:
		return
	var life := float(_t.life_s)
	var fade := float(_t.fade_s)
	for i in _pool.size():
		if _born[i] < 0.0:
			continue
		var age := _clock - _born[i]
		if age > life + fade:
			_pool[i].visible = false
			_born[i] = -1.0
			_live -= 1
		elif age > life:
			_pool[i].modulate.a = 1.0 - (age - life) / fade


func live_count() -> int:
	return _live


# Live splats in the map cell that holds `at` (for tests / debugging).
func live_in(at: Vector3) -> int:
	var key := _key(at)
	var n := 0
	for i in _pool.size():
		if _born[i] >= 0.0 and _cell[i] == key:
			n += 1
	return n


func _key(at: Vector3) -> int:
	return (int(floor(at.x / float(_t.cell_m))) << 32) ^ (int(floor(at.z / float(_t.cell_m))) & 0xffffffff)


func _make_textures() -> void:
	var px := int(_t.texture_px)
	var col: Array = _t.color
	var noise := FastNoiseLite.new()
	noise.frequency = 0.06
	for v in int(_t.variants):
		noise.seed = 4040 + v
		var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
		var drops: Array[Vector3] = []  # x, y, radius of the flung droplets
		for k in 6 + v * 2:
			var a := float(k) * 2.4 + v
			var r := px * (0.32 + 0.12 * sin(a * 3.1))
			drops.append(Vector3(px * 0.5 + cos(a) * r, px * 0.5 + sin(a) * r, px * (0.02 + 0.025 * absf(sin(a * 5.0)))))
		for y in px:
			for x in px:
				var d := Vector2(x - px * 0.5, y - px * 0.5).length() / (px * 0.5)
				var blob := 1.0 - smoothstep(0.32, 0.5, d + noise.get_noise_2d(x, y) * 0.35)
				for dr in drops:
					blob = maxf(blob, 1.0 - smoothstep(dr.z * 0.6, dr.z, Vector2(x - dr.x, y - dr.y).length()))
				var dark := 0.6 + 0.4 * (noise.get_noise_2d(x * 3.0, y * 3.0) * 0.5 + 0.5)
				img.set_pixel(x, y, Color(float(col[0]) * dark, float(col[1]) * dark, float(col[2]) * dark, clampf(blob, 0.0, 1.0) * 0.92))
		img.generate_mipmaps()
		_textures.append(ImageTexture.create_from_image(img))
