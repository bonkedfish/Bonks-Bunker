# LootContainer — a searchable, shared container (D-023, D-026).
# The host rolls its loot table the first time anyone opens it and keeps the remaining `contents`
# (keyed by `container_id`, which is what saves will store). Players open it (E while looking at it),
# take one stack or everything (D-156: bottle caps go straight to the player who opens it); the host validates range/alive/availability and pushes the updated
# contents to everyone who has it open. `net_remaining` goes to every peer when it changes and to whoever joins, so prompts can show "(empty)"
# (D-221: by RPC; a synchronizer per container was one reliable packet each in the frame somebody joined).
# `streamed` (D-056): a loot spot inside a generated map cell — net_remaining stays on the host, no mesh, comes and goes with the cell;
# on the host it reads its saved contents from SaveDirector.world when it loads and writes them back when it unloads.
# Group "loot_containers". Depends on: LootDB, LootRules, CarryRules (interact range), LootUI (group "loot_ui"),
# SaveFormat + SaveDirector (group "save_director", streamed spots only), ContainerMesh + Sfx (session 12-11 look:
# a built model by kind, doors / lids that LootUI opens and shuts on this peer; 12-12: the host also tells players
# within containers.json open_sync_m to swing them while anyone has it open - looks only).
extends StaticBody3D

@export var container_id := ""
@export var display_name := "Cabinet"
@export var loot_table := "house_cabinet"
@export var size := Vector3(0.9, 1.0, 0.5)
@export var color := Color(0.45, 0.4, 0.35)
@export var streamed := false
@export var kind := ""  # session 12-11: ContainerMesh kind; "" = from display_name

var net_remaining := -1  # -1 = never opened; replicated
var contents: Dictionary = {}  # host: item_id -> count still inside

var _rolled := false
var _viewers: Dictionary = {}  # host: peer_id -> true
var _range := 2.5
var _parts: Array = []  # [pivot Node3D, ContainerMesh part] - doors / lids / drawers
var _tween: Tween
var _shown_open := false  # this peer's view, so the opener's own call and the host's word don't play it twice


func _ready() -> void:
	add_to_group("loot_containers")
	var old_sync := get_node_or_null("Sync")  # landmarks built before D-221 carry one
	if old_sync:
		old_sync.queue_free()
	if not streamed:
		NetState.on_join(self, func(peer: int) -> void:
			if net_remaining >= 0:
				_set_remaining.rpc_id(peer, net_remaining), true)
	_range = CarryRules.load_tuning().get("interact_range", 2.5)
	var mesh := get_node_or_null("Mesh") as MeshInstance3D
	if mesh:
		_dress.call_deferred(mesh)
	var shape := BoxShape3D.new()
	shape.size = size
	$Collider.shape = shape
	$Collider.position.y = size.y * 0.5
	if streamed and _is_host():
		var saves := get_tree().get_first_node_in_group("save_director")
		if saves and saves.world.get("containers", {}).has(container_id):
			host_load_state(SaveFormat.clean_items(saves.world.containers[container_id]))


