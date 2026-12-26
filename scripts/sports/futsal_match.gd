# FutsalMatch — the downtown 3v3 futsal court's game (D-198, Rematch-style since D-206): a child of the futsal_court
# landmark at the centre spot on the turf (court frame = this node's frame, see FutsalRules), so its node path is the
# same on every peer.
#   Host: E at a gate spot (group "sport_spots": index 0 = blue gate, 1 = red gate) joins that side in place of an
#         AI player, or leaves; empty spots are always AI (3v3). The first human starts a timed match after
#         start_delay (golden goal when level); when it ends a new one starts while anyone is still in. Every physics
#         frame (after the players have moved: process_physics_priority) the humans' host positions / speeds / look
#         and the moves their bodies started (SportMoves: dodge, slide) go into FutsalRules.step(); request_kick (shot /
#         chip / pass / lob aimed where the player looks) runs FutsalRules.kick() - a pass or lob that can't reach the
#         ball becomes a tackle; request_move runs a knock-on or a feint, request_stance the defending stance. The host
#         sends snapshots (ball, the six players, stamina, score, phase, clock) on the unreliable channel at snap_hz and
#         events (kicks, goals, whistles) on the reliable one; walking leave_m away, dying or leaving frees the spot.
#   Every peer: the ball (spinning as it rolls), the AI players' bodies (CharacterAnimator survivors, Mixamo soccer
#         clips when they're installed, one-shot on kicks / tackles / goals) and a team ring under all six, all
#         interpolated interp_delay behind; sounds. A client shows the ball it is dribbling at its own predicted feet
#         (the host's offset from its player, blended in and out over own_blend_s) and its own kick at once
#         (predict_kick: the ball flies locally for pred_s, then blends into the host's), so neither waits a round trip.
#         The local player in the match gets SportInput mode "futsal" and FutsalHud (score, clock, stamina, radar,
#         power, banners). plays() / sprint_ok() tell Player whether it is in a match and may sprint (stamina).
#         D-207: the AI bodies turn smoothly and lean into speed-ups and turns; instant replay - every peer near the
#         court records what it shows (ball + six players, record_hz) and after each goal plays the last seconds back
#         in slow motion from a camera high in the corner behind that goal ("REPLAY"), every player drawn by a body.
#         D-209: AI bodies backpedal / side-step / jog diagonally with the matching clips while facing the ball, stand
#         in a ready stance, get up after falls and slides; score + clock boards hang over both long sides.
# Depends on: FutsalRules, FutsalHud, SportInput, SportMoves, CharacterAnimator, AppearanceRules, Player (group
# "players": peer_id, net_name, camera, health, velocity, body, sport_moves), HUD (group "hud"), Sfx.
class_name FutsalMatch
extends Node3D

const CLIPS := {"shot": ["futsal_shot", 0.9], "shot_run": ["futsal_shot_run", 0.8], "pass": ["futsal_pass", 0.8],
	"lob": ["futsal_chip", 0.9], "header": ["futsal_header", 0.8], "volley": ["futsal_volley", 1.1],
	"tackle": ["futsal_tackle", 0.9], "fall": ["futsal_fall", 1.6], "receive": ["futsal_receive", 0.6],
	"celebrate": ["futsal_celebrate", 2.6], "stand": ["futsal_stand", 1.3], "kickup": ["futsal_kickup", 2.0]}
# D-198 Mixamo clips (the user's downloads); a missing one is skipped. D-209: after a fall / slide the body gets up
# (stand, queued in _then), and AI bodies pick a jog clip by how they move against where they face (LOCO).
const LOCO := {"f": "futsal_jog_f", "b": "futsal_jog_b", "l": "futsal_strafe_l", "r": "futsal_strafe_r",
	"fd": "futsal_jog_fd", "fd2": "futsal_jog_fd2", "bd": "futsal_jog_bd", "bd2": "futsal_jog_bd2", "idle": "futsal_idle"}

var t: Dictionary
var s: Dictionary          # host: the live state; clients: the last snapshot applied
var meta: Dictionary = {"peers": [0, 0, 0, 0, 0, 0], "names": ["", "", "", "", "", ""]}  # synced
var view: Dictionary = {"score": [0, 0], "phase": "wait", "timer": 0.0, "owner": -1, "winner": -1}

