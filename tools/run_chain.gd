# RunChain - D-219: runs the scenes named in tests/_look/run_chain_in.txt (one a line: res path, seconds allowed) one after another, each in its own Godot
# process with a time limit, and gathers the last lines of every log they wrote into tests/_look/run_chain.txt. Depends on: nothing.
extends Node

const DIR := "res://tests/_look/"


func _ready() -> void:
	get_window().mode = Window.MODE_MINIMIZED
	var out := ""
	for line in FileAccess.get_file_as_string(DIR + "run_chain_in.txt").split("\n", false):
		var w := line.split(" ", false)
		var limit := float(w[1]) if w.size() > 1 else 180.0
		var t0 := Time.get_unix_time_from_system()
		var pid := OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), w[0], "--"] + Array(w.slice(2)))  # "res://scene seconds --any=arg"
		while OS.is_process_running(pid) and Time.get_unix_time_from_system() - t0 < limit:
			await get_tree().create_timer(0.5).timeout
		var state := "exit %d" % OS.get_process_exit_code(pid)
		if OS.is_process_running(pid):
			OS.kill(pid)
			state = "STOPPED at the limit"
		out += "=== %s: %s, %.0f s\n" % [w[0], state, Time.get_unix_time_from_system() - t0]
		for f in DirAccess.get_files_at(DIR):
			if f.ends_with(".txt") and not f.begins_with("run_chain") and FileAccess.get_modified_time(DIR + f) >= int(t0):
				var l := FileAccess.get_file_as_string(DIR + f).split("\n", false)
				out += "  [%s] %d lines, last: %s\n" % [f, l.size(), " | ".join(l.slice(-2)).left(400)]
				for x in l:
					if x.contains("FAIL") and not x.contains(" 0 fail"):
						out += "    " + x.left(300) + "\n"
		var log := FileAccess.get_file_as_string(DIR + "godot_run.log")
		for x in log.split("\n", false):
			if x.begins_with("SCRIPT ERROR") or x.contains("crashed"):
				out += "    LOG " + x.left(250) + "\n"
		var g := FileAccess.open(DIR + "run_chain.txt", FileAccess.WRITE)
		g.store_string(out)
		g.close()
	var e := FileAccess.open(DIR + "run_chain.txt", FileAccess.WRITE)
	e.store_string(out + "ALL DONE\n")
	e.close()
	get_tree().quit()