# Session 12-11: the look (ContainerMesh) - kind from the name, its front turned away from the nearest wall, paint and
# wear from its id - built a physics frame in, once the walls round it are in the world. Presentation only.
func _dress(mesh: MeshInstance3D) -> void:
	await get_tree().physics_frame
	if not is_inside_tree() or not is_instance_valid(mesh):
		return
	var d := ContainerMesh.data()
	var k := kind if kind != "" else ContainerMesh.kind_for(display_name)
	var front := _front_yaw(float(d.get("front_probe_m", 1.2)))
	var sz := size if absf(sin(front)) < 0.5 else Vector3(size.z, size.y, size.x)
	var r := RandomNumberGenerator.new()
	r.seed = hash(container_id if container_id != "" else str(global_position.snapped(Vector3.ONE * 0.1)))
	var built := ContainerMesh.build(k, sz, r.randi() % 4)
	mesh.mesh = built.body
	mesh.position = Vector3.ZERO
	mesh.rotation.y = front
	var kd: Dictionary = (d.kinds as Dictionary).get(k, {})
	var pal: Array = kd.get("palette", [[color.r, color.g, color.b]])
	var c: Array = pal[r.randi() % pal.size()]
	var w: Array = kd.get("wear", [0.3, 0.6])
	var ru: Array = kd.get("rust", [0.1, 0.4])
	var di: Array = kd.get("dirt", [0.2, 0.6])
	var vals := {"paint": Color(c[0], c[1], c[2]), "wear": r.randf_range(w[0], w[1]), "rust": r.randf_range(ru[0], ru[1]),
		"dirt": r.randf_range(di[0], di[1]), "seed": r.randf() * 100.0}
	_look(mesh, vals)
	for p: Dictionary in built.parts:
		var piv := Node3D.new()
		piv.position = p.pivot
		mesh.add_child(piv)
		var mi := MeshInstance3D.new()
		mi.mesh = p.mesh
		piv.add_child(mi)
		_look(mi, vals)
		_parts.append([piv, p])


# D-224: containers in the open houses belong to the map cell and get their look only while somebody is near (HouseRooms).
func dress(mesh: MeshInstance3D) -> void:
	_dress(mesh)


func undress() -> void:
	if _tween:
		_tween.kill()
	_parts.clear()
	_shown_open = false


func _look(mi: MeshInstance3D, vals: Dictionary) -> void:
	for k: String in vals:
		mi.set_instance_shader_parameter(k, vals[k])


# The yaw that turns the model's front (+Z) to the open side: +Z unless a wall is within probe_m there, else the
# side with the most room.
func _front_yaw(probe_m: float) -> float:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3.UP * size.y * 0.5
	var best := 0.0
	var best_free := -1.0
	for yaw: float in [0.0, PI * 0.5, -PI * 0.5, PI]:
		var dir := global_basis * Vector3(sin(yaw), 0.0, cos(yaw))
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * probe_m, 1, [get_rid()])
		var hit := space.intersect_ray(q)
		var free := probe_m if hit.is_empty() else from.distance_to(hit.position)
		if free >= probe_m:
			return yaw
		if free > best_free:
			best_free = free
			best = yaw
	return best


# Every peer's own view: swing the doors / lid / drawer open (with a little overshoot) or shut, with its sound.
func set_open(open: bool) -> void:
	if _parts.is_empty() or open == _shown_open:
		return
	_shown_open = open
	var d := ContainerMesh.data()
	var kd: Dictionary = (d.kinds as Dictionary).get(kind if kind != "" else ContainerMesh.kind_for(display_name), {})
	var snd: Array = kd.get("open" if open else "close", [])
	if snd.size() >= 3:
		Sfx.play_at(str(snd[0]), global_position + Vector3.UP * size.y * 0.5, float(snd[1]), float(snd[2]))
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	var t := float(d.get("open_s", 0.45))
	for pp: Array in _parts:
		var piv: Node3D = pp[0]
		var p: Dictionary = pp[1]
		var tw: PropertyTweener
		if p.has("slide"):
			tw = _tween.tween_property(piv, "position", (p.pivot as Vector3) + ((p.slide as Vector3) if open else Vector3.ZERO), t)
		elif float(p.get("angle", 0.0)) != 0.0:
			var target := Basis(p.axis as Vector3, float(p.angle)) if open else Basis.IDENTITY
			tw = _tween.tween_property(piv, "quaternion", target.get_rotation_quaternion(), t)
		if tw:
			tw.set_trans(Tween.TRANS_BACK if open else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if open else Tween.EASE_IN)


func _exit_tree() -> void:
	if not streamed or not _is_host() or not _rolled:
		return
	var saves := get_tree().get_first_node_in_group("save_director")
	if saves and saves.world.has("containers"):
		saves.world.containers[container_id] = contents.duplicate()


func _is_host() -> bool:
	return multiplayer.has_multiplayer_peer() and multiplayer.is_server()


