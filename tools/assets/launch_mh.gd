# LaunchMh - D-210: starts MakeHuman (the Start-menu launch fails under remote control) with an optional .mhm,
# after listing the install folder. Args from tests/_look/launch_mh.txt (one .mhm path or empty). Log:
# tests/_look/launch_mh_out.txt. Depends on: nothing.
extends Node

const ROOT := "C:/Users/Fishb/AppData/Local/makehuman-community"


func _ready() -> void:
	var log := PackedStringArray()
	for sub in ["", "/makehuman", "/python"]:
		var d := DirAccess.open(ROOT + sub)
		if d == null:
			log.append("no dir " + ROOT + sub)
			continue
		log.append(sub + ": " + ", ".join(d.get_files()) + " | dirs: " + ", ".join(d.get_directories()))
	var py := ROOT + "/python/pythonw.exe"
	var script := ROOT + "/makehuman/makehuman.py"
	var mhm := FileAccess.get_file_as_string("res://tests/_look/launch_mh.txt").strip_edges()
	if FileAccess.file_exists(py) and FileAccess.file_exists(script):
		var args := PackedStringArray([script])
		if mhm != "":
			args.append(mhm)
		var pid := OS.create_process(py, args)
		log.append("launched pid %d args %s" % [pid, str(args)])
	var f := FileAccess.open("res://tests/_look/launch_mh_out.txt", FileAccess.WRITE)
	f.store_string("\n".join(log))
	f.close()
	get_tree().quit()
