# FutsalSnap - D-226 one moment of a futsal match as bytes and back: what the host sends snap_hz times a second, what a replay is recorded in. About 130
# bytes, plus 50 for the guest it goes to: his own runner to the last detail and the number of his last input the host has played (`ack`), from which his
# PC's forecast carries on (FutsalForecast). Metres as millimetres in 16 bits, speeds as half floats, angles as 16 bits.
# Depends on: FutsalState, FutsalRunner.
class_name FutsalSnap
extends RefCounted

const PHASES := ["wait", "kickoff", "play", "goal", "over"]

var tick := 0
var phase := 0
var timer := 0.0
var clock := 0.0
var golden := false
var last_team := -1
var score := Vector2i.ZERO
var owner := -1
var last_touch := -1
var winner := -1
var scorer_team := -1
var level := 0
var ball_p := Vector3.ZERO
var ball_v := Vector3.ZERO
var spin := Vector3.ZERO
var slip := 0.0
var p := PackedVector2Array()
var v := PackedVector2Array()
var face := PackedFloat32Array()
var act := PackedByteArray()
var act_t := PackedFloat32Array()
var act_s := PackedFloat32Array()
var act_way := PackedFloat32Array()
var bits := PackedByteArray()      # 1 stance 2 sprint 4 burst 8 tired 16 right foot 32 act_hit
var kinds := PackedByteArray()     # wind (low 4 bits), last kick (high 4)
var wind_t := PackedFloat32Array()
var kicks := PackedByteArray()
var touches := PackedByteArray()
var power := PackedFloat32Array()
var st := PackedFloat32Array()
var ex := PackedFloat32Array()
var own := false
var ack := 0
var mine := FutsalRunner.new()     # the guest's own runner, whole (when own)

static var _buf := StreamPeerBuffer.new()


func _init(n := 6) -> void:
	for a: Variant in [p, v, face, act, act_t, act_s, act_way, bits, kinds, wind_t, kicks, touches, power, st, ex]:
		a.resize(n)


func take(s: FutsalState, at_tick: int) -> void:
	tick = at_tick
	phase = PHASES.find(s.phase)
	timer = s.timer
	clock = s.clock
	golden = s.golden
	last_team = s.last_team
	score = Vector2i(int(s.score[0]), int(s.score[1]))
	owner = s.owner
	last_touch = s.last_touch
	winner = s.winner
	scorer_team = s.scorer_team
	level = s.level
	ball_p = s.ball.p
	ball_v = s.ball.v
	spin = s.ball.spin
	slip = s.ball.slip
	for i in s.run.size():
		take_runner(i, s.run[i])
	own = false


func take_runner(i: int, r: FutsalRunner) -> void:
	p[i] = r.p
	v[i] = r.v
	face[i] = r.face
	act[i] = r.act
	act_t[i] = r.act_t
	act_s[i] = r.act_s
	act_way[i] = atan2(r.act_dir.x, r.act_dir.y)
	bits[i] = (1 if r.stance else 0) | (2 if r.sprint else 0) | (4 if r.burst else 0) | (8 if r.tired else 0) | (16 if r.foot > 0 else 0) | (32 if r.act_hit else 0)
	kinds[i] = FutsalRunner.KINDS.find(r.wind) | (FutsalRunner.KINDS.find(r.kick_kind) << 4)
	wind_t[i] = r.wind_t
	kicks[i] = r.kicks & 255
	touches[i] = r.touches & 255
	power[i] = r.kick_power
	st[i] = r.st
	ex[i] = r.ex


