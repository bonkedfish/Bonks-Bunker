# SessionNote - D-221 F: a small text file about the running game, so that a crash on somebody else's PC leaves something to read. Stays on
# this PC; nothing is sent. No names, codes or addresses in it.
#   user://session_notes/run_<pid>.txt: graphics card, driver, tier, memory, screen, then a line every few seconds (frame times, memory, nodes, where) and
#   every event(). Closing the game normally deletes it. A file that is left over at the next start = a crash (or a killed game): it becomes
#   user://session_notes/crash_<date>.txt with the end of that run's Godot log added; the newest KEEP stay.
# The Windows folder: %APPDATA%/Godot/app_userdata/Bonks-Game/session_notes (Settings has a button once there is a note).
# Child of the Perf autoload. Depends on: Perf, Graphics, groups "world_streamer", "local_player".
class_name SessionNote
extends Node

const DIR := "user://session_notes"
const KEEP := 5
const EVERY_S := 5.0
const LOG_LINES := 80

var _file: FileAccess
var _path := ""
var _left := 2.0
var _t0 := Time.get_ticks_msec()
var _driver_info := PackedStringArray()
var _asked := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	_collect_old()
	_path = "%s/run_%d.txt" % [DIR, OS.get_process_id()]
	_file = FileAccess.open(_path, FileAccess.WRITE)
	if _file == null:
		set_process(false)
		return
	_file.store_line("%s  Godot %s  %s" % [Time.get_datetime_string_from_system(false, true), Engine.get_version_info().string, "exported" if OS.has_feature("template") else "editor"])
	_file.store_line("card: %s (%s), driver %s, API %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(),
		RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_api_version()])
	var mem := OS.get_memory_info()
	_file.store_line("PC: %s, %d threads, %d MB memory (%d free), %s; screen %s at %.0f Hz, window %s" % [OS.get_processor_name(), OS.get_processor_count(),
		int(mem.physical) / 1048576, int(mem.available) / 1048576, OS.get_version(), DisplayServer.screen_get_size(), DisplayServer.screen_get_refresh_rate(), get_window().size])
	_file.flush()
	_asked = WorkerThreadPool.add_task(func() -> void: _driver_info = OS.get_video_adapter_driver_info())  # may take seconds on Windows
	Graphics.tier_changed.connect(func(t: String) -> void: event("tier %s" % t))


# One line now, e.g. "joining", "loaded".
func event(what: String) -> void:
	if _file:
		_file.store_line("%7.1f  * %s" % [_now(), what])
		_file.flush()


static func crash_notes() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(DIR) if DirAccess.dir_exists_absolute(DIR) else PackedStringArray():
		if f.begins_with("crash_"):
			out.append(f)
	out.sort()
	return out


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left = EVERY_S
	if _asked >= 0 and WorkerThreadPool.is_task_completed(_asked):
		WorkerThreadPool.wait_for_task_completion(_asked)
		_asked = -1
		event("graphics driver %s" % ", ".join(_driver_info))
	_file.store_line(_line())
	_file.flush()


func _line() -> String:
	var at := "menu"
	var me := get_tree().get_first_node_in_group("local_player") as Node3D
	var w := get_tree().get_first_node_in_group("world_streamer")
	if me and w and w.get("grid") != null:
		var c: Vector2i = w.grid.cell_of(me.global_position)
		at = "cell %d_%d (%d loaded)" % [c.x, c.y, (w.near_loaded as Dictionary).size()]
	var role := "alone"
	if not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer) and multiplayer.has_multiplayer_peer():
		role = "host of %d" % multiplayer.get_peers().size() if multiplayer.is_server() else "guest"
	return "%7.1f  %.1f ms (worst %.0f, GPU %.1f)  RAM %d  video %d  nodes %d  zombies %d  %s  %s" % [_now(), Perf.frame_ms, Perf.worst_ms, Graphics.guard.gpu_ms if Graphics.guard else 0.0,
		int(Perf.ram_mb), int(Perf.vram_mb), int(Perf.nodes), Perf.zombies, at, role]


func _now() -> float:
	return (Time.get_ticks_msec() - _t0) / 1000.0


# A run that was not closed. Another copy of the game may be running: its file is seconds old.
func _collect_old() -> void:
	for f in DirAccess.get_files_at(DIR):
		if not f.begins_with("run_"):
			continue
		var p := DIR + "/" + f
		if Time.get_unix_time_from_system() - FileAccess.get_modified_time(p) < EVERY_S * 3.0:
			continue
		var stamp := Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(p)).replace(":", "-").replace("T", "_")
		var note := FileAccess.open("%s/crash_%s.txt" % [DIR, stamp], FileAccess.WRITE)
		if note:
			note.store_string("The game did not close normally (UTC %s).\n" % stamp + _short(FileAccess.get_file_as_string(p)) + "\n--- end of the game's log ---\n" + _log_end(FileAccess.get_modified_time(p)))
			note.close()
		DirAccess.remove_absolute(p)
	var notes := crash_notes()
	for i in maxi(notes.size() - KEEP, 0):
		DirAccess.remove_absolute(DIR + "/" + notes[i])


# The head and the last minutes.
func _short(text: String) -> String:
	var l := text.split("\n")
	return text if l.size() < 160 else "\n".join(l.slice(0, 12)) + "\n...\n" + "\n".join(l.slice(-140))


# The Godot log that was written last before the crash (the running game's own is newer).
func _log_end(at: int) -> String:
	var best := ""
	var best_d := 120
	for f in DirAccess.get_files_at("user://logs") if DirAccess.dir_exists_absolute("user://logs") else PackedStringArray():
		var d := absi(FileAccess.get_modified_time("user://logs/" + f) - at)
		if f.ends_with(".log") and d < best_d:
			best_d = d
			best = "user://logs/" + f
	if best == "":
		return "(no log)"
	var user := OS.get_environment("USERNAME")
	var text := "\n".join(FileAccess.get_file_as_string(best).split("\n").slice(-LOG_LINES))
	return text.replace(user, "<user>") if user.length() > 2 else text


func _exit_tree() -> void:
	if _asked >= 0:
		WorkerThreadPool.wait_for_task_completion(_asked)
	if _file:
		_file.close()
		_file = null
		DirAccess.remove_absolute(_path)
