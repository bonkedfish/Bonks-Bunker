# BarMusic - D-227 what comes out of a bar's door at night: a piano somebody plays badly, heard down the street. Placed by a place plan's "nodes" (tools/places/bricks/street.py).
# Every peer for itself, by its own clock; silent (and not even loaded) by day and when nobody listens within `reach`. Depends on: DayNight (group "daynight"), assets/audio/casino_piano, bus "SFX".
class_name BarMusic
extends Node3D

const DIR := "res://assets/audio/casino_piano/"

@export var reach := 46.0
@export var volume := -9.0

var _player: AudioStreamPlayer3D
var _look := 0.0


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.7
	var sky := get_tree().get_first_node_in_group("daynight")
	var cam := get_viewport().get_camera_3d()
	var on: bool = sky != null and cam != null and sky.is_night() and cam.global_position.distance_to(global_position) < reach
	if on and _player == null:
		_player = AudioStreamPlayer3D.new()
		var files := Array(ResourceLoader.list_directory(DIR)).filter(func(f: String) -> bool: return f.ends_with(".wav") or f.ends_with(".ogg") or f.ends_with(".mp3"))
		if files.is_empty():
			set_process(false)
			return
		_player.stream = load(DIR + str(files[0]))
		_player.bus = &"SFX"
		_player.volume_db = volume
		_player.max_distance = reach
		_player.unit_size = 6.0
		_player.attenuation_filter_cutoff_hz = 1600.0  # through a wall
		add_child(_player)
	if _player and on != _player.playing:
		_player.play() if on else _player.stop()
