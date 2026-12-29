# FirstStart - D-221: is this the first start of this build with this graphics card and driver? Then the driver has no compiled shaders yet and the game
# stands still for up to minutes while it makes them: the boot and loading screens say so instead of looking hung. Remembered in user://first_start.cfg once
# the player has been in the world. compiled() / calm(): how many the engine has made so far, and whether it is done for now.
# Depends on: nothing.
class_name FirstStart
extends RefCounted

const PATH := "user://first_start.cfg"
const TEXT := "First start on this PC: your graphics card is preparing its shaders.\nThis can take a few minutes and the window may not answer meanwhile. It happens only once."

static var _needed := -1
static var _last := 0
static var _last_ms := 0


static func needed() -> bool:
	if _needed < 0:
		var c := ConfigFile.new()
		_needed = 0 if c.load(PATH) == OK and str(c.get_value("shaders", "ready_for", "")) == _key() else 1
	return _needed == 1


static func done() -> void:
	if not needed():
		return
	_needed = 0
	var c := ConfigFile.new()
	c.set_value("shaders", "ready_for", _key())
	c.save(PATH)


# Build (the program's file date), graphics card, driver kind and version.
static func _key() -> String:
	return "%d|%s|%s|%s" % [FileAccess.get_modified_time(OS.get_executable_path()), RenderingServer.get_video_adapter_name(),
		RenderingServer.get_current_rendering_driver_name(), " ".join(OS.get_video_adapter_driver_info())]


static func compiled() -> int:
	var n := 0
	for m in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
			Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += int(Performance.get_monitor(m))
	return n


# Nothing new for a second and a half (ask every frame).
static func calm() -> bool:
	var n := compiled()
	var now := Time.get_ticks_msec()
	if n != _last or _last_ms == 0:
		_last = n
		_last_ms = now
	return now - _last_ms > 1500
