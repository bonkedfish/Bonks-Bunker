# SnapshotBuffer — ring of (time, position, yaw, pitch) for drawing something another PC moves, at NetClock.view_tick().
# D-221: the time is the sender's tick, not the arrival; packets that come late are dropped; when the next one is missing the last movement goes on
# for up to `ahead`. Preallocated.
class_name SnapshotBuffer
extends RefCounted

const SIZE := 16

var pitch := 0.0  # of the last sample()
var _time := PackedFloat64Array()
var _pos := PackedVector3Array()
var _yaw := PackedFloat32Array()
var _pitch := PackedFloat32Array()
var _newest := 0
var _count := 0


func _init() -> void:
	_time.resize(SIZE)
	_pos.resize(SIZE)
	_yaw.resize(SIZE)
	_pitch.resize(SIZE)


func clear() -> void:
	_count = 0


func is_empty() -> bool:
	return _count == 0


func newest_time() -> float:
	return _time[_newest] if _count > 0 else -INF


func newest_pos() -> Vector3:
	return _pos[_newest]


func push(time: float, pos: Vector3, yaw: float, view_pitch := 0.0) -> void:
	if _count > 0 and time <= _time[_newest]:
		return
	_newest = (_newest + 1) % SIZE
	_count = mini(_count + 1, SIZE)
	_time[_newest] = time
	_pos[_newest] = pos
	_yaw[_newest] = yaw
	_pitch[_newest] = view_pitch


# Returns Vector4(x, y, z, yaw) at `time`; past the newest one it goes on for up to `ahead` (same unit as time). Call only when not empty.
func sample(time: float, ahead := 0.0) -> Vector4:
	var newer := _newest
	if time > _time[_newest] and ahead > 0.0 and _count > 1:
		var before := (_newest - 1 + SIZE) % SIZE
		var gap := _time[_newest] - _time[before]
		pitch = _pitch[_newest]
		var p := _pos[_newest]
		if gap < ahead * 2.0:
			var go := (p - _pos[before]) / gap * minf(time - _time[_newest], ahead)
			p += Vector3(go.x, go.y * 0.5, go.z)
		return Vector4(p.x, p.y, p.z, _yaw[_newest])
	for i in range(1, _count):
		var older := (_newest - i + SIZE) % SIZE
		if _time[older] <= time:
			var span := _time[newer] - _time[older]
			var t := 1.0 if span <= 0.0 else clampf((time - _time[older]) / span, 0.0, 1.0)
			var p := _pos[older].lerp(_pos[newer], t)
			pitch = lerpf(_pitch[older], _pitch[newer], t)
			return Vector4(p.x, p.y, p.z, lerp_angle(_yaw[older], _yaw[newer], t))
		newer = older
	var q := _pos[newer]
	pitch = _pitch[newer]
	return Vector4(q.x, q.y, q.z, _yaw[newer])
