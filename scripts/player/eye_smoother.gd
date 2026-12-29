# EyeSmoother - D-221 F: the local player moves 60 times a second, the screen shows 75-240 frames (or 40-55 on a slow day). Without help some
# frames show the same place twice and others jump two steps: judder, worst on the motorcycle. This draws the player (camera, hands, own body,
# bike) between his last two steps: moved there after the frame's scripts, put back as soon as the frame is drawn, so rules, network and
# collision only ever see the real place. On a bike the heading too (on foot the mouse turns the view at once, as before).
# Costs up to one step (16 ms) of delay in the picture of walking, none in looking. Jumps longer than JUMP_M are not smoothed (teleports).
# Child "EyeSmoother" of the local Player. Presentation only. Depends on: Player (bike.mounted).
class_name EyeSmoother
extends Node

const JUMP_M := 4.0  # a step this long is a teleport (240 m/s)

var player: Node3D

var _prev := Vector3.INF
var _cur := Vector3.INF
var _prev_yaw := 0.0
var _cur_yaw := 0.0
var _shown := Vector3.INF  # where it stands for the picture; INF = at its real place
var _shift := Vector3.ZERO
var _turned := 0.0


func _ready() -> void:
	player = get_parent() as Node3D
	process_priority = 100000  # after every script that looks at or moves the player
	process_physics_priority = 100000
	RenderingServer.frame_post_draw.connect(_back)
	get_tree().physics_frame.connect(_back)  # a minimized window draws nothing


func _physics_process(_delta: float) -> void:
	_prev = _cur
	_prev_yaw = _cur_yaw
	_cur = player.global_position
	_cur_yaw = player.rotation.y
	if _prev == Vector3.INF or _prev.distance_squared_to(_cur) > JUMP_M * JUMP_M:
		_prev = _cur
		_prev_yaw = _cur_yaw


func _process(_delta: float) -> void:
	_back()
	if _prev == Vector3.INF:
		return
	var left := 1.0 - Engine.get_physics_interpolation_fraction()
	_shift = (_prev - _cur) * left
	_turned = wrapf(_prev_yaw - _cur_yaw, -PI, PI) * left if player.bike.mounted else 0.0
	if _shift.length_squared() < 1.0e-8 and absf(_turned) < 1.0e-5:
		return
	player.global_position += _shift
	_shown = player.global_position
	if _turned != 0.0:
		player.rotation.y += _turned


# Back to the real place. Somebody may have moved the player meanwhile (a respawn, the host's correction): that stays.
func _back() -> void:
	if _shown == Vector3.INF:
		return
	if is_instance_valid(player) and player.is_inside_tree():
		if player.global_position == _shown:
			player.global_position = _shown - _shift
		elif player.global_position.distance_squared_to(_shown) < JUMP_M * JUMP_M:
			player.global_position -= _shift
		if _turned != 0.0:
			player.rotation.y -= _turned
	_shown = Vector3.INF
	_turned = 0.0
