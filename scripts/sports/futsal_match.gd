# FutsalMatch - the downtown 3v3 futsal court's game (D-198; D-226 as close to Rematch 3v3 as we get): a child of the futsal_court landmark at the centre
# spot on the turf (court frame = this node's frame, see FutsalRules), so its node path is the same on every PC.
#   Joining: E at a gate spot (group "sport_spots": 0 = blue gate, 1 = red gate) takes a bot's place on that side; holding E leaves (SportInput). Empty places
#     are always bots. The first person starts a match after start_delay; while somebody is in, the next one follows. The gates are shut while
#     people play; whoever leaves stands outside his gate. Dying leaves too.
#   A person's body: Player._simulate hands every input to drive(), on the host and on the guest's own PC alike: the input's buttons and look go into his
#     FutsalRunner, which says how fast the body goes. So nothing but inputs ever comes from a guest, and his PC knows at once what the host will say.
#   Host, after the players have moved (priority 10): FutsalRules.step(), then snapshots (FutsalSnap, unreliable, snap_hz, each guest near by his own) and
#     events (reliable, for sounds, banners, the replay).
#   Guest: the others from the snapshots, a little behind the host's clock (FutsalFilm); his own runner and the ball he plays from FutsalForecast.
#   Everybody: six FutsalFigures (bodies), FutsalPitch (ball, rings, boards, nets, sounds), FutsalCamera behind his own man, FutsalHud, FutsalReplay.
# Depends on: FutsalRules and its parts, FutsalFigure, FutsalPitch, FutsalCamera, FutsalReplay, FutsalHud, SportInput, NetClock, NetState, Player.
class_name FutsalMatch
extends Node3D

const ASLEEP_M := 160.0
# Player's intent flags -> FutsalRunner's buttons
const FLAGS := {2: FutsalRunner.SPRINT, 4: FutsalRunner.STANCE, 512: FutsalRunner.PUSH, 2048: FutsalRunner.SHOOT, 4096: FutsalRunner.PASS, 8192: FutsalRunner.LOB,
	16384: FutsalRunner.TACKLE, 32768: FutsalRunner.FLICK}

static var _all: Array[FutsalMatch] = []

var t: Dictionary
var s: FutsalState          # host: the match; guest: its score, clock and phase
var meta: Dictionary = {"peers": [0, 0, 0, 0, 0, 0], "names": ["", "", "", "", "", ""]}  # synced
var film: FutsalFilm        # guest: what the host sent
var fore: FutsalForecast    # guest in the match: his own now
var pitch: FutsalPitch
var replay: FutsalReplay
var cam: FutsalCamera       # while the local player is in the match
var figures: Array[FutsalFigure] = []
var hud: FutsalHud
var shown: Array[FutsalRunner] = []   # what this frame's picture shows
var shown_ball := Vector3.ZERO
var shown_v := Vector3.ZERO
var shown_owner := -1

var _clock: NetClock
var _before: Array[Vector2] = []      # host: where the runners and the ball were a tick ago
var _ball_before := Vector3.ZERO
var _snap := FutsalSnap.new()
var _snap_left := 0.0
var _start_left := -1.0
var _check := 0.0
var _sleeps := false                  # D-221 F
var _awake_in := 0.0
var _late: Array = []                 # guest: [tick, event] still to come in the picture
var _heard_own := {}                  # guest: event kind -> s since his own forecast played it
var _look_ready := false
var _doors: Array[CollisionShape3D] = []  # the gates are shut while people play


func _enter_tree() -> void:
	_all.append(self)


func _exit_tree() -> void:
	_all.erase(self)


