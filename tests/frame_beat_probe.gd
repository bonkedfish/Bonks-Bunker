# FrameBeatProbe - an almost empty window for 24 s: logs frames over 20 ms, first with vsync, then without. Tells display
# or window-manager stutter (shows up here too) from stutter the game makes. Result: tests/_look/frame_beat.txt.
# Depends on: nothing.
extends Node3D

var _log := PackedStringArray()
var _t := 0.0
var _slow := 0
var _frames := 0
var _phase := 0


func _ready() -> void:
	add_child(Camera3D.new())
	_log.append("screen %d, refresh %.2f Hz, vsync mode %d" % [DisplayServer.window_get_current_screen(),
		DisplayServer.screen_get_refresh_rate(), DisplayServer.window_get_vsync_mode()])
	for i in DisplayServer.get_screen_count():
		_log.append("  screen %d: %.2f Hz" % [i, DisplayServer.screen_get_refresh_rate(i)])


func _process(delta: float) -> void:
	_t += delta
	_frames += 1
	if delta > 0.020 and _t > 1.0:
		_slow += 1
		_log.append("%.2f s: %.1f ms" % [_t, delta * 1000.0])
	if _t < 12.0:
		return
	_log.append("phase %d: %d frames in 12 s, %d slow" % [_phase, _frames, _slow])
	_t = 0.0
	_slow = 0
	_frames = 0
	_phase += 1
	if _phase == 1:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	else:
		var f := FileAccess.open("res://tests/_look/frame_beat.txt", FileAccess.WRITE)
		f.store_string("\n".join(_log))
		f.close()
		get_tree().quit()
