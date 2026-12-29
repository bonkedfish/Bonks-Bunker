# StreetLightDirector — D-173 the street lamps at night. Pure decoration, local to every peer: reads the street_lamp
# clutter MultiMeshes of the near cells (WorldStreamer.near_loaded) every scan_s, seeds each lamp from its position
# (dead / steady / flicker), and at night gives the nearest working ones within max_m of the camera one of `count`
# pooled OmniLight3Ds (no shadows) plus a glowing head (one MultiMesh, emissive). Flicker eases in bursts like the
# interior lamps. count = graphics tier "street_lights" (0 = none). Nothing allocated per frame: the pool and the
# lamp list are reused. Tuning: data/tuning/street_lights.json. Depends on: DataLoader, Graphics, WorldStreamer
# (group "world_streamer"), DayNight (group "daynight").
class_name StreetLightDirector
extends Node3D

const DATA_PATH := "res://data/tuning/street_lights.json"

var lamps := PackedVector3Array()   # working lamp heads (world) in the near cells
var kinds := PackedByteArray()      # 1 steady, 2 flicker
var lit := 0                        # lights in use now (tests)
var _c: Dictionary
var _pool: Array[OmniLight3D] = []
var _glow: MultiMeshInstance3D
var _level := PackedFloat32Array()  # per pool slot: eased flicker level
var _hz := PackedFloat32Array()
var _slot_kind := PackedByteArray()
var _scan := 0.0
var _t := 0.0
var _seen := {}                     # MultiMeshInstance3D instance id -> true (already read)
var _streamer: Node


func _ready() -> void:
	_c = DataLoader.load_json(DATA_PATH)
	var n := 8  # pool ceiling; the tier's count uses the first ones
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = n
	mm.visible_instance_count = 0
	var sm := SphereMesh.new()
	var r := float(_c.glow_size_m)
	sm.radius = r
	sm.height = r * 1.4
	sm.radial_segments = 8
	sm.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(_c.color[0], _c.color[1], _c.color[2])
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = float(_c.glow_energy)
	sm.material = mat
	mm.mesh = sm
	_glow = MultiMeshInstance3D.new()
	_glow.multimesh = mm
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)
	for i in n:
		var l := OmniLight3D.new()
		l.light_color = mat.albedo_color
		l.omni_range = float(_c.range_m)
		l.omni_attenuation = float(_c.attenuation)
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_pool.append(l)
	_level.resize(n)
	_hz.resize(n)
	_slot_kind.resize(n)


func _process(delta: float) -> void:
	_t += delta
	_scan -= delta
	if _scan <= 0.0:
		_scan = float(_c.scan_s)
		_read_lamps()
		_assign()
	var low := float(_c.flicker_low)
	var k := 1.0 - exp(-delta * float(_c.ease))
	for i in lit:
		var target := 1.0
		if _slot_kind[i] == 2:
			var burst := sin(_t * 0.6 + _hz[i]) > 0.35
			target = low if burst and fmod(_t * _hz[i] + i * 0.31, 1.0) < 0.5 else 1.0
		else:
			target = 0.92 + 0.08 * sin(_t * 31.0 + i)  # sodium buzz
		_level[i] = lerpf(_level[i], target, k)
		_pool[i].light_energy = float(_c.energy) * _level[i]
		var xf := _glow.multimesh.get_instance_transform(i)
		_glow.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * maxf(_level[i], 0.05)), xf.origin))


# The street_lamp MultiMeshes of the near cells -> working heads (dead lamps are skipped).
func _read_lamps() -> void:
	if _streamer == null:
		_streamer = get_tree().get_first_node_in_group("world_streamer")
	if _streamer == null:
		return
	var alive := {}
	for cell: Node in _streamer.near_loaded.values():
		var clutter := cell.get_node_or_null("Clutter")
		if clutter == null:
			continue
		for m: Node in clutter.get_children():
			if m is MultiMeshInstance3D and str(m.name).begins_with("street_lamp"):
				alive[m.get_instance_id()] = m
	var changed := alive.size() != _seen.size()
	for id: int in alive:
		changed = changed or not _seen.has(id)
	if not changed:
		return
	var here := true
	for m: MultiMeshInstance3D in alive.values():
		here = MeshPlaces.known(m.multimesh) and here  # (asks for all of them)
	if not here:  # D-227 on their way: next look
		return
	_seen = {}
	lamps.clear()
	kinds.clear()
	var hd := Vector3(_c.head[0], _c.head[1], _c.head[2])
	for id: int in alive:
		_seen[id] = true
		var mi := alive[id] as MultiMeshInstance3D
		var mm := mi.multimesh
		var box := mm.mesh.get_aabb()
		var local := box.position + box.size * hd
		for j in mm.instance_count:
			var xf := mi.global_transform * MeshPlaces.at(mm, j)
			var p := xf * local
			var h := hash(Vector3i((xf.origin * 2.0).round()))
			var r := float(h % 1000) / 1000.0
			if r < float(_c.dead):
				continue
			lamps.append(p)
			kinds.append(2 if r < float(_c.dead) + float(_c.flicker) else 1)


func _assign() -> void:
	var dn := get_tree().get_first_node_in_group("daynight")
	var night := float(dn.night()) if dn else 0.0
	var count := mini(int(Graphics.setting("street_lights", 0)), _pool.size())
	var cam := get_viewport().get_camera_3d()
	if night < float(_c.night_on) or cam == null:
		count = 0
	var at := cam.global_position if cam else Vector3.ZERO
	var max2 := float(_c.max_m) * float(_c.max_m)
	var used := PackedInt32Array()
	while used.size() < count:
		var best := -1
		var best_d := max2
		for j in lamps.size():
			var d := lamps[j].distance_squared_to(at)
			if d < best_d and not used.has(j):
				best_d = d
				best = j
		if best < 0:
			break
		used.append(best)
	for i in _pool.size():
		var on := i < used.size()
		_pool[i].visible = on
		if on:
			var j := used[i]
			if _pool[i].global_position.distance_squared_to(lamps[j]) > 0.01:
				_level[i] = 0.0  # a newly lit slot warms up
				_hz[i] = 5.0 + float(hash(j) % 800) / 100.0
			_pool[i].global_position = lamps[j]
			_slot_kind[i] = kinds[j]
			_glow.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, lamps[j]))
	lit = used.size()
	_glow.multimesh.visible_instance_count = lit
