# CrowdPerson - D-216 one background person of the casino or the club: a body doing something (sitting at a table, leaning on a
# bar, dancing, cheering) - looks only, the same on every peer from its seed, no gameplay state.
# The owner calls tick() every frame; the person works out itself how often it is worth posing (data/crowd/activities.json "cost").
# What each activity is made of (clip, hands, fidgets, held things) is data there; no two people keep time with each other:
# clip start, speed, rests, fidgets and reaction times come from the seed. Origin: the floor under the hips, facing -Z.
# D-216 they notice you: a glance (staff nod) when you come within a few metres, walkers step round you or wait. They live: rests
# change every 20-60 s, chatting ones take turns, neighbours lean over; one with `stops` gets up now and then, walks
# to the next seat or place and settles there. say() = talks with the hands (CrowdChatter).
# Depends on: CharacterAnimator, CrowdClips, CrowdBody, CrowdMoves, CrowdProps.
class_name CrowdPerson
extends Node3D

# sit, sit_talk, sit_bar, sit_play (at a gaming table), sit_slot, stand, watch, talk, lean, drink, clap, cheer, groan,
# dance (in a crowd), sway (a drink in hand), dj, deal, count (cage), tend (bar), serve (tray), guard, walk (along route)
var activity := "stand"
var look := ""          # model id in data/art/character_models.json
var seed_v := 0
var route: PackedVector3Array = []  # points in the parent's space for "walk" / "serve", back and forth, or round if it ends where it starts
var anim: CharacterAnimator
# Where it sits or stands at (set before or after set_activity)
var seat_h := 0.48      # m, top of the seat
var table_h := 0.9      # m, top of the table / bar in front (felt, counter)
var table_ahead := 0.45 # m from the origin to the table's near edge
var foot_h := 0.0       # m, what the feet rest on (the ring of a bar stool)
var gaze := Vector3.INF # global point it mostly looks at (INF = straight ahead)
var point := Vector3.ZERO  # global: where a deal / push / button / spin goes
var from := Vector3.ZERO   # global: where a deal / push starts (shoe, own stack)
var talk_of := 2        # people in this conversation (same talk_seed), whose turn it is goes round
var talk_slot := 0
var talk_seed := 0
var chat := false       # any activity: talks with its neighbours in turns (talk_of ...)
var kind := ""          # who this is for CrowdChatter ("dealer", "bar" ...), speaker: the name in the caption
var speaker := ""
var staff := false      # nods when you pass
var stops: Array = []   # places to go round: {pos, yaw, act, via [points], out (Vector3 beside the seat), seat_h ...}, parent space
var stop_i := 0
var beat_s := 0.5       # seconds a beat lasts now (worked out from tick's beat; may be set)
var energy := 1.0       # dancing: 0.4 breakdown .. 1.3 drop
var still := false      # no fidgets, no glances: only what react() asks for (a player's own body at a table)
var ready_now := false  # body and clips are there (invisible until then)

var _body: CrowdBody
var _rng := RandomNumberGenerator.new()
var _d: Dictionary = {}
var _acc := 0.0
var _rate := 0.0
var _shown_t := 0.0
var _rest: Array = [null, null]   # CrowdMoves.Track (one key) for right, left; null = the clip's hand
var _move: CrowdMoves.Move = null
var _move_t := 0.0
var _move_rate := 1.0
var _move_left := 0.0   # s a looped move goes on
var _next: CrowdMoves.Move = null
var _next_in := 0.0
var _next_s := 0.0
var _own := false       # the move belongs to the activity (clap, cheer as an activity)
var _fidget := 5.0
var _talking := false
var _quiet_rest: Array = [null, null]
var _watch := Vector3.INF
var _watch_s := 0.0
var _glance := 0.0
var _glance_wait := 3.0
var _scan := 0.0
var _hold_r: MeshInstance3D
var _hold_l: MeshInstance3D
var _held := ["", ""]
# dancing
var _style: Dictionary = {}
var _arms: Array = []
var _count := 0.0       # beats so far
var _last_beat := -1.0
var _off := 0.0
var _half := false
var _heavy := 1.0
var _seen := false      # you were near already
var _notice_in := -1.0
var _bend := 0.0        # how it holds its back (rad), from the seed
var _settle := 30.0     # s until it sits / stands differently
# between two stops
var _trip := ""         # "", up, go, down
var _trip_t := 0.0
var _trip_from := Vector3.ZERO
var _stay := 40.0
var _aside := ""        # what it did before it gave its seat away
var _home := Vector3.ZERO
var _beside := Vector3.ZERO
# walking
var _leg := 0
var _way := 1
var _wait := 0.0
var _pace := 1.2