var _rng := RandomNumberGenerator.new()
var _snap_left := 0.0
var _start_left := -1.0
var _check := 0.0
var _last_pos: Dictionary = {}       # host: peer -> last position (for speed)
var _ball: MeshInstance3D
var _rings: Array[MeshInstance3D] = []
var _bots: Array = []                # slot -> {root Node3D, anim CharacterAnimator, body AnimatableBody3D}
var _buf: Array = []                 # clients: [time, ball_p, [p...], [face...]]
var _hud: FutsalHud
var _ball_prev := Vector3.INF
var _ring_speed := PackedFloat32Array([0, 0, 0, 0, 0, 0])
var _moves_seen: Dictionary = {}     # host: peer -> SportMoves.count already started in the rules
var _own_w := 0.0                    # clients: 0..1 how much the ball is drawn at our own predicted feet
var _pred: Dictionary = {}           # clients: our own kick flying locally {p, v, spin, t}
var _rec := PackedVector3Array()     # D-207 replay ring: per frame the ball + six players (x, z, face)
var _rec_head := 0                   # next frame to write
var _rec_count := 0
var _rec_acc := 0.0
var _replay: PackedVector3Array = PackedVector3Array()  # the clip being played (frames of 7)
var _replay_t := -1.0                # seconds into the clip (-1 = none)
var _replay_wait := -1.0             # seconds until a queued replay starts
var _replay_goal := 1.0              # +1 / -1: the end of the goal that was scored in
var _replay_cam: Camera3D
var _replay_label: Label
var _replay_hidden: Array = []       # remote players' bodies hidden while their stand-ins replay
var replays := 0                     # replays shown here (tests)
var _then: Dictionary = {}           # D-209 slot -> [seconds left, anim kind] queued after a one-shot (get up)
var _boards: Array[Label3D] = []     # D-209 score + clock boards over the long sides
var _board_text := ""
var _human_v: Dictionary = {}        # D-209 slot -> {last, v} of a remote player (court frame)

static var _ball_mesh: SphereMesh
static var _ball_mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("activities")  # D-202: Player.busy_activity() asks has_player
	process_physics_priority = 10  # D-206: after the players have moved this tick, so the ball keeps up with them
	t = FutsalRules.tuning()
	_rng.seed = hash(get_path())
	s = FutsalRules.new_state(t)
	add_to_group("futsal_matches")
	add_to_group("no_merge")
	_build()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)


# --- host ------------------------------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func request_use(index: int) -> void:
	var p := _sender()
	if p == null:
		return
	var peer := int(p.peer_id)
	var peers: Array = meta.peers
	var mine := peers.find(peer)
	if mine >= 0:
		_host_leave(peer)
		return
	var team := clampi(index, 0, 1)
	var n := int(t.match.team_size)
	for k in n:
		var slot := team * n + k
		if int(peers[slot]) == 0:
			peers[slot] = peer
			meta.names[slot] = _name(peer)
			var pl: Dictionary = s.players[slot]
			pl.peer = peer
			pl.name = meta.names[slot]
			_sync_meta.rpc(meta)
			_toast(peer, "You're on %s - %d minutes, golden goal if level. Left click shoot, right click pass, hold Q to lob. All futsal keys: Esc > Controls > Futsal. E at a gate to leave." % [
				str(t.match.team_names[team]), int(float(t.match.match_s) / 60.0)])
			if str(s.phase) == "wait" and _start_left < 0.0:
				_start_left = float(t.match.start_delay)
			return
	_toast(peer, "%s is full of players" % str(t.match.team_names[team]))


func _host_leave(peer: int) -> void:
	var peers: Array = meta.peers
	var slot := peers.find(peer)
	if slot < 0:
		return
	peers[slot] = 0
	meta.names[slot] = ""
	var pl: Dictionary = s.players[slot]
	pl.peer = 0
	pl.name = ""
	pl.target = pl.p
	if _humans() == 0:
		s.phase = "wait"
		_start_left = -1.0
	_sync_meta.rpc(meta)


@rpc("any_peer", "call_local", "reliable")
func request_kick(kind: String, charge: float, aim: Vector3) -> void:
	var p := _sender()
	if p == null or not is_finite(charge) or not aim.is_finite() or kind not in ["shot", "chip", "pass", "lob"]:
		return
	var slot := (meta.peers as Array).find(int(p.peer_id))
	if slot < 0:
		return
	_feed_humans(0.0)
	var local := (global_basis.inverse() * aim).normalized()
	if not FutsalRules.kick(s, t, slot, kind, charge, local, _rng) and kind in ["pass", "lob"]:
		FutsalRules.tackle(s, t, slot, _rng)
	_flush_events()


# D-206: "knock" (push the ball ahead along dir) or "feint" (fake shot) from the player's SportInput.
@rpc("any_peer", "call_local", "reliable")
func request_move(kind: String, dir: Vector3) -> void:
	var p := _sender()
	if p == null or not dir.is_finite():
		return
	var slot := (meta.peers as Array).find(int(p.peer_id))
	if slot < 0:
		return
	_feed_humans(0.0)
	var local := global_basis.inverse() * dir
	match kind:
		"knock":
			FutsalRules.knock(s, t, slot, Vector2(local.x, local.z))
		"feint":
			FutsalRules.feint(s, t, slot)
	_flush_events()


