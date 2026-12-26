# BulletHoles — D-141 pooled bullet-hole decals, presentation only (every peer marks the walls it sees shots hit): a
# fixed pool of Decal nodes (size = graphics tier "bullet_holes") made once; add() puts one flat on the hit surface,
# reusing a free one, else the oldest in that map cell once per_cell are live there, else the oldest anywhere.
# Holes stay until reused (no per-frame work at all). Created on first use (BulletHoles.of) under the current scene.
# Numbers: data/art/decals.json "bullet_holes". Depends on: DataLoader, Graphics (tier).
class_name BulletHoles
extends Node3D

const DATA_PATH := "res://data/art/decals.json"

var _pool: Array[Decal] = []
var _born := PackedInt64Array()  # add() counter when placed, -1 = free
var _cell := PackedInt64Array()  # packed map cell of each hole
var _rng := RandomNumberGenerator.new()
var _t: Dictionary
var _count := 0


static func of(tree: SceneTree) -> BulletHoles:
	var bh := tree.get_first_node_in_group("bullet_holes") as BulletHoles
	if bh == null and tree.current_scene:
		bh = BulletHoles.new()
		bh.name = "BulletHoles"
		tree.current_scene.add_child(bh)
	return bh


func _ready() -> void:
	add_to_group("bullet_holes")
	_t = DataLoader.load_json(DATA_PATH).get("bullet_holes", {})
	if _t.is_empty():
		return
	_rng.randomize()
	var tex := load("res://assets/textures/decals/%s.png" % _t.texture) as Texture2D
	var n := int(Graphics.setting("bullet_holes", 64.0))
	_born.resize(n)
	_cell.resize(n)
	for i in n:
		var d := Decal.new()
		d.texture_albedo = tex
		d.distance_fade_enabled = true
		d.distance_fade_begin = float(_t.draw_m)
		d.distance_fade_length = 8.0
		d.upper_fade = 0.1
		d.lower_fade = 0.1
		d.visible = false
		add_child(d)
		_pool.append(d)
		_born[i] = -1


# A hole at `at` on a surface with normal `n`.
func add(at: Vector3, n: Vector3) -> void:
	if _pool.is_empty():
		return
	var key := _key(at)
	var in_cell := 0
	var oldest_cell := -1
	var oldest := -1
	var free := -1
	for i in _pool.size():
		if _born[i] < 0:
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
	var s := _rng.randf_range(float(_t.size_m[0]), float(_t.size_m[1]))
	d.global_transform = Transform3D(b, at)
	d.size = Vector3(s, float(_t.depth_m), s)
	d.visible = true
	_count += 1
	_born[i] = _count
	_cell[i] = key


func live_count() -> int:
	var n := 0
	for b in _born:
		if b >= 0:
			n += 1
	return n


# Live holes in the map cell that holds `at` (for tests).
func live_in(at: Vector3) -> int:
	var key := _key(at)
	var n := 0
	for i in _pool.size():
		if _born[i] >= 0 and _cell[i] == key:
			n += 1
	return n


func _key(at: Vector3) -> int:
	return (int(floor(at.x / float(_t.cell_m))) << 32) ^ (int(floor(at.z / float(_t.cell_m))) & 0xffffffff)