# extra: what CharacterAnimator.set_model takes (dressed MakeHuman player bodies).
func setup(look_id: String, act: String, rng_seed: int, extra := {}) -> void:
	look = look_id
	seed_v = rng_seed
	_rng.seed = rng_seed
	anim = CharacterAnimator.new()
	add_child(anim)
	anim.set_model(look_id, false, extra)
	anim._half_m = 1000.0  # how often is decided here
	anim._far_m = 1000.0
	anim.idle_rate = _rng.randf_range(0.8, 1.1)
	_body = CrowdBody.new()
	_body.setup(anim)
	for i in _body.feet.size():
		_body.feet[i] = Vector3.ZERO
	var far := float(CrowdClips.data().cost.range_m)
	for g: Node in anim.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).visibility_range_end = far
	_off = _rng.randf_range(-0.07, 0.07)
	_heavy = _rng.randf_range(0.75, 1.25)
	_half = _rng.randf() < 0.2
	_pace = _rng.randf_range(0.95, 1.25)
	_glance_wait = _rng.randf_range(4.0, 14.0)
	_settle = _rng.randf_range(12.0, 60.0)
	_bend = deg_to_rad(_rng.randf_range(-3.0, 6.0))
	_stay = _rng.randf_range(20.0, 60.0)
	_acc = _rng.randf_range(0.0, 0.1)
	anim.visible = false
	set_activity(act)


func set_activity(act: String) -> void:
	var all: Dictionary = CrowdClips.data().activities
	activity = act if all.has(act) else "stand"
	_d = all[activity]
	if anim == null:
		return
	if (activity == "walk" or activity == "serve") and not route.is_empty():
		_wait = _rng.randf_range(0.0, 2.0)
	var rests: Array = _d.get("rest", [null])
	var pick := _rng.randi() % rests.size()
	_rest = _hands(rests[pick])
	var quiet: Array = _d.get("quiet_rest", [])
	_quiet_rest = _rest if quiet.is_empty() else _hands(quiet[_rng.randi() % quiet.size()])
	_body.lean = 0.0
	_body.seat_h = seat_h if bool(_d.get("seat", false)) else -1.0
	_body.sit_k = 1.0
	_new_feet()
	anim.plant_feet = _body.seat_h < 0.0 and not bool(_d.get("dance", false))
	if _body.seat_h < 0.0:
		_body.hip_shift = Vector3.ZERO
		anim.position = Vector3.ZERO
	_style = {}
	_arms = []
	if bool(_d.get("dance", false)):
		var styles: Array = CrowdClips.data().dance.styles
		_style = styles[_rng.randi() % styles.size()]
		if activity != "dance":  # a drink in the hand, a desk in front: the body only
			var own := styles.filter(func(s: Dictionary) -> bool: return bool(s.get("groove", false)))
			_style = own[_rng.randi() % own.size()]
		elif _style.has("arms"):
			_arms = _arm_tracks(str(_style.arms))
	_move = null
	_next = null
	_own = false
	if _d.has("loop_move"):
		_own = true
		_start(CrowdMoves.move(str(_d.loop_move)), 1e9)
	_fidget = _next_fidget() * _rng.randf_range(0.2, 1.0)
	_carry(0, _pick_prop(pick))
	_carry(1, str(_d.get("prop_left", "")))
	_clips()


func _new_feet() -> void:
	var feet: Array = CrowdClips.data().feet
	var f: Array = feet[_rng.randi() % feet.size()]
	for i in 2:
		_body.feet[i] = Vector3(f[i][0], f[i][1], f[i][2])


# Talks for so long: hands, nods, eyes on `to` (a global point; INF = where it looked).
func say(seconds: float, to := Vector3.INF) -> void:
	if to != Vector3.INF:
		watch(to, seconds)
	_next = CrowdMoves.move("speak")
	_next_in = 0.0
	_next_s = seconds