# What the picture needs of runner i.
func give_runner(i: int, r: FutsalRunner) -> void:
	r.p = p[i]
	r.v = v[i]
	r.face = face[i]
	r.act = act[i]
	r.act_t = act_t[i]
	r.act_s = act_s[i]
	r.act_dir = Vector2(sin(act_way[i]), cos(act_way[i]))
	var b := bits[i]
	r.stance = (b & 1) != 0
	r.sprint = (b & 2) != 0
	r.burst = (b & 4) != 0
	r.tired = (b & 8) != 0
	r.foot = 1 if (b & 16) != 0 else -1
	r.act_hit = (b & 32) != 0
	r.wind = FutsalRunner.KINDS[kinds[i] & 15]
	r.kick_kind = FutsalRunner.KINDS[kinds[i] >> 4]
	r.wind_t = wind_t[i]
	r.kicks = kicks[i]
	r.touches = touches[i]
	r.kick_power = power[i]
	r.st = st[i]
	r.ex = ex[i]
	r.has = owner == i


# The match's own numbers (a guest's state follows the host's).
func give_state(s: FutsalState) -> void:
	s.phase = PHASES[phase]
	s.timer = timer
	s.clock = clock
	s.golden = golden
	s.last_team = last_team
	s.score = [score.x, score.y]
	s.winner = winner
	s.scorer_team = scorer_team
	s.level = level


func to_bytes(r: FutsalRunner = null, seq := 0) -> PackedByteArray:
	var b := _buf
	b.clear()
	b.put_u32(tick)
	b.put_u8(phase | (8 if golden else 0) | (level << 4))
	b.put_half(timer)
	b.put_half(clock)
	b.put_8(last_team)
	b.put_u8(score.x)
	b.put_u8(score.y)
	b.put_8(owner)
	b.put_8(last_touch)
	b.put_8(winner)
	b.put_8(scorer_team)
	for x: float in [ball_p.x, ball_p.y, ball_p.z]:
		_mm(b, x)
	for x: float in [ball_v.x, ball_v.y, ball_v.z, spin.x, spin.y, spin.z]:
		b.put_half(x)
	b.put_u8(int(clampf(slip * 60.0, 0.0, 255.0)))
	for i in p.size():
		_mm(b, p[i].x)
		_mm(b, p[i].y)
		b.put_half(v[i].x)
		b.put_half(v[i].y)
		_ang(b, face[i])
		b.put_u8(act[i])
		if act[i] != FutsalRunner.FREE:
			b.put_half(act_t[i])
			b.put_half(act_s[i])
			_ang(b, act_way[i])
		b.put_u8(bits[i])
		b.put_u8(kinds[i])
		if (kinds[i] & 15) != 0:
			b.put_half(wind_t[i])
		b.put_u8(kicks[i])
		b.put_u8(touches[i])
		b.put_u8(int(clampf(power[i], 0.0, 1.0) * 255.0))
		b.put_u8(int(clampf(st[i], 0.0, 1.0) * 255.0))
		b.put_u8(int(clampf(ex[i], 0.0, 1.0) * 255.0))
	b.put_u8(1 if r != null else 0)
	if r != null:
		b.put_u32(seq)
		for x: float in [r.p.x, r.p.y]:
			_mm(b, x)
		for x: float in [r.v.x, r.v.y, r.st, r.st_wait, r.ex, r.act_t, r.act_s, r.cd, r.move_cd, r.evade, r.slow_t, r.after_t, r.wind_t, r.want_left, r.want_in,
				r.want_power, r.want_bend, r.push_t, r.touch_t, r.press_t, r.tap_t, r._swing]:
			b.put_half(minf(x, 60.0))
		_ang(b, r.face)
		_ang(b, atan2(r.act_dir.x, r.act_dir.y))
		_ang(b, atan2(r.look.x, r.look.y))
		b.put_u8(r.act)
		b.put_u8((1 if r.stance else 0) | (2 if r.sprint else 0) | (4 if r.burst else 0) | (8 if r.tired else 0) | (16 if r.foot > 0 else 0) | (32 if r.act_hit else 0) | (64 if r.has else 0))
		b.put_u8(FutsalRunner.KINDS.find(r.wind) | (FutsalRunner.KINDS.find(r.want) << 4))
		b.put_u8(r._was)
		b.put_u8(r._press)
		b.put_u16(r.kicks & 65535)
	return b.data_array