func _ready() -> void:
	add_to_group("activities")  # D-202: Player.busy_activity() asks has_player
	add_to_group("futsal_matches")
	add_to_group("no_merge")
	process_physics_priority = 10  # after the players have moved this tick
	t = FutsalRules.tuning()
	s = FutsalRules.new_state(t)
	film = FutsalFilm.new(14, s.run.size())
	_clock = get_tree().get_first_node_in_group("net_clock") as NetClock
	pitch = FutsalPitch.new()
	pitch.name = "Pitch"
	pitch.setup(t)
	add_child(pitch)
	replay = FutsalReplay.new()
	replay.name = "Replay"
	replay.setup(self)
	add_child(replay)
	for i in s.run.size():
		var r := FutsalRunner.new()
		r.slot = i
		r.team = s.run[i].team
		r.p = s.run[i].p
		r.face = s.run[i].face
		shown.append(r)
		_before.append(s.run[i].p)
		var fig := FutsalFigure.new()
		fig.name = "Bot_%d" % i
		add_child(fig)
		fig.setup(t, i)
		figures.append(fig)
	shown_ball = s.ball.p
	_ball_before = s.ball.p
	_gates()
	NetState.on_join(self, _on_peer_connected)  # D-221
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)


# --- joining and leaving (host) ---------------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func request_use(index: int) -> void:
	var p := _sender()
	if p == null:
		return
	var peer := int(p.peer_id)
	if (meta.peers as Array).has(peer):
		_host_leave(peer)
		return
	var team := clampi(index, 0, 1)
	var n := int(t.match.team_size)
	for k in n:
		var slot := team * n + k
		if int(meta.peers[slot]) == 0:
			meta.peers[slot] = peer
			meta.names[slot] = _name(peer)
			s.run[slot].peer = peer
			s.run[slot].name = meta.names[slot]
			s.run[slot]._was = 255  # what he holds while he joins is no press
			_sync_meta.rpc(meta)
			_toast(peer, "You play for %s. %d minutes, first to %d goals ahead wins early. Hold %s to leave." % [str(t.match.team_names[team]),
				int(float(t.match.match_s) / 60.0), int(t.match.mercy), "E"])
			if s.phase == "wait":
				if _start_left < 0.0:
					_start_left = float(t.match.start_delay)
			_place(slot)
			return
	_toast(peer, "%s is full of players" % str(t.match.team_names[team]))


# He stands where his runner stands (a kick-off, a place taken over).
func _place(slot: int) -> void:
	var node := _player(int(meta.peers[slot]))
	if node == null:
		return
	var r := s.run[slot]
	node._host_teleport(global_transform * Vector3(r.p.x, 0.06, r.p.y))
	r.v = Vector2.ZERO


func _host_leave(peer: int) -> void:
	var slot := (meta.peers as Array).find(peer)
	if slot < 0:
		return
	var node := _player(peer)
	if node and not node.health.is_dead():  # out through his gate
		var in_court: Vector3 = global_transform.affine_inverse() * (node.global_position as Vector3)
		var hw := float(t.court.width) * 0.5
		if absf(in_court.x) < hw + 0.5 and absf(in_court.z) < float(t.court.length) * 0.5 + 0.5:
			var team := s.run[slot].team
			node._host_teleport(global_transform * Vector3((-1.0 if team == 0 else 1.0) * (hw + 1.0), 0.1, float(t.court.gate_z[team])))
	meta.peers[slot] = 0
	meta.names[slot] = ""
	s.run[slot].peer = 0
	s.run[slot].name = ""
	if _humans() == 0:
		s.phase = "wait"
		_start_left = -1.0
		s.level = int(t.bots.start_level)
	_sync_meta.rpc(meta)


# "Give it to me": the bots of his side think of him first, everybody of his side hears and sees it.
@rpc("any_peer", "call_local", "reliable")
func request_call() -> void:
	var p := _sender()
	if p == null:
		return
	var slot := (meta.peers as Array).find(int(p.peer_id))
	if slot < 0 or s.phase != "play" or s.brains[slot].call_t > float(t.bots.call_s) - 0.6:
		return
	s.brains[slot].call_t = float(t.bots.call_s)
	_send_events([["call", slot, 0.0]])


# --- the body of a person -----------------------------------------------------------------------------------

static func of(player: Node) -> FutsalMatch:
	for m in _all:
		if m.has_player(int(player.peer_id)):
			return m
	return null