func eyes() -> Vector3:
	return global_transform * (_body.bone_at(_body._head) + Vector3(0, 0.08, 0)) if _body and _body.ok else global_position + Vector3.UP * 1.5


# A short reaction on top of the activity: clap, cheer, fist_pump, groan, shrug, laugh, agree, sip, deal, push, sweep, spin,
# lever, button, toss (money), point_at, hands_up ... any of "moves". seconds: how long a clapping / cheering one goes on.
# Everybody starts a moment apart; the hands' work at a table (deal, push, spin, button) starts at once.
func react(kind: String, seconds := 2.0) -> void:
	var m := CrowdMoves.move("laugh" if kind == "point" else kind)
	if m == null:
		return
	var now := kind in ["deal", "push", "sweep", "spin", "button", "lever"]
	_next = m
	_next_in = 0.0 if now else _rng.randf_range(0.02, 0.55)
	_next_s = seconds * (1.0 if now else _rng.randf_range(0.75, 1.2))


# Looks at a global point for a while (the ball, the winner).
func watch(at: Vector3, seconds := 2.0) -> void:
	_watch = at
	_watch_s = seconds


# The palm (global): where a card or chip it holds is now. side 0 right, 1 left.
func palm(side := 0) -> Vector3:
	return global_transform * ((_body.right if side == 0 else _body.left) as CrowdBody.Hand).palm_now


# me_d: metres to the local camera; the person decides how often it is worth animating. beat: seconds to the next beat (club).
func tick(delta: float, _me_d: float, beat := -1.0) -> void:
	if not ready_now:
		return
	_music(delta, beat)
	if _trip.begins_with("aside"):
		_step_aside(delta)
	elif not stops.is_empty():
		_go_round(delta, _me_d)
	elif activity == "walk" or activity == "serve":
		_walk(delta, _me_d)
	_acc += delta
	_rate -= delta
	if _rate <= 0.0:
		_rate = 0.25
		_shown_t = 1.0 / _hz(_me_d)
	if _acc < _shown_t:
		return
	var step := minf(_acc, 0.5)
	_acc = 0.0
	_think(step, _me_d)
	_pose(step, _me_d)


func _hz(d: float) -> float:
	var c: Dictionary = CrowdClips.data().cost
	var cam := get_viewport().get_camera_3d()
	if cam and d > 2.5 and not cam.is_position_in_frustum(global_position + Vector3(0, 1.6, 0)) and not cam.is_position_in_frustum(global_position + Vector3(0, 0.6, 0)):
		return float(c.hidden_hz)
	for r: Array in c.rates:
		if d < float(r[0]):
			return float(r[1])
	return 5.0


# --- what it is up to ------------------------------------------------------------------------------------------------

func _think(step: float, me_d: float) -> void:
	if _next:
		_next_in -= step
		if _next_in <= 0.0:
			var m := _next
			_next = null
			_start(m, _next_s)
	if _move:
		_move_t += step * _move_rate / _move.seconds
		_move_left -= step
		if _move.loop:
			_move_t = fposmod(_move_t, 1.0)
			if _move_left <= 0.0:
				_move = null
		elif _move_t >= 1.0:
			_move = null
		if _move == null and _own:
			_start(CrowdMoves.move(str(_d.loop_move)), 1e9)
	elif _next == null and not still and _d.has("fidgets"):
		_fidget -= step
		if _fidget <= 0.0:
			_fidget = _next_fidget()
			var list: Array = _d.fidgets
			var id := str(list[_rng.randi() % list.size()])
			if id == "aside":
				var by := _neighbour()
				if by:
					var over := global_transform.affine_inverse() * by.global_position
					_start(CrowdMoves.move("aside_l" if over.x < 0.0 else "aside_r"), 3.0)
					watch(by.eyes(), 3.2)
					by.watch(eyes(), 3.0)
					by.react(["laugh", "agree", "laugh", "shrug"][_rng.randi() % 4])
			elif id != "sip" or _held[0] != "":
				_start(CrowdMoves.move(id), _rng.randf_range(1.6, 4.0))
	if activity == "talk" or activity == "sit_talk" or chat:
		var turn := int(floor((Time.get_ticks_msec() * 0.001 + float(talk_seed % 97)) / (4.5 + float(talk_seed % 5) * 0.7)))
		var mine := posmod(turn, maxi(talk_of, 1)) == talk_slot
		if mine != _talking:
			_talking = mine
			if activity == "talk" or activity == "sit_talk":
				_play_clip()
			elif mine and _move == null:
				_start(CrowdMoves.move("speak"), _rng.randf_range(2.0, 4.5))
			elif _move == null:
				_start(CrowdMoves.move(["agree", "laugh", "agree", "shrug"][_rng.randi() % 4]), 1.5)
	_watch_s -= step
	_glance -= step
	if still:
		return
	_notice(step, me_d)
	_settle -= step
	if _settle <= 0.0 and _move == null and _trip == "":  # sits or stands another way for a while
		_settle = _rng.randf_range(20.0, 60.0)
		var rests: Array = _d.get("rest", [null])
		var fits := range(rests.size()).filter(func(i: int) -> bool: return _held[0] == "" or _pick_prop(i) != "")
		if not fits.is_empty():
			_rest = _hands(rests[fits[_rng.randi() % fits.size()]])
		_new_feet()


