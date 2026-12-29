# FutsalReplay - D-207 / D-226 the goal once more: every PC near the court keeps the last seconds of what it showed (FutsalFilm, record_hz) and plays them again,
# a little slower, from a low camera behind the goal that follows the ball. The bodies are the same six (FutsalFigure), a person's too.
# Numbers: data/sports/futsal.json replay. Presentation only. Depends on: FutsalFilm, FutsalMatch (parent), HUD.
class_name FutsalReplay
extends Node3D

var shown := 0           # replays played so far (tests)
var film: FutsalFilm

var _m: FutsalMatch
var _t: Dictionary
var _acc := 0.0
var _now := 0.0          # s of film recorded
var _wait := -1.0
var _at := -1.0          # s of film being shown, -1 none
var _end := 0.0
var _goal := 1.0
var _cam: Camera3D
var _label: Label


func setup(m: FutsalMatch) -> void:
	_m = m
	_t = m.t.replay
	film = FutsalFilm.new(int((float(_t.before_s) + float(_t.delay_s) + 1.0) * float(_t.record_hz)), m.s.run.size())


func running() -> bool:
	return _at >= 0.0


# Called every frame with what is shown; while the replay runs, nothing is recorded.
func film_live(delta: float) -> void:
	if running():
		return
	_now += delta
	_acc += delta
	if _wait >= 0.0:
		_wait -= delta
		if _wait < 0.0:
			_start()
			return
	if _acc < 1.0 / float(_t.record_hz):
		return
	_acc = 0.0
	var f := film.next()
	f.tick = int(_now * 600.0)
	f.phase = 2
	f.ball_p = _m.shown_ball
	f.ball_v = _m.shown_v
	f.spin = _m.pitch.spin
	f.owner = _m.shown_owner
	for i in _m.shown.size():
		f.take_runner(i, _m.shown[i])
	film.done()


func queue(team: int) -> void:
	var me := _m.local_player()
	if me == null or me.global_position.distance_to(global_position) > float(_t.view_m):
		return
	_goal = FutsalRules.attack(team)
	_wait = float(_t.delay_s)


func _start() -> void:
	var goal_at := _now - float(_t.delay_s)
	_at = maxf(goal_at - float(_t.before_s), film.oldest() / 600.0)
	_end = goal_at + minf(float(_t.after_s), float(_t.delay_s) - 0.05)
	if film.count < 6 or _end - _at < 0.4:
		_at = -1.0
		return
	shown += 1
	if _cam == null:
		_cam = Camera3D.new()
		_cam.fov = 52.0
		add_child(_cam)
	film.sample(_end * 600.0, 600.0)
	var side := -1.0 if film.ball.x > 0.0 else 1.0
	_cam.position = Vector3(side * (float(_m.t.court.goal_w) * 0.5 + 2.6), float(_t.cam_h), _goal * (float(_m.t.court.length) * 0.5 - 0.9))
	film.sample(_at * 600.0, 600.0)
	_aim(1.0)
	_cam.make_current()
	for f in _m.figures:
		f.new_film()
	_show_label(true)


func play(delta: float) -> void:
	_at += delta * float(_t.speed)
	film.sample(_at * 600.0, 600.0)
	for i in _m.shown.size():
		_m.shown[i].copy_look(film.run[i])
	_m.shown_ball = film.ball
	_m.shown_v = film.ball_v
	_m.pitch.spin = film.spin * float(_t.speed)
	_m.shown_owner = film.owner
	_aim(1.0 - exp(-7.0 * delta))
	if _at >= _end:
		_stop()


func _aim(k: float) -> void:
	var to := _cam.global_transform.looking_at(_m.to_global(film.ball + Vector3(0, 0.3, 0)), Vector3.UP).basis.get_rotation_quaternion()
	_cam.global_basis = Basis(_cam.global_basis.get_rotation_quaternion().slerp(to, k))


func _stop() -> void:
	_at = -1.0
	film.clear()
	for f in _m.figures:
		f.new_film()
	_show_label(false)
	if _m.cam:
		_m.cam.make_current()
	else:
		var me := _m.local_player()
		if me:
			(me.camera as Camera3D).make_current()


func _show_label(on: bool) -> void:
	if _label:
		_label.queue_free()
		_label = null
	var big := get_tree().get_first_node_in_group("hud")
	if not on or big == null:
		return
	_label = Label.new()
	_label.text = "REPLAY"
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.25))
	_label.add_theme_constant_override("outline_size", 6)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_label.position = Vector2(24, 176)  # under the minimap
	big.add_child(_label)
