# SeatBodies - D-216 the real players at a casino table, seen sitting: for every taken seat a CrowdPerson dressed like that player
# sits there instead of their standing body (every peer does this for itself from the synced `peers`; nothing is sent).
# Your own is there too, without its head: look down and you see your lap and your hands at the chips. Your camera moves
# to where that body's eyes are and turns to the table; hold the right mouse button to look round.
# A table says how a seat is sat on with _sitter(i); {} = people stand there (the cage). Depends on: CasinoTable, CrowdPerson, AppearanceRules.
class_name SeatBodies
extends Node3D

const EYE := Vector3(0, 0.8, -0.14)   # eyes over the seat, a little ahead (1.78 m person)
const EASE_S := 0.6

var table: Node3D
var _who: Array = []                  # peer shown at each seat
var _body: Array[CrowdPerson] = []
var _cam_t := 0.0
var _cam_on := false
var _start := Vector3.ZERO
var _yaw0 := 0.0
var _aim := Vector3.INF
var _pitch0 := 0.0


func body(i: int) -> CrowdPerson:
	return _body[i] if i >= 0 and i < _body.size() and _body[i] and _body[i].ready_now else null


func tick(delta: float, me: Node, my_seat: int) -> void:
	var peers: Array = table.peers
	while _who.size() < peers.size():
		_who.append(0)
		_body.append(null)
	for i in peers.size():
		if int(peers[i]) != int(_who[i]):
			_leave(i)
			_take(i, int(peers[i]), me)
		var p := _body[i]
		if p == null:
			continue
		var player := CasinoKit.player(get_tree(), int(_who[i]))
		if player and p.ready_now:
			player.body.visible = false
		p.tick(delta, 0.0 if i == my_seat else p.global_position.distance_to(me.global_position))
	_camera(delta, me, my_seat)


func _take(i: int, peer: int, me: Node) -> void:
	_who[i] = peer
	var s: Dictionary = table._sitter(i)
	var player := CasinoKit.player(get_tree(), peer)
	if peer == 0 or s.is_empty() or player == null:
		return
	if player != me and me.global_position.distance_to(table.global_position) > 40.0:
		_who[i] = 0  # looked at again when somebody is there to see it
		return
	var p := CrowdPerson.new()
	add_child(p)
	p.position = s.pos
	p.rotation.y = float(s.yaw)
	for k: String in ["seat_h", "foot_h", "table_h", "table_ahead"]:
		if s.has(k):
			p.set(k, s[k])
	p.gaze = table.to_global(s.get("gaze", Vector3(0, 1.0, 0)))
	var extra := {}
	if not (player.net_look as Dictionary).is_empty():
		extra = AppearanceRules.dress(player.net_look)
	p.setup(player._model_id(), str(s.get("act", "sit_play")), hash(str(peer)), extra)
	p.still = player == me  # your own hands do what you do, nothing else
	if player == me:
		p.anim.hide_head = true
	_body[i] = p


func _leave(i: int) -> void:
	var player := CasinoKit.player(get_tree(), int(_who[i]))
	if player and _body[i]:
		player.body.visible = true
	if _body[i]:
		_body[i].queue_free()
		_body[i] = null
	_who[i] = 0


func _camera(delta: float, me: Node, seat: int) -> void:
	var s: Dictionary = table._sitter(seat) if seat >= 0 else {}
	var cam: Camera3D = me.camera
	if s.is_empty():
		if _cam_on:
			_cam_on = false
			cam.position = Vector3.ZERO
		return
	var face := Transform3D(Basis(Vector3.UP, float(s.yaw)), s.pos)
	var size := _body[seat].anim.height_m() / 1.78 if seat < _body.size() and _body[seat] else 1.0
	var eye := table.global_transform * (face * (Vector3(0, float(s.get("seat_h", 0.48)), 0) + EYE * size) + (s.get("shift", Vector3.ZERO) as Vector3))
	var aim: Vector3 = s.get("aim", Vector3(0, 0.9, 0))
	if not _cam_on or aim != _aim:  # sat down, or the table wants you to look elsewhere (the wheel)
		_cam_on = true
		_aim = aim
		_cam_t = 0.0
		_start = cam.global_position
		_yaw0 = me.yaw
		_pitch0 = me.pitch
	if _cam_t < 1.0:
		_cam_t = minf(_cam_t + delta / EASE_S, 1.0)
		var k := smoothstep(0.0, 1.0, _cam_t)
		var goal: Vector3 = table.to_global(aim) - eye
		me.yaw = lerp_angle(_yaw0, atan2(-goal.x, -goal.z), k)
		me.pitch = lerpf(_pitch0, atan2(goal.y, Vector2(goal.x, goal.z).length()), k)
		me.rotation.y = me.yaw
		me.head.rotation.x = me.pitch
		eye = _start.lerp(eye, k)
	cam.global_position = eye


func _exit_tree() -> void:
	for i in _who.size():
		_leave(i)