# D-206: the defending stance (right click held off the ball) - reaches further for loose balls and passes.
@rpc("any_peer", "call_local", "reliable")
func request_stance(on: bool) -> void:
	var p := _sender()
	if p == null:
		return
	var slot := (meta.peers as Array).find(int(p.peer_id))
	if slot >= 0:
		(s.players[slot] as Dictionary).stance = on


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	if _start_left >= 0.0:
		_start_left -= delta
		if _start_left < 0.0 and _humans() > 0:
			FutsalRules.start_match(s, t, _rng.randi_range(0, 1))
			_send_events([["start", -1]])
	_feed_humans(delta)
	FutsalRules.step(s, t, delta, _rng)
	if str(s.phase) == "wait" and _humans() > 0 and _start_left < 0.0:
		_start_left = float(t.match.start_delay)  # the last match ended: next one
	_flush_events()
	_snap_left -= delta
	if _snap_left <= 0.0:
		_snap_left = 1.0 / float(t.net.snap_hz)
		_snap.rpc(_pack())
	_check -= delta
	if _check <= 0.0:
		_check = 0.5
		for peer: int in (meta.peers as Array):
			if peer == 0:
				continue
			var pl := _player(peer)
			if pl == null or pl.health.is_dead() or pl.global_position.distance_to(global_position) > float(t.match.leave_m):
				_host_leave(peer)
				break


# Humans' host positions, speeds and look into the state (court frame).
func _feed_humans(delta: float) -> void:
	var inv := global_transform.affine_inverse()
	for i in (s.players as Array).size():
		var pl: Dictionary = s.players[i]
		var peer := int(pl.peer)
		if peer == 0:
			continue
		var node := _player(peer)
		if node == null:
			continue
		var lp: Vector3 = inv * node.global_position
		var lv: Vector3 = global_basis.inverse() * (node.velocity as Vector3)
		pl.p = Vector2(lp.x, lp.z)
		pl.v = Vector2(lv.x, lv.z)
		var fwd: Vector3 = global_basis.inverse() * -(node.camera.global_basis.z as Vector3)
		var f2 := Vector2(fwd.x, fwd.z)
		if f2.length() > 0.01:
			pl.face = f2.normalized()
		pl.sprint = (pl.v as Vector2).length() > 5.0
		var mv: SportMoves = node.sport_moves
		if int(_moves_seen.get(peer, 0)) != mv.count:  # the body started a dodge / slide: the rules start it too
			_moves_seen[peer] = mv.count
			var d3: Vector3 = global_basis.inverse() * mv.dir
			if mv.kind == "dodge":
				FutsalRules.dodge(s, t, i)
			elif mv.kind == "slide":
				FutsalRules.slide(s, t, i, Vector2(d3.x, d3.z))


func _flush_events() -> void:
	if not (s.events as Array).is_empty():
		_send_events(s.events)
		s.events = []


func _send_events(ev: Array) -> void:
	_events.rpc(ev, s.score, str(s.phase))


func _pack() -> Array:
	var pp := PackedVector3Array()
	for pl: Dictionary in s.players:
		var f: Vector2 = pl.face
		pp.append(Vector3((pl.p as Vector2).x, (pl.p as Vector2).y, atan2(f.x, f.y)))
	var st := PackedByteArray()
	for pl: Dictionary in s.players:  # stamina 0..127, +128 = tired
		st.append(int(clampf(float(pl.st), 0.0, 1.0) * 127.0) | (128 if bool(pl.tired) else 0))
	return [s.ball_p, s.ball_v, pp, s.score, str(s.phase), float(s.timer), int(s.owner), int(s.winner), st,
		float(s.clock), bool(s.golden)]


func _on_peer_connected(peer: int) -> void:
	if multiplayer.is_server():
		_sync_meta.rpc_id(peer, meta)


func _on_peer_disconnected(peer: int) -> void:
	if multiplayer.is_server():
		_host_leave(peer)


# --- every peer ------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _sync_meta(m: Dictionary) -> void:
	meta = m
	for p: Node in get_tree().get_nodes_in_group("players"):  # D-209 out of the match: their own walk / run again
		if not (meta.peers as Array).has(int(p.peer_id)) and "body" in p and p.body:
			(p.body as CharacterAnimator).loco_key = ""
	for i in _bots.size():
		var human := int((meta.peers as Array)[i]) != 0
		(_bots[i].root as Node3D).visible = not human
		(_bots[i].body as CollisionObject3D).collision_layer = 0 if human else 1


@rpc("authority", "call_local", "unreliable_ordered")
func _snap(d: Array) -> void:
	_buf.append([Time.get_ticks_msec() / 1000.0, d[0], d[2]])
	if _buf.size() > 10:
		_buf.pop_front()
	view = {"score": d[3], "phase": d[4], "timer": d[5], "owner": d[6], "winner": d[7], "ball_v": d[1], "st": d[8],
		"clock": d[9], "golden": d[10]}