# --- requests (any peer -> host) -------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func request_open() -> void:
	var player := _validated_player()
	if player == null:
		return
	if not _rolled:
		_rolled = true
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		contents = LootRules.roll(LootDB.get_table(loot_table), rng)
		_update_remaining()
	if contents.has("bottle_cap"):  # D-156 caps go to whoever opened it (the rest stays to share)
		_move_to(player, "bottle_cap", 0)
		_broadcast()
	_viewers[player.peer_id] = true
	_show_contents.rpc_id(player.peer_id, contents)
	_sync_open()


# n <= 0 takes the whole stack.
@rpc("any_peer", "call_local", "reliable")
func request_take(item_id: String, n: int) -> void:
	var player := _validated_player()
	if player == null or not _viewers.has(player.peer_id):
		return
	_move_to(player, item_id, n)
	_broadcast()


@rpc("any_peer", "call_local", "reliable")
func request_take_all() -> void:
	var player := _validated_player()
	if player == null or not _viewers.has(player.peer_id):
		return
	for id: String in contents.keys():
		_move_to(player, id, 0)
	_broadcast()


@rpc("any_peer", "call_local", "reliable")
func request_close() -> void:
	if multiplayer.is_server():
		_viewers.erase(_sender())
		_sync_open()


# --- host: saves (D-037) ---------------------------------------------------------------

# null = never opened (it rolls fresh the first time someone opens it), else what's still inside.
func host_save_state() -> Variant:
	if not _rolled:
		return null
	return contents.duplicate()


func host_load_state(items: Dictionary) -> void:
	_rolled = true
	contents = items
	_update_remaining()


# --- host ----------------------------------------------------------------------

func _move_to(player: Node, item_id: String, n: int) -> void:
	var available := int(contents.get(item_id, 0))
	var take := available if n <= 0 else mini(n, available)
	if take <= 0:
		return
	if available - take <= 0:
		contents.erase(item_id)
	else:
		contents[item_id] = available - take
	player.inventory.host_add(item_id, take)
	_update_remaining()


func _broadcast() -> void:
	var peers := multiplayer.get_peers()
	for peer: int in _viewers.keys():
		if peer == 1 or peer in peers:
			_show_contents.rpc_id(peer, contents)
		else:
			_viewers.erase(peer)
			_sync_open()


func _update_remaining() -> void:
	var total := 0
	for id: String in contents:
		total += int(contents[id])
	net_remaining = total
	if not streamed and is_inside_tree() and _is_host() and not multiplayer.get_peers().is_empty():
		_set_remaining.rpc(net_remaining)


@rpc("authority", "call_remote", "reliable")
func _set_remaining(n: int) -> void:
	net_remaining = n


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else multiplayer.get_unique_id()


# The requesting player's body, only if they're alive and within reach of this container.
func _validated_player() -> Node:
	if not multiplayer.is_server():
		return null
	var peer := _sender()
	for p in get_tree().get_nodes_in_group("players"):
		if p.peer_id == peer:
			if p.health.is_dead() or p.global_position.distance_to(global_position) > _range + 1.0:
				return null
			return p
	return null


# Host: open while anyone is looting it. Only players near it hear (a streamed spot exists only where its cell is
# loaded, and the cells around every player are).
func _sync_open() -> void:
	var open := not _viewers.is_empty()
	var reach := float(ContainerMesh.data().get("open_sync_m", 60.0))
	for p in get_tree().get_nodes_in_group("players"):
		if p.global_position.distance_to(global_position) > reach:
			continue
		if p.peer_id == multiplayer.get_unique_id():
			set_open(open)
		else:
			_open_seen.rpc_id(p.peer_id, open)


@rpc("authority", "call_remote", "reliable")
func _open_seen(open: bool) -> void:
	set_open(open)


# --- host -> one peer ----------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _show_contents(items: Dictionary) -> void:
	var ui := get_tree().get_first_node_in_group("loot_ui")
	if ui:
		ui.show_container(self, items)