# You come near: a look, from the staff a nod, then back to what they were doing. Now and then a second look.
func _notice(step: float, me_d: float) -> void:
	var c: Dictionary = CrowdClips.data().cost
	if me_d > float(c.glance_m) + 1.5:
		_seen = false
	elif me_d < float(c.glance_m) and not _seen:
		_seen = true
		if _rng.randf() < (0.95 if staff else 0.75):
			_notice_in = _rng.randf_range(0.05, 0.7)
	_glance_wait -= step
	if _glance_wait <= 0.0:
		_glance_wait = _rng.randf_range(9.0, 26.0)
		if me_d < float(c.glance_m):
			_glance = _rng.randf_range(0.7, 1.5)
	if _notice_in >= 0.0:
		_notice_in -= step
		if _notice_in < 0.0 and _watch_s <= 0.0:
			_glance = _rng.randf_range(1.0, 2.0)
			if _move == null and (staff or _rng.randf() < 0.2):
				_start(CrowdMoves.move("nod"), 1.0)


# The one beside: leans over, says something, both look.
func _neighbour() -> CrowdPerson:
	var best: CrowdPerson = null
	var best_d := 1.9
	for n in get_parent().get_children():
		var p := n as CrowdPerson
		if p and p != self and p.ready_now and p._trip == "":
			var d := p.position.distance_to(position)
			if d < best_d:
				best_d = d
				best = p
	return best


func _next_fidget() -> float:
	var e: Array = _d.get("every", [5, 12])
	return _rng.randf_range(float(e[0]), float(e[1]))


func _start(m: CrowdMoves.Move, seconds: float) -> void:
	if m == null:
		return
	_move = m
	_move_t = _rng.randf() if m.loop else 0.0
	_move_rate = _rng.randf_range(m.rate.x, m.rate.y)
	if m.name in ["deal", "push", "sweep", "spin", "button", "lever"]:
		_move_rate = 1.0
	_move_left = seconds


func _music(delta: float, beat: float) -> void:
	if beat < 0.0:
		if _style.is_empty():
			return
		_count += delta / beat_s
		return
	if _last_beat >= 0.0 and beat > _last_beat + 0.08:  # a new beat has begun
		beat_s = clampf(lerpf(beat_s, beat + maxf(delta - _last_beat, 0.0), 0.5), 0.3, 1.2)
	_last_beat = beat
	var phase := 1.0 - clampf(beat / beat_s, 0.0, 1.0)
	var c := floorf(_count) + phase
	if c < _count - 0.5:
		c += 1.0
	_count = c


# --- pose -------------------------------------------------------------------------------------------------------------

