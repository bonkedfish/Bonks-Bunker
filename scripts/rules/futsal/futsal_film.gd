# FutsalFilm - D-226 the last moments of a match in a row (FutsalSnap) and the picture between any two of them: a guest looks at the others a little behind
# the host's clock (the same clock the bodies of players use, NetClock.view_tick), and everybody's goal replay is the same film played again, slower.
# Positions go along a curve through both moments' speeds, so a turn is round and a fast ball does not wobble. Nothing is allocated after the start.
# Depends on: FutsalSnap, FutsalRunner.
class_name FutsalFilm
extends RefCounted

const AHEAD := 0.1      # s it goes on by itself when nothing newer is here

var frames: Array[FutsalSnap] = []
var head := -1
var count := 0
# the picture (sample)
var ball := Vector3.ZERO
var ball_v := Vector3.ZERO
var spin := Vector3.ZERO
var owner := -1
var run: Array[FutsalRunner] = []


func _init(size: int, n := 6) -> void:
	for i in size:
		frames.append(FutsalSnap.new(n))
	for i in n:
		var r := FutsalRunner.new()
		r.slot = i
		run.append(r)


func clear() -> void:
	count = 0


# The frame to write the next moment into; call done() when it is filled.
func next() -> FutsalSnap:
	return frames[(head + 1) % frames.size()]


func done() -> void:
	head = (head + 1) % frames.size()
	count = mini(count + 1, frames.size())


func at(back: int) -> FutsalSnap:
	return frames[(head - back + frames.size() * 2) % frames.size()]


func newest() -> float:
	return float(at(0).tick) if count > 0 else 0.0


func oldest() -> float:
	return float(at(count - 1).tick) if count > 0 else 0.0


# The picture at `tick` (fractional). hz: ticks a second.
func sample(tick: float, hz := 60.0) -> void:
	if count == 0:
		return
	var a := at(0)
	var b := a
	for back in range(1, count):
		if float(at(back).tick) <= tick or back == count - 1:
			a = at(back)
			b = at(back - 1)
			if float(b.tick) >= tick or back == 1:
				break
	var span := maxf(float(b.tick - a.tick), 0.0001)
	var k := (tick - float(a.tick)) / span
	var over := 0.0
	if k > 1.0:  # nothing newer: on a little by its last speed
		over = minf((k - 1.0) * span / hz, AHEAD)
		k = 1.0
	k = maxf(k, 0.0)
	var secs := span / hz
	var cut := a.phase != b.phase and a.phase >= 3 or a == b  # everybody was put on his spot: no glide across the pitch
	if cut:
		k = 1.0
	ball = _curve3(a.ball_p, a.ball_v, b.ball_p, b.ball_v, secs, k) + b.ball_v * over
	ball.y = maxf(ball.y, 0.1)
	ball_v = a.ball_v.lerp(b.ball_v, k)
	spin = a.spin.lerp(b.spin, k)
	var near := b if k > 0.5 else a
	owner = near.owner
	for i in run.size():
		var r := run[i]
		near.give_runner(i, r)
		r.p = _curve2(a.p[i], a.v[i], b.p[i], b.v[i], secs, k) + b.v[i] * over
		r.v = a.v[i].lerp(b.v[i], k)
		r.face = lerp_angle(a.face[i], b.face[i], k)
		if near.act[i] != FutsalRunner.FREE:
			r.act_t = near.act_t[i] + (tick - float(near.tick)) / hz


static func _curve3(p0: Vector3, v0: Vector3, p1: Vector3, v1: Vector3, secs: float, k: float) -> Vector3:
	var line := p0.lerp(p1, k)
	if (p1 - p0).length() > (v0.length() + v1.length()) * secs + 0.4 or v0.dot(v1) < 0.0:
		return line  # hit or put somewhere in between: straight
	return p0.bezier_interpolate(p0 + v0 * secs / 3.0, p1 - v1 * secs / 3.0, p1, k)


static func _curve2(p0: Vector2, v0: Vector2, p1: Vector2, v1: Vector2, secs: float, k: float) -> Vector2:
	if (p1 - p0).length() > (v0.length() + v1.length()) * secs + 0.4:
		return p0.lerp(p1, k)
	return p0.bezier_interpolate(p0 + v0 * secs / 3.0, p1 - v1 * secs / 3.0, p1, k)
