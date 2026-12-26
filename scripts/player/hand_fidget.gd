# HandFidget - D-213: after a while with nothing pressed, now and then one small thing people do with what they hold
# (check the side of the gun, shift the grip, roll the shoulders, tap the bat, turn the knife). Plays a "fidget_*" clip
# of weapon_anims.json in the weapon's own axes about the grip: off (m), rot (deg), left (0..1 left hand off the gun).
# Anything you do fades it out within cancel_s. Numbers: gun_feel.json fp_motion.fidget (wait_s, by class: clip and
# seconds). Presentation only. Depends on: GunPose, ClipSpline (through GunPose).
class_name HandFidget
extends RefCounted

var off := Vector3.ZERO
var rot := Vector3.ZERO
var left := 0.0

var _t: Dictionary = {}
var _list: Array = []
var _clip: GunPose.Clip
var _s := GunPose.Sample.new()
var _at := 0.0
var _secs := 1.0
var _weight := 0.0
var _wait := 12.0
var _last := -1


func setup(tuning: Dictionary, weight_class: String) -> void:
	_t = tuning.fp_motion.fidget
	_list = _t.by_class.get(weight_class, [])
	_clip = null
	_last = -1
	_rest()


func playing() -> bool:
	return _clip != null


func step(delta: float, idle: bool) -> void:
	if _clip == null:
		_wait -= delta
		if not idle:
			_wait = maxf(_wait, float(_t.wait_s[0]))
		elif _wait <= 0.0 and not _list.is_empty():
			_start()
		return
	_at += delta / _secs
	if not idle:
		_weight = move_toward(_weight, 0.0, delta / float(_t.cancel_s))
	if _at >= 1.0 or _weight <= 0.0:
		_clip = null
		_rest()
		return
	GunPose.sample_into(_clip, _at, _s)
	var w := _weight * _weight * (3.0 - 2.0 * _weight)
	off = _s.off * w
	rot = _s.rot * w
	left = _s.left * w


func _start() -> void:
	var i := randi() % _list.size()
	if i == _last:
		i = (i + 1) % _list.size()
	_last = i
	_clip = GunPose.clip(str(_list[i][0]))
	_secs = float(_list[i][1])
	_at = 0.0
	_weight = 1.0


func _rest() -> void:
	off = Vector3.ZERO
	rot = Vector3.ZERO
	left = 0.0
	_wait = randf_range(float(_t.wait_s[0]), float(_t.wait_s[1]))