func _pose(step: float, me_d: float) -> void:
	if not _style.is_empty() and _style.has("clip"):
		var a: Dictionary = CrowdClips.data().clips[_style.clip]
		anim.loco_speed = clampf(float(a.get("beat_s", 0.5)) / beat_s, 0.6, 1.5) * (0.9 + 0.1 * energy)
	anim.update(step, false, false, 100.0, false, false)
	if anim._player and anim.loco_key != "":
		anim._player.speed_scale = anim.loco_speed
	var b := _body
	if not b.ok:
		return
	if _trip == "":
		b.seat_h = seat_h if bool(_d.get("seat", false)) else -1.0
	b.foot_h = foot_h
	b.lean = deg_to_rad(float(_d.get("lean", 0.0))) + (_bend if b.seat_h >= 0.0 else 0.0)
	if _trip != "" and _trip != "go":
		b.lean += deg_to_rad(26.0) * sin(b.sit_k * PI)  # up out of a chair: nose over toes
	b.twist = 0.0
	b.roll = 0.0
	b.nod = 0.0
	b.shake = 0.0
	b.hip_shift = Vector3.ZERO
	var rest := _rest
	if activity == "talk" and not _talking:
		rest = _quiet_rest
	if not _style.is_empty() and bool(_style.get("groove", false)):
		_groove(b)
	_hand(b.right, 0, rest[0], _move.right if _move else null)
	_hand(b.left, 1, rest[1], _move.left if _move else null)
	if not _arms.is_empty() and (_move == null or _move.right == null):
		_dance_arms(b)
	if _move:
		b.nod += CrowdMoves.curve(_move.nod, _move_t)
		b.shake += CrowdMoves.curve(_move.shake, _move_t)
		b.lean += CrowdMoves.curve(_move.lean, _move_t)
		b.twist += CrowdMoves.curve(_move.twist, _move_t)
		if b.seat_h < 0.0:
			b.hip_shift.y += CrowdMoves.curve(_move.hop, _move_t)
	_eyes(b, step)
	b.apply(step, me_d > float(CrowdClips.data().cost.fingers_m))


# A hand's goal: the move's track, else the rest, else the clip.
func _hand(h: CrowdBody.Hand, i: int, rest: CrowdMoves.Track, tr: CrowdMoves.Track) -> void:
	h.want = false
	h.speed = 7.0
	if tr:
		var k := 1
		while k < tr.t.size() - 1 and _move_t > tr.t[k]:
			k += 1
		var a := tr.anchor[k - 1]
		var z := tr.anchor[k]
		var w := smoothstep(tr.t[k - 1], tr.t[k], _move_t)
		if a == CrowdMoves.HOLD and rest == null or z == CrowdMoves.HOLD and rest == null:  # out of / back into the clip's hand
			if (z == CrowdMoves.HOLD and w > 0.25) or (a == CrowdMoves.HOLD and w < 0.0):
				return
			_aim(h, i, tr, k if a == CrowdMoves.HOLD else k - 1)
		else:
			_aim(h, i, tr if a != CrowdMoves.HOLD else rest, k - 1 if a != CrowdMoves.HOLD else 0)
			var at := h.at
			var turn := h.turn
			_aim(h, i, tr if z != CrowdMoves.HOLD else rest, k if z != CrowdMoves.HOLD else 0)
			h.at = at.lerp(h.at, w)
			h.turn = turn.slerp(h.turn, w)
		h.want = true
		h.speed = _move.speed
	elif rest:
		_aim(h, i, rest, 0)
		h.want = true


func _aim(h: CrowdBody.Hand, i: int, tr: CrowdMoves.Track, k: int) -> void:
	h.at = _anchor(tr.anchor[k], i) + _side(tr.at[k], i)
	var g: CrowdMoves.Grip = tr.grip[k]
	h.turn = g.turn[i]
	h.grip = g.fingers[i]


func _side(v: Vector3, i: int) -> Vector3:
	var s := _body.size
	return Vector3(v.x * (1.0 if i == 0 else -1.0), v.y, v.z) * s


func _anchor(a: int, i: int) -> Vector3:
	var b := _body
	var sgn := 1.0 if i == 0 else -1.0
	match a:
		CrowdMoves.TABLE:
			return Vector3(0, table_h, -table_ahead)
		CrowdMoves.LAP:
			return Vector3(0, b.seat_h + 0.17 * b.size, -0.24 * b.size) if b.seat_h >= 0.0 else Vector3(0.1 * sgn, 0.8 * b.size, 0)
		CrowdMoves.CHEST:
			return b.chest()
		CrowdMoves.MOUTH:
			return b.mouth()
		CrowdMoves.FACE:
			return b.bone_at(b._head) + Vector3(0, 0.02, 0) * b.size + Vector3(0, 0, -0.1) * b.size
		CrowdMoves.OVER:
			return b.bone_at(b._head) + Vector3(0, 0.16, 0) * b.size
		CrowdMoves.BELT:
			return b.bone_at(b._pelvis)
		CrowdMoves.POINT:
			return global_transform.affine_inverse() * point
		CrowdMoves.FROM:
			return global_transform.affine_inverse() * from
	return Vector3(0.24 * sgn, 0.85 * b.size, 0)