@rpc("authority", "call_local", "reliable")
func _events(ev: Array, score: Array, phase: String) -> void:
	view.score = score
	view.phase = phase
	for e: Array in ev:
		var kind := str(e[0])
		var who := int(e[1])
		var at := _ball.global_position if _ball else global_position
		match kind:
			"shot", "lob", "chip", "volley":
				Sfx.play_at("futsal_kick", at)
				_anim(who, "shot_run" if kind == "shot" and _speed(who) > 3.0 else ("lob" if kind == "chip" else kind))
			"pass", "header":
				Sfx.play_at("futsal_pass", at)
				_anim(who, kind)
			"touch", "knock", "slide_won":
				Sfx.play_at("futsal_touch", at)
			"slide":
				_anim(who, "tackle")
				_then[who] = [float(t.moves.slide_s) + 0.25, "stand"]
			"golden":
				Sfx.play_at("futsal_whistle", global_position)
				if _hud:
					_hud.banner("GOLDEN GOAL", "next goal wins", [1.0, 0.85, 0.3])
			"control", "steal":
				Sfx.play_at("futsal_touch", at)
				if _speed(who) < 2.5:
					_anim(who, "receive")
			"tackle", "fall":
				_anim(who, kind)
				if kind == "fall":
					_then[who] = [1.45, "stand"]
			"post":
				Sfx.play_at("futsal_post", at)
			"whistle", "start":
				Sfx.play_at("futsal_whistle", global_position)
			"goal":
				Sfx.play_at("futsal_net", at)
				Sfx.play_at("futsal_whistle", global_position)
				_anim(who, "celebrate")
				_queue_replay(int(e[2]))
				if _hud:
					var team := int(e[2])
					var nm := str((meta.names as Array)[who]) if who >= 0 and who < 6 and str((meta.names as Array)[who]) != "" else ""
					_hud.banner("GOAL!  %s" % str(t.match.team_names[team]), nm, t.match.team_colors[team])
			"win":
				if _hud:
					var tw := int(e[2])
					_hud.banner("%s WIN  %d - %d" % [str(t.match.team_names[tw]), int(score[0]), int(score[1])],
						"golden goal" if bool(view.get("golden", false)) else "full time", t.match.team_colors[tw])


# How fast the player in `slot` is moving (m/s), from their ring's last two frames.
func _speed(slot: int) -> float:
	return float(_ring_speed[slot]) if slot >= 0 and slot < _ring_speed.size() else 0.0


func _anim(slot: int, kind: String) -> void:
	if slot < 0 or slot >= 6 or not CLIPS.has(kind):
		return
	var clip: Array = CLIPS[kind]
	var anim: CharacterAnimator = null
	var peer := int((meta.peers as Array)[slot])
	if peer == 0:
		anim = _bots[slot].anim
	else:
		var p := _player(peer)
		if p and not p.is_local:
			anim = p.body
	if anim and anim.clip_length(str(clip[0])) > 0.0:
		anim.one_shot(str(clip[0]), float(clip[1]))


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var ball_p: Vector3
	var pp: PackedVector3Array
	if multiplayer.is_server():
		ball_p = s.ball_p
		var pk := _pack()
		pp = pk[2]
		view = {"score": s.score, "phase": str(s.phase), "timer": float(s.timer), "owner": int(s.owner), "winner": int(s.winner),
			"ball_v": s.ball_v, "st": pk[8], "clock": float(s.clock), "golden": bool(s.golden)}
	elif _buf.size() > 0:
		var rt := now - float(t.net.interp_delay)
		var a: Array = _buf[0]
		var b: Array = _buf[_buf.size() - 1]
		for k in range(_buf.size() - 1):
			if float(_buf[k][0]) <= rt and float(_buf[k + 1][0]) >= rt:
				a = _buf[k]
				b = _buf[k + 1]
				break
		var span := maxf(float(b[0]) - float(a[0]), 0.001)
		var w := clampf((rt - float(a[0])) / span, 0.0, 1.0)
		ball_p = (a[1] as Vector3).lerp(b[1], w)
		pp = PackedVector3Array()
		var pa: PackedVector3Array = a[2]
		var pb: PackedVector3Array = b[2]
		for i in pa.size():
			var q := pa[i].lerp(pb[i], w)
			q.z = lerp_angle(pa[i].z, pb[i].z, w)
			pp.append(q)
		ball_p = _client_ball(ball_p, pp, delta)
	else:
		return
	_record(ball_p, pp, delta)
	for slot: int in _then.keys():  # D-209 queued follow-up clips (getting up)
		var q: Array = _then[slot]
		q[0] = float(q[0]) - delta
		if float(q[0]) <= 0.0:
			_then.erase(slot)
			_anim(slot, str(q[1]))
	_update_boards()
	if _replay_wait >= 0.0:
		_replay_wait -= delta
		if _replay_wait < 0.0:
			_start_replay()
	if _replay_t >= 0.0:
		var frame := _replay_frame(delta)
		ball_p = frame[0]
		pp = frame[1]
		_show_ball(ball_p)
		_show_players(pp, delta * float(t.replay.speed), true)
		_replay_camera(ball_p, delta)
	else:
		_show_ball(ball_p)
		_show_players(pp, delta)
	_local(delta)


# --- D-207 instant replay --------------------------------------------------------------------------------