# D-202: is this peer playing here (no weapons meanwhile)?
func has_player(peer: int) -> bool:
	return peer != 0 and (meta.peers as Array).has(peer)


# Player._simulate, on the host for everybody and on a guest's PC for himself: one input moves the body. push: a shove from outside (m/s).
func drive(player: Node, move: Vector2, flags: int, push: Vector3, dt: float) -> void:
	var slot := (meta.peers as Array).find(int(player.peer_id))
	var guest := not multiplayer.is_server()
	if guest and (fore == null or fore.slot != slot):
		fore = FutsalForecast.new(int(t.match.team_size))
		fore.slot = slot
		fore.s.phase = s.phase
		fore.s.ball.p = s.ball.p
	var st: FutsalState = fore.s if guest else s
	var r := st.run[slot]
	var inv := global_transform.affine_inverse()
	var feet: Vector3 = inv * (player.global_position as Vector3)
	r.p = Vector2(feet.x, feet.z)
	var look := global_basis.inverse() * (Basis.from_euler(Vector3(FutsalCamera.pitch_of(float(player.pitch)), float(player.yaw), 0.0)) * Vector3.FORWARD)
	var aim := FutsalAim.point(t, FutsalAim.eye(t.feel, Vector3(r.p.x, 0.0, r.p.y), look), look)
	var wish3 := global_basis.inverse() * (Basis(Vector3.UP, float(player.yaw)) * Vector3(move.x, 0.0, move.y))
	var wish := Vector2(wish3.x, wish3.z)
	var buttons := 0
	for k: int in FLAGS:
		if (flags & k) != 0:
			buttons |= int(FLAGS[k])
	var look_yaw := atan2(look.x, look.z)
	var free := FutsalRules.freedom(s.phase)
	if free == 0:
		r.v = Vector2.ZERO
		r._was = buttons
		r.face = lerp_angle(r.face, look_yaw, 0.1)
	else:
		r.step(t, dt, wish, buttons, aim, look_yaw, st.events, free < 2)
	var floor_v: float = -2.0 if player.is_on_floor() else player.velocity.y - 9.8 * dt
	var out := global_basis * Vector3(r.v.x, 0.0, r.v.y)
	player.velocity = Vector3(out.x, floor_v, out.z) + push
	player.move_and_slide()
	feet = inv * (player.global_position as Vector3)
	r.p = Vector2(feet.x, feet.z)
	if player.is_on_wall():  # what is left of the speed along the boards
		var got := global_basis.inverse() * (player.velocity as Vector3)
		var left := Vector2(got.x, got.z)
		if left.length() < r.v.length():
			r.v = left
	if guest:
		fore.record(int(player._seq), wish, buttons, aim, look_yaw)


# --- a tick --------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if multiplayer.is_server():
		if not _sleeps:
			_host_tick(delta)
	elif fore != null:
		if has_player(multiplayer.get_unique_id()):
			_guest_tick(delta)
		else:
			fore = null


func _host_tick(delta: float) -> void:
	if _start_left >= 0.0:
		_start_left -= delta
		if _start_left < 0.0 and _humans() > 0:
			FutsalRules.start_match(s, t, randi() & 1)
			s.events.append(["start", -1, float(s.level)])
			_line_up()
	for i in s.run.size():
		_before[i] = s.run[i].p
	_ball_before = s.ball.p
	var phase := s.phase
	FutsalRules.step(s, t, delta)
	if s.phase != phase:
		if s.phase == "kickoff":
			_line_up()
		elif s.phase == "wait" and _humans() > 0:
			_next_level()
			_start_left = float(t.match.start_delay)  # the last match is over: the next one
	if not s.events.is_empty():
		_send_events(s.events)
		s.events = []
	_snap_left -= delta
	if _snap_left <= 0.0:
		_snap_left += 1.0 / float(t.net.snap_hz)
		_send_snaps()
	_check -= delta
	if _check <= 0.0:
		_check = 0.5
		for peer: int in (meta.peers as Array):
			if peer != 0:
				var pl := _player(peer)
				if pl == null or pl.health.is_dead() or pl.global_position.distance_to(global_position) > float(t.match.leave_m):
					_host_leave(peer)
					break