# Moved to the beat: down on the beat, hips over one foot then the other, ribs against them.
func _groove(b: CrowdBody) -> void:
	var c := (_count + _off) * (0.5 if _half else 1.0)
	var k := energy * _heavy * float(_d.get("small", 1.0))
	var down := pow(0.5 + 0.5 * cos(c * TAU), 1.6)
	var s := sin(c * PI)
	b.hip_shift = Vector3(s * float(_style.sway) * k, -down * float(_style.bounce) * k - 0.02, 0.0)
	b.twist = sin(c * PI + 0.6) * deg_to_rad(float(_style.twist)) * k
	b.roll = -s * deg_to_rad(float(_style.roll)) * k
	b.nod += (down - 0.35) * deg_to_rad(float(_style.nod)) * k
	b.lean += deg_to_rad(4.0) * k


func _dance_arms(b: CrowdBody) -> void:
	var c := (_count + _off) * (0.5 if _half else 1.0)
	var w := 0.5 - 0.5 * cos(c * PI)
	for i in 2:
		var h: CrowdBody.Hand = b.right if i == 0 else b.left
		var tr: CrowdMoves.Track = _arms[i]
		_aim(h, i, tr, 0)
		var at := h.at
		var turn := h.turn
		_aim(h, i, tr, 1)
		h.at = at.lerp(h.at, w) + Vector3(0, -0.03 * pow(0.5 + 0.5 * cos(c * TAU), 2.0), 0)
		h.turn = turn.slerp(h.turn, w)
		h.want = true
		h.speed = 16.0


func _eyes(b: CrowdBody, step: float) -> void:
	var on := float(_d.get("look", 0.5))
	var at := gaze
	if _glance > 0.0:
		var cam := get_viewport().get_camera_3d()
		if cam:
			at = cam.global_position - Vector3(0, 0.05, 0)
	elif _watch_s > 0.0:
		at = _watch
		on = 1.0
	if bool(_d.get("scan", false)) and _glance <= 0.0 and _watch_s <= 0.0:  # a guard's eyes go round the room
		_scan += step
		var s := sin(_scan * 0.23 + seed_v % 7) + 0.5 * sin(_scan * 0.61 + seed_v % 5)
		b.look_at = Vector3(sin(s) * 5.0, 1.4, -cos(s) * 5.0)
		b.look_on = on
		return
	if at == Vector3.INF:
		b.look_on = 0.0
		return
	b.look_at = global_transform.affine_inverse() * at
	b.look_on = on


# Somebody wants this seat: up and to `beside` (parent space), watching from there; again with back = true: sits down again.
func give_way(beside: Vector3, back := false) -> void:
	if not ready_now or _trip != "" or (back == (_aside == "")):
		return
	if not back:
		_aside = activity
		_home = position
		var h := _body.seat_h
		set_activity("watch")
		_body.seat_h = h
		anim.plant_feet = false
		_trip = "aside"
	else:
		_trip = "aside_back"
		anim.plant_feet = false
	_trip_t = 0.0
	_trip_from = position
	_beside = beside


func _step_aside(delta: float) -> void:
	_trip_t = minf(_trip_t + delta / 0.9, 1.0)
	var k := smoothstep(0.0, 1.0, _trip_t)
	var up := _trip == "aside"
	_body.seat_h = seat_h
	_body.sit_k = 1.0 - k if up else k
	position = _trip_from.lerp(_beside if up else _home, k)
	if _trip_t >= 1.0:
		_trip = ""
		if up:
			_body.seat_h = -1.0
			_body.sit_k = 1.0
			anim.position = Vector3.ZERO
			anim.plant_feet = true
		else:
			set_activity(_aside)
			_aside = ""


# --- from one place to the next ---------------------------------------------------------------------------------------