# false: not a snapshot (cut short).
func read(data: PackedByteArray) -> bool:
	if data.size() < 60:
		return false
	var b := _buf
	b.data_array = data
	b.seek(0)
	tick = b.get_u32()
	var h := b.get_u8()
	phase = mini(h & 7, PHASES.size() - 1)
	golden = (h & 8) != 0
	level = h >> 4
	timer = b.get_half()
	clock = b.get_half()
	last_team = b.get_8()
	score.x = b.get_u8()
	score.y = b.get_u8()
	owner = b.get_8()
	last_touch = b.get_8()
	winner = b.get_8()
	scorer_team = b.get_8()
	ball_p = Vector3(_get_mm(b), _get_mm(b), _get_mm(b))
	ball_v = Vector3(b.get_half(), b.get_half(), b.get_half())
	spin = Vector3(b.get_half(), b.get_half(), b.get_half())
	slip = b.get_u8() / 60.0
	for i in p.size():
		p[i] = Vector2(_get_mm(b), _get_mm(b))
		v[i] = Vector2(b.get_half(), b.get_half())
		face[i] = _get_ang(b)
		act[i] = b.get_u8()
		act_t[i] = 0.0
		act_s[i] = 0.0
		if act[i] != FutsalRunner.FREE:
			act_t[i] = b.get_half()
			act_s[i] = b.get_half()
			act_way[i] = _get_ang(b)
		bits[i] = b.get_u8()
		kinds[i] = b.get_u8()
		wind_t[i] = b.get_half() if (kinds[i] & 15) != 0 else 0.0
		kicks[i] = b.get_u8()
		touches[i] = b.get_u8()
		power[i] = b.get_u8() / 255.0
		st[i] = b.get_u8() / 255.0
		ex[i] = b.get_u8() / 255.0
	own = b.get_u8() == 1
	if own:
		var r := mine
		ack = b.get_u32()
		r.p = Vector2(_get_mm(b), _get_mm(b))
		r.v = Vector2(b.get_half(), b.get_half())
		for k: String in ["st", "st_wait", "ex", "act_t", "act_s", "cd", "move_cd", "evade", "slow_t", "after_t", "wind_t", "want_left", "want_in", "want_power",
				"want_bend", "push_t", "touch_t", "press_t", "tap_t", "_swing"]:
			r.set(k, b.get_half())
		r.face = _get_ang(b)
		var w := _get_ang(b)
		r.act_dir = Vector2(sin(w), cos(w))
		var l := _get_ang(b)
		r.look = Vector2(sin(l), cos(l))
		r.act = b.get_u8()
		var f := b.get_u8()
		r.stance = (f & 1) != 0
		r.sprint = (f & 2) != 0
		r.burst = (f & 4) != 0
		r.tired = (f & 8) != 0
		r.foot = 1 if (f & 16) != 0 else -1
		r.act_hit = (f & 32) != 0
		r.has = (f & 64) != 0
		var k2 := b.get_u8()
		r.wind = FutsalRunner.KINDS[k2 & 15]
		r.want = FutsalRunner.KINDS[k2 >> 4]
		r._was = b.get_u8()
		r._press = b.get_u8()
		r.kicks = b.get_u16()
	return b.get_position() <= data.size()


static func _mm(b: StreamPeerBuffer, x: float) -> void:
	b.put_16(int(clampf(roundf(x * 1000.0), -32767.0, 32767.0)))


static func _get_mm(b: StreamPeerBuffer) -> float:
	return b.get_16() / 1000.0


static func _ang(b: StreamPeerBuffer, a: float) -> void:
	b.put_16(int(roundf(wrapf(a, -PI, PI) / PI * 32767.0)))


static func _get_ang(b: StreamPeerBuffer) -> float:
	return b.get_16() / 32767.0 * PI