func _record(ball_p: Vector3, pp: PackedVector3Array, delta: float) -> void:
	var r: Dictionary = t.replay
	var frames := int((float(r.before_s) + float(r.delay_s) + 0.5) * float(r.record_hz))
	if _rec.size() != frames * 7:
		_rec.resize(frames * 7)
		_rec_head = 0
		_rec_count = 0
	_rec_acc += delta
	var step := 1.0 / float(r.record_hz)
	if _rec_acc < step or pp.size() < 6:
		return
	_rec_acc = fmod(_rec_acc, step)
	var o := _rec_head * 7
	_rec[o] = ball_p
	for i in 6:
		_rec[o + 1 + i] = pp[i]
	_rec_head = (_rec_head + 1) % frames
	_rec_count = mini(_rec_count + 1, frames)


# A goal: replay it delay_s from now, if this peer is near the court.
func _queue_replay(team: int) -> void:
	var me := _local_player()
	if me == null or me.global_position.distance_to(global_position) > float(t.replay.view_m):
		return
	_replay_goal = FutsalRules.attack(team)
	_replay_wait = float(t.replay.delay_s)


func _start_replay() -> void:
	var r: Dictionary = t.replay
	var frames := _rec.size() / 7
	var want := mini(int((float(r.before_s) + float(r.after_s)) * float(r.record_hz)), _rec_count)
	var back := int(maxf(float(r.delay_s) - float(r.after_s), 0.0) * float(r.record_hz))  # frames after the clip's end
	want = mini(want, _rec_count - back)
	if want < 4:
		return
	_replay.resize(want * 7)
	var first := (_rec_head - back - want + frames * 2) % frames
	for k in want:
		var src := ((first + k) % frames) * 7
		for j in 7:
			_replay[k * 7 + j] = _rec[src + j]
	_replay_t = 0.0
	replays += 1
	if _replay_cam == null:
		_replay_cam = Camera3D.new()
		_replay_cam.fov = 60.0
		add_child(_replay_cam)
	var b0: Vector3 = _replay[(want - 1) * 7]
	var hw := float(t.court.width) * 0.5
	var hl := float(t.court.length) * 0.5
	var side := -1.0 if b0.x > 0.0 else 1.0  # the far corner from where it went in
	_replay_cam.position = Vector3(side * (hw - 0.8), float(r.cam_h), _replay_goal * (hl - 0.6))
	_replay_cam.look_at(global_transform * b0)
	_replay_cam.make_current()
	for i in 6:  # everyone is drawn by a body in the replay (the stand-in for a human), the real remote bodies hide
		(_bots[i].root as Node3D).visible = true
		var peer := int((meta.peers as Array)[i])
		var p := _player(peer) if peer != 0 else null
		if p and not p.is_local and p.body:
			(p.body as Node3D).visible = false
			_replay_hidden.append(p.body)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and _replay_label == null:
		_replay_label = Label.new()
		_replay_label.text = "REPLAY"
		_replay_label.add_theme_font_size_override("font_size", 22)
		_replay_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.25))
		_replay_label.add_theme_constant_override("outline_size", 6)
		_replay_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		_replay_label.position = Vector2(24, 176)  # under the minimap
		hud.add_child(_replay_label)


# The clip at the play head (lerped between recorded frames); ends the replay after the last frame.
func _replay_frame(delta: float) -> Array:
	var r: Dictionary = t.replay
	var n := _replay.size() / 7
	var f := _replay_t * float(r.record_hz)
	var k := mini(int(f), n - 2)
	var w := clampf(f - k, 0.0, 1.0)
	var pp := PackedVector3Array()
	pp.resize(6)
	for i in 6:
		var a := _replay[k * 7 + 1 + i]
		var b := _replay[(k + 1) * 7 + 1 + i]
		var q := a.lerp(b, w)
		q.z = lerp_angle(a.z, b.z, w)
		pp[i] = q
	var ball := _replay[k * 7].lerp(_replay[(k + 1) * 7], w)
	_replay_t += delta * float(r.speed)
	if f >= n - 1:
		_end_replay()
	return [ball, pp]


func _replay_camera(ball_p: Vector3, delta: float) -> void:
	if _replay_cam == null or _replay_t < 0.0:
		return
	var want := _replay_cam.global_transform.looking_at(global_transform * ball_p, Vector3.UP)
	_replay_cam.global_basis = _replay_cam.global_basis.slerp(want.basis, clampf(delta * 6.0, 0.0, 1.0)).orthonormalized()


func _end_replay() -> void:
	_replay_t = -1.0
	for b: Node3D in _replay_hidden:
		if is_instance_valid(b):
			b.visible = true
	_replay_hidden.clear()
	for i in 6:
		(_bots[i].root as Node3D).visible = int((meta.peers as Array)[i]) == 0
	var me := _local_player()
	if me:
		(me.camera as Camera3D).make_current()
	if _replay_label:
		_replay_label.queue_free()
		_replay_label = null