# Sits or stands at stops[stop_i] for a while, gets up, walks to the next one, settles there.
func _go_round(delta: float, me_d: float) -> void:
	match _trip:
		"":
			_stay -= delta
			if _stay <= 0.0 and _move == null and me_d > 1.2:
				_trip = "up"
				_trip_t = 0.0
				_trip_from = position
				var was_seat := _body.seat_h
				set_activity("walk")
				_body.seat_h = was_seat
				anim.plant_feet = false
				gaze = Vector3.INF
		"up":
			var here: Dictionary = stops[stop_i]
			_trip_t = minf(_trip_t + delta / 1.2, 1.0)
			var k := smoothstep(0.0, 1.0, _trip_t)
			_body.sit_k = 1.0 - k
			position = _trip_from + (here.get("out", Vector3.ZERO) as Vector3) * k
			if _trip_t >= 1.0:
				_body.seat_h = -1.0
				_body.sit_k = 1.0
				anim.position = Vector3.ZERO
				anim.plant_feet = true
				stop_i = (stop_i + 1) % stops.size()
				var to: Dictionary = stops[stop_i]
				route = PackedVector3Array([position]) + PackedVector3Array(to.get("via", [])) + PackedVector3Array([(to.pos as Vector3) + (to.get("out", Vector3.ZERO) as Vector3)])
				_leg = 1
				_way = 1
				_wait = 0.0
				_trip = "go"
		"go":
			if position.distance_to(route[-1]) < 0.14:
				var want := float(stops[stop_i].yaw)
				var off := wrapf(want - rotation.y, -PI, PI)
				rotation.y += clampf(off, -delta * 3.5, delta * 3.5)
				if absf(off) < 0.03:
					_trip = "down"
					_trip_t = 0.0
					_trip_from = position
					for k: String in ["seat_h", "foot_h", "table_h", "table_ahead", "gaze", "kind", "chat", "talk_slot", "talk_of", "talk_seed"]:
						if stops[stop_i].has(k):
							set(k, stops[stop_i][k])
					if stops[stop_i].has("gaze"):
						gaze = (get_parent() as Node3D).to_global(stops[stop_i].gaze)
			else:
				_walk(delta, me_d)
		"down":
			var to: Dictionary = stops[stop_i]
			var sits := bool((CrowdClips.data().activities[str(to.act)] as Dictionary).get("seat", false))
			_trip_t = minf(_trip_t + delta / (1.2 if sits else 0.2), 1.0)
			var k := smoothstep(0.0, 1.0, _trip_t)
			if sits:
				_body.seat_h = seat_h
				_body.sit_k = k
				anim.plant_feet = false
			position = _trip_from.lerp(to.pos, k)
			if _trip_t >= 1.0:
				_trip = ""
				_stay = _rng.randf_range(25.0, 60.0)
				set_activity(str(to.act))


# --- walking -----------------------------------------------------------------------------------------------------------

func _walk(delta: float, me_d: float) -> void:
	if route.size() < 2:
		return
	if _wait > 0.0:
		_wait -= delta
		return
	var goal := route[_leg]
	var to := goal - position
	to.y = 0.0
	var d := to.length()
	if d < 0.12 and not (_trip == "go" and _leg == route.size() - 1):
		var round := route[0].distance_to(route[-1]) < 0.2
		if round:
			_leg = (_leg + 1) % route.size()
		else:
			if _leg + _way < 0 or _leg + _way >= route.size():
				_way = -_way
			_leg += _way
		if stops.is_empty() and _rng.randf() < 0.45:
			_wait = _rng.randf_range(1.5, 6.0)
		return
	var way := to / d
	var slow := 1.0
	var cam := get_viewport().get_camera_3d()
	if cam and me_d < 2.4:  # somebody in the way: round them, or wait when it is too tight
		var rel := (get_parent() as Node3D).to_local(cam.global_position) - position
		rel.y = 0.0
		var near := rel.length()
		if near < 2.2 and near < d + 0.6 and way.dot(rel) > 0.25 * near:
			var side := 1.0 if way.cross(rel).y < 0.0 else -1.0
			way = way.rotated(Vector3.UP, side * 0.95 * (1.0 - near / 2.2) * 1.4)
			if near < 0.85:
				slow = 0.0
				_glance = maxf(_glance, 0.5)
				rotation.y += clampf(wrapf(atan2(-rel.x, -rel.z) - rotation.y, -PI, PI), -delta, delta)
				return
			slow = clampf(near - 0.5, 0.35, 1.0)
	var want := atan2(-way.x, -way.z)
	var off := wrapf(want - rotation.y, -PI, PI)
	rotation.y += clampf(off, -delta * 3.2, delta * 3.2)
	var go := _pace * slow * clampf(1.2 - absf(off), 0.15, 1.0)
	position += -basis.z.normalized() * minf(go * delta, d)
	position.y = goal.y


