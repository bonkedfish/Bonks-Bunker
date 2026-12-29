# CasinoTable - D-200 base of every casino game node (blackjack, hold'em, roulette, slots, cage), placed by the casino
# landmark (a landmark child, so its path is the same on every peer). Seats: E at a seat spot (group sport_spots)
# sits or stands (host decides; `peers` is synced); walking seat_m away, dying or disconnecting stands you up.
# The local player in a seat gets SportInput mode "casino" (weapon away, no firing), the mouse, and a CasinoHud the
# subclass fills (_hud_update) and answers (_on_button). D-216: dealers and patrons are CrowdStage people (add_npc; who they are:
# data/crowd/casino_people.json), players who sit are shown sitting and look from the seat (SeatBodies, _sitter()).
# Subclasses override the _hooks below; the host owns all chips.
# Depends on: CasinoKit, CasinoHud, CrowdStage, SeatBodies, SportInput, HUD (group "hud").
class_name CasinoTable
extends Node3D

static var _people: Dictionary = {}

const FAR_M := 70.0
var _far_in := 0.0  # D-221 F
var peers: Array = []          # synced: peer id per seat (0 = empty)
var _t_casino: Dictionary = {}
var _hud: CasinoHud = null
var _dealer_i := -1            # D-216 the dealer in `crowd`
var _check := 0.0
var crowd := CrowdStage.new()  # D-216 dealers, patrons
var seats := SeatBodies.new()  # D-216 players, sitting
var _was_seated := false


func _ready() -> void:
	add_to_group("activities")  # D-202: Player.busy_activity() asks has_player
	_t_casino = DataLoader.load_json("res://data/casino/casino.json")
	add_to_group("casino_tables")
	add_to_group("no_merge")
	crowd.name = "Crowd"
	add_child(crowd)
	seats.name = "Seats"
	seats.table = self
	add_child(seats)
	var pts := _seat_points()
	peers.resize(pts.size())
	peers.fill(0)
	for i in pts.size():
		CasinoKit.spot(self, pts[i], i, _seat_label(i))
	_build()
	NetState.on_join(self, _on_peer_connected)  # D-221
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)


# --- hooks ----------------------------------------------------------------------------------------------------

func _seat_points() -> Array:  # local positions of the E spots
	return [Vector3.ZERO]


func _seat_label(_i: int) -> String:
	return "Sit down"


func _seat_free(i: int) -> bool:  # AI patrons' seats say no
	return int(peers[i]) == 0


func _build() -> void:
	pass


# D-216 how seat i is sat on: {pos (under the hips), yaw (the sitter's rotation.y), seat_h, foot_h, table_h, table_ahead, aim (what
# the camera turns to), gaze, act}, table space. {} = you stand there.
func _sitter(_i: int) -> Dictionary:
	return {}


func _on_sit(_peer: int, _i: int) -> void:
	pass


func _on_stand(_peer: int, _i: int) -> void:
	pass


func _sync_to(_peer: int) -> void:  # a late joiner gets the current state
	pass


func _hud_update(_hud_node: CasinoHud, _seat: int) -> void:
	pass


func _on_button(_id: String) -> void:
	pass


func _host_tick(_delta: float) -> void:
	pass


func _local_tick(_delta: float) -> void:
	pass


# --- host -------------------------------------------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func request_use(index: int) -> void:
	var p := _sender()
	if p == null:
		return
	var peer := int(p.peer_id)
	var at := peers.find(peer)
	if at >= 0:
		_stand(at)
		return
	if index < 0 or index >= peers.size():
		return
	if not _seat_free(index):
		index = -1  # that seat is taken: the next free one
		for k in peers.size():
			if _seat_free(k):
				index = k
				break
		if index < 0:
			toast(peer, "No free seats here")
			return
	peers[index] = peer
	_peers_rpc.rpc(peers)
	_on_sit(peer, index)


func _stand(i: int) -> void:
	var peer := int(peers[i])
	if peer == 0:
		return
	peers[i] = 0
	_peers_rpc.rpc(peers)
	_on_stand(peer, i)


func _physics_process(delta: float) -> void:
	if multiplayer.multiplayer_peer == null or not multiplayer.is_server():
		return
	_host_tick(delta)
	_check -= delta
	if _check > 0.0:
		return
	_check = 0.5
	var pts := _seat_points()
	for i in peers.size():
		var peer := int(peers[i])
		if peer == 0:
			continue
		var p := CasinoKit.player(get_tree(), peer)
		if p == null or p.health.is_dead() or p.global_position.distance_to(to_global(pts[i])) > float(_t_casino.get("seat_m", 2.6)):
			_stand(i)