# D-206 clients: the ball we're dribbling is drawn at our own predicted feet (the host's ball-to-us offset), our own
# kick flies locally first (predict_kick) and blends into the host's ball over pred_s.
func _client_ball(ball_p: Vector3, pp: PackedVector3Array, delta: float) -> Vector3:
	var me_slot := (meta.peers as Array).find(multiplayer.get_unique_id())
	var own := me_slot >= 0 and me_slot < pp.size() and int(view.get("owner", -1)) == me_slot and _pred.is_empty()
	_own_w = move_toward(_own_w, 1.0 if own else 0.0, delta / float(t.net.own_blend_s))
	var me := _local_player()
	if _own_w > 0.0 and me and me_slot >= 0 and me_slot < pp.size():
		var mine: Vector3 = global_transform.affine_inverse() * me.global_position
		var off := ball_p - Vector3(pp[me_slot].x, 0.0, pp[me_slot].y)
		ball_p = ball_p.lerp(Vector3(mine.x, 0.0, mine.z) + off, _own_w)
	if not _pred.is_empty():
		_pred.t = float(_pred.t) + delta
		FutsalRules.fly_ball(_pred, t, delta)
		var k := clampf(float(_pred.t) / float(t.net.pred_s), 0.0, 1.0)
		ball_p = (_pred.ball_p as Vector3).lerp(ball_p, k * k)
		if k >= 1.0:
			_pred = {}
	return ball_p


# D-206 clients: show our own kick at once (no error; the host's real kick takes over within pred_s).
func predict_kick(kind: String, charge: float, aim: Vector3) -> void:
	if multiplayer.is_server() or _ball == null:
		return
	var me := _local_player()
	if me == null:
		return
	var mine: Vector3 = global_transform.affine_inverse() * me.global_position
	var b := _ball.position
	if Vector2(b.x - mine.x, b.z - mine.z).length() > float(t.control.reach):
		return
	var k := FutsalRules.air_kind(t, kind, b.y)
	if k == "":
		return
	var la := (global_basis.inverse() * aim).normalized()
	_pred = {"ball_p": Vector3(b.x, maxf(b.y, float(t.ball.radius) + 0.01), b.z), "spin": 0.0, "t": 0.0, "events": [],
		"ball_v": FutsalRules.kick_velocity(t, k, charge, la, Vector2(la.x, la.z))}
	_own_w = 0.0


# Is the local player close enough to play the ball (SportInput: right click passes, otherwise defends)?
func near_ball(player: Node) -> bool:
	if _ball == null:
		return false
	var mine: Vector3 = global_transform.affine_inverse() * player.global_position
	return Vector2(_ball.position.x - mine.x, _ball.position.z - mine.z).length() < float(t.control.reach) + 0.4


func _show_ball(p: Vector3) -> void:
	if _ball_prev != Vector3.INF:
		var d := p - _ball_prev
		var dist := Vector2(d.x, d.z).length()
		if dist > 0.0001 and dist < 3.0:
			var axis := Vector3(d.z, 0.0, -d.x).normalized()
			_ball.basis = (Basis(axis, dist / float(t.ball.radius)) * _ball.basis).orthonormalized()
	_ball_prev = p
	_ball.position = p


func _show_players(pp: PackedVector3Array, delta: float, replay := false) -> void:
	for i in mini(pp.size(), 6):
		var peer := 0 if replay else int((meta.peers as Array)[i])
		var at := Vector3(pp[i].x, 0.0, pp[i].y)
		if peer != 0:
			var p := _player(peer)
			if p:
				at = global_transform.affine_inverse() * p.global_position
				at.y = 0.0
				if not p.is_local and p.body and delta > 0.0:  # D-209 a remote player's body side-steps / backpedals too
					var hv: Dictionary = _human_v.get(i, {"last": at, "v": Vector3.ZERO})
					hv.v = (hv.v as Vector3).lerp((at - (hv.last as Vector3)) / delta, clampf(delta * 10.0, 0.0, 1.0))
					hv.last = at
					_human_v[i] = hv
					_pick_loco({"anim": p.body, "v": global_basis * (hv.v as Vector3), "yaw": p.global_rotation.y})
		else:
			var bot: Dictionary = _bots[i]
			var root: Node3D = bot.root
			var yaw := pp[i].z + PI  # models face -Z; face angle is atan2(x, z) of +Z-forward
			if delta > 0.0:  # D-207: turn smoothly, lean into speed-ups / slow-downs and turns
				var v := (at - root.position) / delta
				var vs: Vector3 = bot.get("v", Vector3.ZERO)
				var acc := (v - vs) / delta
				vs = vs.lerp(v, clampf(delta * 10.0, 0.0, 1.0))
				bot.v = vs
				var local_acc := Basis(Vector3.UP, root.rotation.y).inverse() * acc
				var lean: Vector2 = bot.get("lean", Vector2.ZERO)
				var want := Vector2(clampf(local_acc.z * 0.012, -0.12, 0.12), clampf(-local_acc.x * 0.015, -0.14, 0.14))
				if vs.length() > 9.0 or root.position.distance_to(at) > 2.0:  # a teleport (kick-off reset): no lean
					want = Vector2.ZERO
				lean = lean.lerp(want, clampf(delta * 6.0, 0.0, 1.0))
				bot.lean = lean
				root.rotation = Vector3(lean.x, lerp_angle(root.rotation.y, yaw, clampf(delta * 12.0, 0.0, 1.0)), lean.y)
			else:
				root.rotation = Vector3(0.0, yaw, 0.0)
			root.position = at
			(bot.body as AnimatableBody3D).position = at + Vector3.UP * 0.9
			_pick_loco(bot)
			(bot.anim as CharacterAnimator).update(delta, false, false, 100.0)
		if delta > 0.0:
			_ring_speed[i] = lerpf(_ring_speed[i], Vector2(at.x - _rings[i].position.x, at.z - _rings[i].position.z).length() / delta, 0.3)
		_rings[i].position = at + Vector3.UP * 0.02


