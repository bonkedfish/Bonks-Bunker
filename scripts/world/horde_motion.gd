# HordeMotion — D-155 zombie-driven motion. The host decides, every check_s: where horde_min zombies crowd within
# horde_m of an intact house front door (cells' FxSpots "door"), it slams open; where they crowd round a physics
# prop, PhysPropDirector.host_horde() breaks the glass / tips the shelf / shoves it. Each slam is a noise other
# zombies hear and goes to every peer reliably (late joiners get the list); every peer plays it back - a dark
# doorway over the closed door and the door panel swinging in with a bang - and a slammed door stays open (saved with
# the world: SaveDirector sub-director key "horde_doors"). Main adds it as "HordeMotion" (group "horde_motion").
# Numbers: data/tuning/horde_motion.json. Depends on: HordeRules, DataLoader, WorldStreamer (near_loaded, FxSpots),
# PhysPropDirector (group "phys_props"), ZombieDirector (group "zombie_director": host_noise), Sfx, groups
# "players" / "hittable" (team "zombies").
class_name HordeMotion
extends Node3D

const DATA_PATH := "res://data/tuning/horde_motion.json"

var t: Dictionary
var slams := 0                 # doors slammed this session (every peer, tests)
var _doors := {}               # id -> [hinge, yaw, width, height, colour, out]
var _door_cell := {}           # id -> Vector2i
var _slammed := {}             # id -> true
var _shown := {}               # id -> Node3D (an open door drawn)
var _seen := {}                # Vector2i -> true
var _zombies := PackedVector3Array()
var _check_in := 0.0
var _streamer: Node


func _ready() -> void:
	add_to_group("horde_motion")
	t = DataLoader.load_json(DATA_PATH)
	if t.is_empty():
		set_process(false)
		return
	multiplayer.peer_connected.connect(_on_peer_connected)


func host_save_state() -> Dictionary:
	return {"slammed": PackedStringArray(_slammed.keys().map(func(k: int) -> String: return str(k)))}


func host_load_state(data: Variant) -> void:
	if typeof(data) != TYPE_DICTIONARY:
		return
	for k in (data as Dictionary).get("slammed", []):
		_slammed[int(str(k))] = true


func _process(delta: float) -> void:
	if _streamer == null:
		_streamer = get_tree().get_first_node_in_group("world_streamer")
		if _streamer == null:
			return
	_check_in -= delta
	if _check_in > 0.0:
		return
	_check_in = float(t.check_s)
	_read_doors()
	_show_open()
	if not multiplayer.is_server():
		return
	_zombies.resize(0)
	for z in get_tree().get_nodes_in_group("hittable"):
		if z.get("team") == &"zombies" and z.get("net_active") != false and not z.health.is_dead():
			_zombies.append((z as Node3D).global_position)
	if _zombies.size() < int(t.horde_min):
		return
	var props := get_tree().get_first_node_in_group("phys_props")
	if props:
		props.host_horde(_zombies)
	for id: int in _doors:
		if _slammed.has(id):
			continue
		var d: Array = _doors[id]
		var front: Vector3 = (d[0] as Vector3) + Basis(Vector3.UP, float(d[1])) * Vector3(float(d[2]) * 0.5, 0.0, 0.0) + (d[5] as Vector3) * float(t.door_reach_m)
		if HordeRules.is_horde(HordeRules.crowd(_zombies, front, float(t.horde_m)), int(t.horde_min)):
			_slammed[id] = true
			var zd := get_tree().get_first_node_in_group("zombie_director")
			if zd and zd.has_method("host_noise"):
				zd.host_noise(front, float(t.slam_noise_m))
			_fx_slam.rpc(id)


func _read_doors() -> void:
	for c: Vector2i in _streamer.near_loaded:
		if _seen.has(c):
			continue
		_seen[c] = true
		var holder := (_streamer.near_loaded[c] as Node).get_node_or_null("FxSpots")
		if holder == null:
			continue
		var list: Array = holder.get_meta("spots", [])
		for i in list.size():
			var s: Array = list[i]
			if s[0] != "door":
				continue
			var id := ((c.x + 100) * 1000 + (c.y + 100)) * 1000 + i
			_doors[id] = s.slice(1)
			_door_cell[id] = c


# Slammed doors in loaded cells are drawn open; ones whose cell went away are dropped.
func _show_open() -> void:
	for id: int in _shown.keys():
		if not _streamer.near_loaded.has(_door_cell[id]):
			(_shown[id] as Node3D).queue_free()
			_shown.erase(id)
	for id: int in _slammed:
		if not _shown.has(id) and _doors.has(id) and _streamer.near_loaded.has(_door_cell[id]):
			_shown[id] = _door_node(id, false)


func _door_node(id: int, animate: bool) -> Node3D:
	var d: Array = _doors[id]
	var hinge: Vector3 = d[0]
	var yaw := float(d[1])
	var w := float(d[2])
	var h := float(d[3])
	var out: Vector3 = d[5]
	var root := Node3D.new()
	add_child(root)
	root.global_position = hinge
	var gap := MeshInstance3D.new()  # the dark doorway in front of the closed door in the trim mesh
	var gm := BoxMesh.new()
	gm.size = Vector3(w, h, 0.01)
	gap.mesh = gm
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.015, 0.015, 0.018)
	gap.material_override = dark
	root.add_child(gap)
	gap.global_transform = Transform3D(Basis(Vector3.UP, yaw), hinge + Basis(Vector3.UP, yaw) * Vector3(w * 0.5, h * 0.5, 0.0) + out * 0.01)
	var pivot := Node3D.new()
	root.add_child(pivot)
	pivot.global_position = hinge
	var panel := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(w, h, 0.045)
	panel.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = d[4]
	panel.material_override = mat
	pivot.add_child(panel)
	panel.position = Vector3(w * 0.5, h * 0.5, 0.0)
	var open_dir := -out.rotated(Vector3.UP, 0.0)  # swung in, away from the street
	var right := Basis(Vector3.UP, yaw) * Vector3.RIGHT
	var opened := right.lerp(open_dir, 0.9).normalized()
	var yaw_open := atan2(-opened.z, opened.x)
	pivot.rotation.y = yaw if animate else yaw_open
	if animate:
		var tw := create_tween()
		tw.tween_property(pivot, "rotation:y", yaw + wrapf(yaw_open - yaw, -PI, PI) * 1.12, 0.18).set_ease(Tween.EASE_IN)
		tw.tween_property(pivot, "rotation:y", yaw + wrapf(yaw_open - yaw, -PI, PI), 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	return root


@rpc("authority", "call_local", "reliable")
func _fx_slam(id: int) -> void:
	_slammed[id] = true
	slams += 1
	if _doors.has(id) and _streamer and _streamer.near_loaded.has(_door_cell[id]):
		if _shown.has(id):
			(_shown[id] as Node3D).queue_free()
		_shown[id] = _door_node(id, true)
		Sfx.play_at("door_slam", _doors[id][0])


func _on_peer_connected(peer: int) -> void:
	if multiplayer.is_server():
		_sync.rpc_id(peer, PackedInt32Array(_slammed.keys()))


@rpc("authority", "call_remote", "reliable")
func _sync(ids: PackedInt32Array) -> void:
	for id in ids:
		_slammed[id] = true