func _line_up() -> void:
	for i in s.run.size():
		_before[i] = s.run[i].p
		if s.run[i].peer != 0:
			_place(i)


# People who win meet better bots, people who are beaten badly weaker ones. People on both sides: it stays.
func _next_level() -> void:
	var sides := [false, false]
	for r in s.run:
		if r.peer != 0:
			sides[r.team] = true
	if sides[0] == sides[1]:
		return
	var team := 0 if sides[0] else 1
	var lead := int(s.score[team]) - int(s.score[1 - team])
	var step := 1 if lead > 0 else (-1 if lead <= -int(t.bots.down_by) else 0)
	s.level = clampi(s.level + step, 0, (t.bots.levels as Array).size() - 1)


func _send_snaps() -> void:
	var peers := multiplayer.get_peers()
	if peers.is_empty():
		return
	_snap.take(s, _clock.tick if _clock else Engine.get_physics_frames())
	for peer in peers:
		var node := _player(peer)
		if node == null:
			continue
		var slot := (meta.peers as Array).find(peer)
		if slot < 0 and node.global_position.distance_squared_to(global_position) > ASLEEP_M * ASLEEP_M:
			continue
		_take_snap.rpc_id(peer, _snap.to_bytes(s.run[slot], int(node.net_ack_seq)) if slot >= 0 else _snap.to_bytes())


@rpc("authority", "call_remote", "unreliable_ordered")
func _take_snap(data: PackedByteArray) -> void:
	var f := film.next()
	if not f.read(data) or (film.count > 0 and f.tick <= film.at(0).tick):
		return
	film.done()
	f.give_state(s)
	s.ball.p = f.ball_p
	if fore != null:
		fore.replay(f, t, get_physics_process_delta_time())


func _guest_tick(delta: float) -> void:
	fore.tick(t, delta)
	fore.weigh(t, delta, film.run)
	for k: String in _heard_own.keys():
		_heard_own[k] = float(_heard_own[k]) + delta
	for e: Array in fore.s.events:
		if int(e[1]) == fore.slot or str(e[0]) in ["wall", "net", "post", "bounce"] and fore.share > 0.5:
			_heard_own[str(e[0])] = 0.0
			_play_event(e)
	fore.s.events.clear()


# D-221 F nobody in the match and no player (on a guest: not you) within ASLEEP_M: the court sleeps, and its host sends nothing.
func _asleep(delta: float) -> bool:
	_awake_in -= delta
	if _awake_in <= 0.0:
		_awake_in = 0.5
		_sleeps = _humans() == 0 and not replay.running() and _look_ready
		if _sleeps:
			for p: Node3D in get_tree().get_nodes_in_group("players" if multiplayer.is_server() else "local_player"):
				if p.global_position.distance_squared_to(global_position) < ASLEEP_M * ASLEEP_M:
					_sleeps = false
	return _sleeps


# --- events (sounds, banners, replay) ---------------------------------------------------------------------------

func _send_events(ev: Array) -> void:
	_events.rpc(ev, _clock.tick if _clock else 0, [int(s.score[0]), int(s.score[1])])


@rpc("authority", "call_local", "reliable")
func _events(ev: Array, tick: int, score: Array) -> void:
	if multiplayer.is_server():
		for e: Array in ev:
			_play_event(e)
		return
	for e: Array in ev:
		_late.append([tick, e, score])


func _play_late() -> void:
	var now := _view_tick()
	while not _late.is_empty():
		if float(_late[0][0]) > now and _late.size() < 200:
			return
		var q: Array = _late.pop_front()
		var e: Array = q[1]
		var kind := str(e[0])
		if fore != null and (int(e[1]) == fore.slot or int(e[1]) < 0) and float(_heard_own.get(kind, 9.0)) < 0.7:
			continue  # his own foot: seen and heard already
		if kind == "goal":
			s.score = q[2]
		_play_event(e)