# D-209: the jog clip for how this AI body moves against where it faces - forward (the animator's own walk / jog /
# sprint), backpedal, side-steps, diagonals; the ready stance standing. Missing clips fall back to the animator.
func _pick_loco(bot: Dictionary) -> void:
	var anim: CharacterAnimator = bot.anim
	var v: Vector3 = bot.get("v", Vector3.ZERO)
	var yaw: float = bot.yaw if bot.has("yaw") else (bot.root as Node3D).rotation.y
	var sp := Vector2(v.x, v.z).length()
	var key := ""
	var rate := 1.0
	if sp < 0.35:
		key = LOCO.idle
	else:
		var lv := Basis(Vector3.UP, yaw).inverse() * v  # the model faces -Z
		var ang := rad_to_deg(atan2(lv.x, -lv.z))  # 0 = forward, +90 = to its right
		var a := absf(ang)
		var right := ang > 0.0
		if a < 30.0 or sp > 5.0:
			key = ""  # forward / sprinting: walk, jog or sprint by speed
		elif a < 62.0:
			key = LOCO.fd if right else LOCO.fd2
		elif a < 118.0:
			key = LOCO.r if right else LOCO.l
		elif a < 152.0:
			key = LOCO.bd if right else LOCO.bd2
		else:
			key = LOCO.b
		rate = clampf(sp / float(t.ai.anim_jog_ref), 0.6, 1.5)
	if key != "" and anim.clip_length(key) <= 0.0:
		key = ""
	anim.loco_key = key
	anim.loco_speed = rate


# D-209 a score + clock board over each long side, facing the court (rebuilt only when the text changes).
func _update_boards() -> void:
	if _boards.is_empty():
		var hw := float(t.court.width) * 0.5
		for side: float in [-1.0, 1.0]:
			var l := Label3D.new()
			l.font_size = 96
			l.pixel_size = 0.006
			l.outline_size = 18
			l.modulate = Color(1.0, 0.95, 0.75)
			l.position = Vector3(side * (hw + 0.2), 3.4, 0.0)
			l.rotation.y = -side * PI * 0.5  # faces the court
			l.visibility_range_end = 70.0
			add_child(l)
			_boards.append(l)
	var sc: Array = view.get("score", [0, 0])
	var clock := maxf(0.0, float(view.get("clock", 0.0)))
	var names: Array = t.match.team_names
	var c := "GOLDEN GOAL" if bool(view.get("golden", false)) else "%d:%02d" % [floori(clock / 60.0), int(clock) % 60]
	var text := "%s %d - %d %s\n%s" % [names[0], int(sc[0]), int(sc[1]), names[1], c]
	if str(view.get("phase", "")) == "wait" and _humans() == 0:
		text = "DOWNTOWN FUTSAL\nE at a gate to play"
	if text != _board_text:
		_board_text = text
		for l: Label3D in _boards:
			l.text = text


# The local player: SportInput mode and the HUD.
func _local(delta: float) -> void:
	var me := _local_player()
	if me == null:
		return
	var slot := (meta.peers as Array).find(multiplayer.get_unique_id())
	var sport: Node = me.sport
	if slot >= 0 and sport.mode != "futsal":
		sport.enter("futsal", self)
		if _hud == null:
			_hud = FutsalHud.new()
			_hud.setup(t)
			var hud := get_tree().get_first_node_in_group("hud")
			if hud:
				hud.add_child(_hud)
	elif slot < 0 and sport.game == self:
		sport.leave(self)
	if slot < 0:
		if _hud:
			_hud.queue_free()
			_hud = null
		return
	if _hud:
		var pp := PackedVector2Array()
		for r: MeshInstance3D in _rings:
			pp.append(Vector2(r.position.x, r.position.z))
		_hud.show_state(view, slot, pp, Vector2(_ball.position.x, _ball.position.z), float(sport.charge),
			bool(sport.charging), str(sport.get("futsal_kind")) if "futsal_kind" in sport else "shot", delta)


# --- helpers ---------------------------------------------------------------------------------------