func _on_peer_connected(peer: int) -> void:
	if multiplayer.is_server():
		_peers_rpc.rpc_id(peer, peers)
		_sync_to(peer)


func _on_peer_disconnected(peer: int) -> void:
	if multiplayer.is_server() and peers.has(peer):
		_stand(peers.find(peer))


func _sender() -> Node:
	if not multiplayer.is_server():
		return null
	var peer := multiplayer.get_remote_sender_id()
	if peer == 0:
		peer = multiplayer.get_unique_id()
	var p := CasinoKit.player(get_tree(), peer)
	return null if p == null or p.health.is_dead() else p


func sender_peer() -> int:
	var peer := multiplayer.get_remote_sender_id()
	return multiplayer.get_unique_id() if peer == 0 else peer


func toast(peer: int, text: String) -> void:
	_toast_rpc.rpc_id(peer, text)


@rpc("authority", "call_local", "reliable")
func _toast_rpc(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		hud.show_toast(text, 2.5)


@rpc("authority", "call_local", "reliable")
func _peers_rpc(p: Array) -> void:
	peers = p


# --- every peer: the local player ------------------------------------------------------------------------------------

func my_seat() -> int:
	if multiplayer.multiplayer_peer == null:
		return -1
	return peers.find(multiplayer.get_unique_id())


func _process(delta: float) -> void:
	var me := CasinoKit.local_player(get_tree())
	if me == null:
		return
	if not _was_seated and me.global_position.distance_squared_to(global_position) > FAR_M * FAR_M:  # D-221 F twice a second is enough from out there
		_far_in -= delta
		if _far_in > 0.0:
			return
		_far_in = 0.5
	crowd.tick(me.global_position, delta)
	var seat := my_seat()
	seats.tick(delta, me, seat)
	var sport: SportInput = me.get_node_or_null("Sport")
	if seat >= 0:
		if not _was_seated:
			_was_seated = true
			tell("sit")
			if sport:
				sport.enter("casino", self)
			_hud = CasinoHud.new()
			_hud.pressed.connect(_on_hud_pressed)
			var hud_root := get_tree().get_first_node_in_group("hud")
			(hud_root if hud_root else get_tree().root).add_child(_hud)
		var peek := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not _sitter(seat).is_empty()  # D-216 look round
		if peek and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and get_window().has_focus():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif not peek and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_hud_update(_hud, seat)
		_local_tick(delta)
	elif _was_seated:
		_was_seated = false
		if sport:
			sport.leave(self)
		if _hud:
			_hud.queue_free()
			_hud = null
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if seat < 0:
		_local_tick(delta)


func _on_hud_pressed(id: String) -> void:
	if id == "leave":
		var s := my_seat()
		if s >= 0:
			request_use.rpc_id(1, s)
		return
	_on_button(id)


# --- dealers / patrons -------------------------------------------------------------------------------------------

# Somebody at local `pos`, turned by `yaw` (faces -Z at 0). role: a key of casino_people.json "roles" (or an id list).
# more: seat_h, table_h, gaze, near ... (CrowdStage). Returns the index in `crowd`.
func add_npc(pos: Vector3, yaw: float, role: Variant, act: String, more := {}) -> int:
	var place := {"id": who(role) if role is String else role, "act": act, "pos": pos, "yaw": yaw,
		"seed": hash(str(get_path()) + str(pos.snappedf(0.01))), "near": float(_t_casino.get("npc_near_m", 40.0))}
	place.merge(more, true)
	return crowd.add(place)


static func people_data() -> Dictionary:
	if _people.is_empty():
		_people = DataLoader.load_json("res://data/crowd/casino_people.json")
	return _people


# Model ids for a role, first choice first.
static func who(role: String) -> Array:
	return people_data().roles.get(role, [role, "survivor_matt"])


# D-216 something happened to the local player: people say something about it (CrowdChatter), the dealer looks at you.
func tell(event: String) -> void:
	var c := get_tree().get_first_node_in_group("casino_chatter") as CrowdChatter
	if c:
		c.tell(event)
	var d := crowd.person(_dealer_i)
	var me := CasinoKit.local_player(get_tree())
	if d and me and event != "bust":
		d.watch(me.camera.global_position, 2.6)
		if event == "sit":
			d.react("nod")


# A seat's person right now: the player sitting there or the patron.
func at_seat(i: int, npc := -1) -> CrowdPerson:
	var b := seats.body(i)
	return b if b else crowd.person(npc)


# D-202: is this peer playing here (no weapons meanwhile)?
func has_player(peer: int) -> bool:
	return peers.has(peer)