func _play_event(e: Array) -> void:
	var slot := int(e[1])
	pitch.event(e, shown_ball, shown[slot].p if slot >= 0 and slot < shown.size() else Vector2.ZERO)
	if cam:
		cam.event(e, slot >= 0 and slot == my_slot())
	match str(e[0]):
		"goal":
			replay.queue(int(e[3]))
			if slot >= 0 and slot < figures.size() and figures[slot].team() == int(e[3]):
				figures[slot].celebrate = 4.0
		"reset", "start":
			for f in figures:
				f.celebrate = 0.0
			_face_goal()
	if hud:
		hud.event(e, meta.names, s)


# At a kick-off everybody looks at the goal he attacks.
func _face_goal() -> void:
	var me := local_player()
	var slot := my_slot()
	if me == null or slot < 0:
		return
	var d := global_basis * Vector3(0.0, 0.0, FutsalRules.attack(s.run[slot].team))
	me.yaw = atan2(-d.x, -d.z)
	me.pitch = -0.12
	me.rotation.y = me.yaw
	me.head.rotation.x = me.pitch


# --- the picture ------------------------------------------------------------------------------------------------

func _view_tick() -> float:
	return _clock.view_tick() + Engine.get_physics_interpolation_fraction() if _clock else film.newest() - 4.0


func _process(delta: float) -> void:
	if _asleep(delta):
		return
	var frac := Engine.get_physics_interpolation_fraction()
	if multiplayer.is_server():
		for i in shown.size():
			var r := s.run[i]
			shown[i].copy_look(r)
			if _before[i].distance_squared_to(r.p) < 1.0:
				shown[i].p = _before[i].lerp(r.p, frac)
		shown_ball = _ball_before.lerp(s.ball.p, frac) if _ball_before.distance_squared_to(s.ball.p) < 4.0 else s.ball.p
		shown_v = s.ball.v
		pitch.spin = s.ball.spin
		shown_owner = s.owner
	else:
		if film.count == 0:
			return
		_play_late()
		film.sample(_view_tick())
		for i in shown.size():
			shown[i].copy_look(film.run[i])
			shown[i].team = i / int(t.match.team_size)
			shown[i].slot = i
		shown_ball = film.ball
		shown_v = film.ball_v
		pitch.spin = film.spin
		shown_owner = film.owner
		if fore != null:
			var mine := fore.me()
			shown[fore.slot].copy_look(mine)
			var mine_now := fore.before.lerp(fore.s.ball.p, frac) if fore.before.distance_squared_to(fore.s.ball.p) < 4.0 else fore.s.ball.p
			shown_ball = shown_ball.lerp(mine_now + fore.fix, fore.share)
			if fore.share > 0.5:
				shown_v = fore.s.ball.v
				pitch.spin = fore.s.ball.spin
				shown_owner = fore.s.owner
	_people(frac)
	replay.film_live(delta)
	if replay.running():
		replay.play(delta)
	pitch.show_ball(shown_ball, shown_v, delta)
	for i in figures.size():
		figures[i].show_runner(shown[i], shown_ball, shown_v, shown_owner == i, delta, replay.running())
		pitch.show_ring(i, figures[i].at, i == my_slot())
	pitch.show_boards(s, _humans() > 0)
	_look_ready = true
	_local(delta)


# People: their real bodies are the figures; where a guest's own picture has them (NetClock), so his ball is at their feet.
func _people(_frac: float) -> void:
	for i in figures.size():
		var peer := int(meta.peers[i])
		var node := _player(peer) if peer != 0 else null
		figures[i].wear(node)
		if node == null:
			continue
		if node.is_local:
			var at: Vector3 = global_transform.affine_inverse() * _smooth_feet(node)
			shown[i].p = Vector2(at.x, at.z)


# The local player between his last two steps (EyeSmoother draws him there).
func _smooth_feet(node: Node3D) -> Vector3:
	var eye := node.get_node_or_null("EyeSmoother") as EyeSmoother
	if eye == null or eye._prev == Vector3.INF:
		return node.global_position
	return eye._prev.lerp(eye._cur, Engine.get_physics_interpolation_fraction())


