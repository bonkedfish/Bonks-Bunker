# Footprints — D-161 boot prints in the snow behind every player body (group "players"), a child of SeasonDirector.
# Local decoration only (each peer draws its own from the bodies it sees). A fixed pool of Decals (graphics tier
# "footprints": 0 = off) is reused oldest first, so nothing is allocated while walking; a print every step_m of
# ground covered, left / right in turn, dropped onto whatever is underfoot with one ray; each fades out over fade_s.
# Only while the season's snow >= min_snow. Depends on: SeasonDirector (parent: values.snow), Graphics,
# data/art/seasons.json "footprints".
class_name Footprints
extends Node3D

const GROUND_MASK := 1

var _f: Dictionary
var _pool: Array[Decal] = []
var _born := PackedFloat32Array()
var _next := 0
var _last := {}  # body instance id -> [Vector3 last print spot, bool left]
var _clock := 0.0
var _q := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	_f = DataLoader.load_json(SeasonDirector.DATA_PATH).get("footprints", {})
	_q.collision_mask = GROUND_MASK
	var n := int(Graphics.setting("footprints", 0.0)) if get_node_or_null("/root/Graphics") else 0
	var tex := load(str(_f.get("texture", ""))) as Texture2D
	var sz: Array = _f.get("size_m", [0.16, 0.32])
	for i in n:
		var d := Decal.new()
		d.texture_albedo = tex
		d.size = Vector3(float(sz[0]), 0.3, float(sz[1]))
		d.cull_mask = 1
		d.visible = false
		d.distance_fade_enabled = true
		d.distance_fade_begin = 30.0
		d.distance_fade_length = 10.0
		add_child(d)
		_pool.append(d)
	_born.resize(n)


func _process(delta: float) -> void:
	_clock += delta
	if _pool.is_empty():
		return
	var season := get_parent()
	var snowing: bool = float(season.values.snow) >= float(_f.get("min_snow", 0.3))
	var fade := float(_f.get("fade_s", 90.0))
	for i in _pool.size():  # fade the old ones; all of them away when the snow goes
		var d := _pool[i]
		if not d.visible:
			continue
		var age := _clock - _born[i]
		if age > fade or not snowing:
			d.visible = false
		else:
			d.modulate.a = 1.0 - age / fade
	if not snowing:
		return
	var space := get_world_3d().direct_space_state
	for body: Node in get_tree().get_nodes_in_group("players"):
		var b := body as Node3D
		if b == null or not b.is_inside_tree():
			continue
		var id := b.get_instance_id()
		var p := b.global_position
		if not _last.has(id):
			_last[id] = [p, false]
			continue
		var rec: Array = _last[id]
		var from: Vector3 = rec[0]
		var flat := Vector2(p.x - from.x, p.z - from.z)
		if flat.length() < float(_f.get("step_m", 0.75)):
			continue
		var dir := flat.normalized()
		var side := Vector3(-dir.y, 0.0, dir.x) * float(_f.get("stride_w_m", 0.16)) * (1.0 if rec[1] else -1.0)
		_q.from = p + side + Vector3.UP * 0.5
		_q.to = p + side + Vector3.DOWN * 1.5
		var hit := space.intersect_ray(_q)
		rec[0] = p
		rec[1] = not rec[1]
		if hit.is_empty():
			continue
		var d := _pool[_next]
		_born[_next] = _clock
		_next = (_next + 1) % _pool.size()
		var fwd := Vector3(dir.x, 0.0, dir.y)
		d.global_transform = Transform3D(Basis(fwd.cross(Vector3.UP), Vector3.UP, -fwd), hit.position)
		d.modulate.a = 1.0
		d.visible = true
