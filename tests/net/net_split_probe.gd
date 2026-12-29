# NetSplitProbe - D-221 N: starts the co-op measurement (net_split_run.tscn: one host copy, which starts the guests) and watches it. It needs nothing of the
# game itself, so it always says something: every step and every script error of both copies ends up in tests/_look/net_split_probe.txt, and after LIMIT_S
# whatever still runs is stopped. No arguments needed; --players= --zombies= --seconds= --yard --clean are passed on.
# Depends on: nothing. Logs of the copies: tests/_look/net_split_log_host.txt, net_split_log_guest<n>.txt.
extends Node

const DIR := "res://tests/_look/"
const LIMIT_S := 780.0

var _pid := -1
var _t0 := 0
var _shown := ""


func _ready() -> void:
	_t0 = Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(DIR)
	for f in DirAccess.get_files_at(DIR):
		if f.begins_with("net_split_run") or f.begins_with("net_split_log"):
			DirAccess.remove_absolute(DIR + f)
	var args := ["--path", ProjectSettings.globalize_path("res://"), "--log-file", ProjectSettings.globalize_path(DIR + "net_split_log_host.txt"),
		"res://tests/net/net_split_run.tscn", "--", "--role=host"]
	args.append_array(Array(OS.get_cmdline_user_args()))
	if DisplayServer.get_name() == "headless":
		args.push_front("--headless")
	_pid = OS.create_process(OS.get_executable_path(), args)
	_write("host copy started, process %d" % _pid)
	while _pid > 0 and OS.is_process_running(_pid):
		await get_tree().create_timer(1.0).timeout
		if (Time.get_ticks_msec() - _t0) / 1000.0 > LIMIT_S:
			_write("STOPPED after %.0f s" % LIMIT_S)
			for f in DirAccess.get_files_at(DIR):
				if f.begins_with("net_split_run_pid"):
					OS.kill(FileAccess.get_file_as_string(DIR + f).to_int())
			OS.kill(_pid)
			break
		_write("")
	await get_tree().create_timer(2.0).timeout
	_write("done")
	get_tree().quit()


# The whole picture so far: the host's lines, each guest's, and the errors in their logs.
func _write(note: String) -> void:
	if note != "":
		_shown += "launcher %5.1f s: %s\n" % [(Time.get_ticks_msec() - _t0) / 1000.0, note]
	var out := _shown
	for f in DirAccess.get_files_at(DIR):
		if f.begins_with("net_split_run") and not f.begins_with("net_split_run_pid"):
			out += "\n--- %s\n%s" % [f, FileAccess.get_file_as_string(DIR + f)]
	for f in DirAccess.get_files_at(DIR):
		if f.begins_with("net_split_log"):
			var seen := {}
			for l in FileAccess.get_file_as_string(DIR + f).split("\n"):
				if ("ERROR" in l or l.begins_with("WARNING: Net") or l.begins_with("WARNING: Enemy")) and not "at exit" in l:
					seen[l.left(220)] = int(seen.get(l.left(220), 0)) + 1
			out += "\n--- errors in %s: %d kinds\n" % [f, seen.size()]
			var keys := seen.keys()
			keys.sort_custom(func(a: String, b: String) -> bool: return a.begins_with("SCRIPT") and not b.begins_with("SCRIPT"))
			for l: String in keys.slice(0, 25):
				out += "%5d x %s\n" % [seen[l], l]
	var w := FileAccess.open(DIR + "net_split_probe.txt", FileAccess.WRITE)
	if w:
		w.store_string(out)