func my_slot() -> int:
	return (meta.peers as Array).find(multiplayer.get_unique_id())


func _local(delta: float) -> void:
	var me := local_player()
	if me == null:
		return
	var slot := my_slot()
	var sport: SportInput = me.sport
	if slot >= 0 and sport.mode != "futsal":
		sport.enter("futsal", self)
		cam = FutsalCamera.new()
		cam.setup(self, me)
		add_child(cam)
		_face_goal()
		var big := get_tree().get_first_node_in_group("hud")
		if hud == null and big:
			hud = FutsalHud.new()
			hud.setup(t)
			big.add_child(hud)
	elif slot < 0 and sport.game == self:
		sport.leave(self)
		if cam:
			cam.leave()
			cam = null
		if hud:
			hud.queue_free()
			hud = null
	if cam:
		cam.follow(shown[slot], shown_ball, delta)
	if hud and slot >= 0:
		hud.show_state(s, shown, slot, fore.me() if fore else s.run[slot], shown_ball, shown_v, cam, delta)


# --- the rest -----------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _sync_meta(m: Dictionary) -> void:
	meta = m
	for d in _doors:
		d.set_deferred("disabled", _humans() == 0)
	if not multiplayer.is_server():
		for i in s.run.size():
			s.run[i].peer = int(meta.peers[i])


func _on_peer_connected(peer: int) -> void:
	if multiplayer.is_server():
		_sync_meta.rpc_id(peer, meta)


func _on_peer_disconnected(peer: int) -> void:
	if multiplayer.is_server():
		_host_leave(peer)


func _humans() -> int:
	var n := 0
	for p: int in (meta.peers as Array):
		if p != 0:
			n += 1
	return n


func _sender() -> Node:
	if not multiplayer.is_server():
		return null
	var peer := multiplayer.get_remote_sender_id()
	if peer == 0:
		peer = multiplayer.get_unique_id()
	var p := _player(peer)
	return null if p == null or p.health.is_dead() else p


func _player(peer: int) -> Node:
	if peer == 0:
		return null
	for p in get_tree().get_nodes_in_group("players"):
		if "peer_id" in p and p.peer_id == peer:
			return p
	return null


func local_player() -> Node:
	return get_tree().get_first_node_in_group("local_player")


func _name(peer: int) -> String:
	var p := _player(peer)
	if p == null:
		return ""
	return str(p.net_name) if str(p.net_name) != "" else "Player %d" % peer


func _toast(peer: int, text: String) -> void:
	_toast_rpc.rpc_id(peer, text)


@rpc("authority", "call_local", "reliable")
func _toast_rpc(text: String) -> void:
	var big := get_tree().get_first_node_in_group("hud")
	if big:
		big.show_toast(text, 5.0)


# The two gate spots in the side boards (blue gate on -x, red on +x): E there joins that side.
func _gates() -> void:
	var hw := float(t.court.width) * 0.5
	var gz: Array = t.court.gate_z
	for team in 2:
		var body := StaticBody3D.new()
		body.name = "Gate_%d" % team
		body.collision_layer = 8  # interactables only: the look ray finds it, it doesn't block the doorway
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.3, 2.2, float(t.court.gate_w))
		cs.shape = box
		body.add_child(cs)
		body.position = Vector3((-hw if team == 0 else hw), 1.1, float(gz[team]))
		body.add_to_group("sport_spots")
		body.set_meta("target", self)
		body.set_meta("index", team)
		body.set_meta("display_name", "Join %s for futsal, 3v3, %d minutes" % [str(t.match.team_names[team]), int(float(t.match.match_s) / 60.0)])
		add_child(body)
		var door := StaticBody3D.new()
		var ds := CollisionShape3D.new()
		ds.shape = box
		ds.disabled = true
		door.add_child(ds)
		door.position = body.position
		add_child(door)
		_doors.append(ds)