# --- body, clips, things in the hand -------------------------------------------------------------------------------------

func _clips() -> void:
	var keys := {}
	for k: String in _d.get("clip", []) + _d.get("quiet_clip", []):
		keys[k] = true
	if _style.has("clip"):
		keys[str(_style.clip)] = true
	if not keys.is_empty() and not await CrowdClips.give(anim, keys.keys()):
		return
	if not is_inside_tree():
		return
	_play_clip()
	if not ready_now:
		ready_now = true
		_pose(0.02, 1000.0)
		_pose(0.4, 1000.0)
		anim.visible = true


func _play_clip() -> void:
	var list: Array = _d.get("clip", [])
	if _d.has("quiet_clip") and not _talking:
		list = _d.quiet_clip
	elif activity == "talk" and not _talking:
		list = []
	var key := str(list[seed_v % list.size()]) if not list.is_empty() else ""
	if _style.has("clip"):
		key = str(_style.clip)
	var was := anim.loco_key
	anim.loco_key = "crowd_" + key if key != "" else ""
	anim.loco_speed = _rng.randf_range(0.82, 1.12)
	if anim.loco_key != was and anim.loco_key != "" and anim.clip_length(anim.loco_key) > 0.0:
		anim._play(anim.loco_key, anim.loco_speed, false)
		anim._player.seek(_rng.randf() * anim.clip_length(anim.loco_key))


# A rest of the data as one-key tracks [right, left].
static func _hands(r: Variant) -> Array:
	var out := [null, null]
	if r is Dictionary:
		for i in 2:
			var k := "right" if i == 0 else "left"
			if (r as Dictionary).has(k):
				out[i] = CrowdMoves.track([[0.0] + (r[k] as Array)])
	return out


static func _arm_tracks(id: String) -> Array:
	var d: Dictionary = CrowdClips.data().dance.arms[id]
	var out := []
	for k: String in ["right", "left"]:
		out.append(CrowdMoves.track([[0.0] + (d[k][0] as Array), [1.0] + (d[k][1] as Array)]))
	return out


# What the right hand carries fits its rest: only hands that rest in a "glass" grip hold one.
func _pick_prop(rest_i: int) -> String:
	var list: Array = _d.get("prop", [])
	if list.is_empty():
		return ""
	var r: Variant = (_d.rest as Array)[rest_i]
	if not (r is Dictionary) or not (r as Dictionary).has("right") or str((r.right as Array)[-1]) != "glass":
		return ""
	var id := str(list[_rng.randi() % list.size()])
	return id if id != "" else "tumbler"


func _carry(side: int, id: String) -> void:
	if _held[side] == id or _body == null:
		return
	_held[side] = id
	var old := _hold_r if side == 0 else _hold_l
	if old:
		old.get_parent().queue_free()
	var h: CrowdBody.Hand = _body.right if side == 0 else _body.left
	var mi: MeshInstance3D = null
	if id != "" and h.pose and h.pose.valid:
		var skel := anim.skeleton()
		var att := BoneAttachment3D.new()
		att.bone_name = skel.get_bone_name(h.pose.hand)
		skel.add_child(att)
		mi = CrowdProps.node(id)
		att.add_child(mi)
		var unit := 1.0 / maxf(skel.global_transform.basis.get_scale().y, 0.0001)  # Mixamo skeletons count in centimetres
		# in the hand frame: x toward the thumb side, y to the knuckles, z out of the palm
		var flat := id == "tray"
		var b := Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT) if flat else Basis(Vector3.BACK, Vector3.LEFT if side == 0 else Vector3.RIGHT, Vector3.UP)
		mi.transform = h.pose.frame * Transform3D(b.orthonormalized().scaled(Vector3.ONE * unit), Vector3(0, 0.02, 0.028 if flat else 0.045) * unit)
	if side == 0:
		_hold_r = mi
	else:
		_hold_l = mi