func _humans() -> int:
	var n := 0
	for p: int in (meta.peers as Array):
		if p != 0:
			n += 1
	return n


func in_match(peer: int) -> bool:
	return (meta.peers as Array).has(peer)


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


func _local_player() -> Node:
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
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		hud.show_toast(text, 4.0)


# --- building ----------------------------------------------------------------------------------------

func _build() -> void:
	if _ball_mesh == null:
		_ball_mesh = SphereMesh.new()
		_ball_mesh.radius = float(t.ball.radius)
		_ball_mesh.height = float(t.ball.radius) * 2.0
		_ball_mesh.radial_segments = 16
		_ball_mesh.rings = 10
		_ball_mat = StandardMaterial3D.new()
		_ball_mat.albedo_texture = _ball_texture()
		_ball_mat.roughness = 0.45
	_ball = MeshInstance3D.new()
	_ball.name = "Ball"
	_ball.mesh = _ball_mesh
	_ball.material_override = _ball_mat
	_ball.visibility_range_end = 120.0
	add_child(_ball)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.42
	ring.outer_radius = 0.5
	ring.rings = 20
	ring.ring_segments = 4
	var n := int(t.match.team_size)
	for i in 2 * n:
		var team := i / n
		var c: Array = t.match.team_colors[team]
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(c[0], c[1], c[2])
		m.emission_enabled = true
		m.emission = Color(c[0], c[1], c[2]) * 0.6
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var r := MeshInstance3D.new()
		r.mesh = ring
		r.material_override = m
		r.scale = Vector3(1.0, 0.08, 1.0)
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.visibility_range_end = 70.0
		add_child(r)
		_rings.append(r)
		# the AI player in this slot
		var root := Node3D.new()
		root.name = "Bot_%d" % i
		add_child(root)
		var anim := CharacterAnimator.new()
		anim.name = "Body"
		root.add_child(anim)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(str(get_path()) + str(i))
		var look := AppearanceRules.random_look(rng)
		look.hat = ""
		look.extra = ""
		look = AppearanceRules.sanitize(look)
		anim.set_model(AppearanceRules.model_of(look), false, AppearanceRules.dress(look))
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = float(t.ai.body_r)
		cap.height = 1.8
		cs.shape = cap
		body.add_child(cs)
		add_child(body)
		_bots.append({"root": root, "anim": anim, "body": body})
	_gates()
	_show_players(_pack()[2], 0.0)
	_show_ball(s.ball_p)


# The two gate spots in the side boards (blue gate on -x, red on +x): E there joins that side / leaves.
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
		body.set_meta("display_name", "Join %s for futsal, 3v3, %d minutes (E again to leave)" % [
			str(t.match.team_names[team]), int(float(t.match.match_s) / 60.0)])
		add_child(body)


# A futsal ball's look: white with dark pentagon-ish patches (equirectangular, so it reads as it spins).
static func _ball_texture() -> ImageTexture:
	var img := Image.create(128, 64, false, Image.FORMAT_RGB8)
	img.fill(Color(0.95, 0.95, 0.93))
	var spots := [Vector2(0.0, 0.5), Vector2(0.25, 0.25), Vector2(0.5, 0.5), Vector2(0.75, 0.25), Vector2(0.25, 0.75),
		Vector2(0.75, 0.75), Vector2(0.5, 0.05), Vector2(0.5, 0.95), Vector2(1.0, 0.5)]
	for y in 64:
		for x in 128:
			var u := x / 128.0
			var v := y / 64.0
			for sp: Vector2 in spots:
				var du := absf(u - sp.x)
				du = minf(du, 1.0 - du) * 2.0 * sin(PI * v)
				if Vector2(du, v - sp.y).length() < 0.085:
					img.set_pixel(x, y, Color(0.08, 0.1, 0.32) if sp.y < 0.5 else Color(0.85, 0.65, 0.1))
	return ImageTexture.create_from_image(img)


# D-202: is this peer playing here (no weapons meanwhile)?
func has_player(peer: int) -> bool:
	return (meta.get("peers", []) as Array).has(peer)


# D-206 (Player._simulate, host and owning client): is this player in a futsal match / may they sprint (stamina)?
static func plays(player: Node) -> bool:
	return _match_of(player) != null


static func sprint_ok(player: Node) -> bool:
	var m := _match_of(player)
	return m == null or m._sprint_ok(int(player.peer_id))


static func _match_of(player: Node) -> FutsalMatch:
	if not player.is_inside_tree():
		return null
	for m: Node in player.get_tree().get_nodes_in_group("futsal_matches"):
		if (m as FutsalMatch).has_player(int(player.peer_id)):
			return m
	return null


func _sprint_ok(peer: int) -> bool:
	var slot := (meta.peers as Array).find(peer)
	if slot < 0:
		return true
	if multiplayer.is_server():
		return not bool((s.players[slot] as Dictionary).tired)
	var st: PackedByteArray = view.get("st", PackedByteArray())
	return st.size() <= slot or (int(st[slot]) & 128) == 0
