# OldBuilds - moves old playable copies out of the builds folder (where export_local puts them) into the Windows recycle
# bin. Names (files or folders directly in DIR, one per line) in tests/_look/old_builds_in.txt; add "go" to really do it.
# Refuses anything that is not a plain name in DIR. Log: tests/_look/old_builds.txt. Depends on: nothing.
extends Node

const DIR := "C:/Users/Fishb/BonksAlpha"


func _ready() -> void:
	get_window().mode = Window.MODE_MINIMIZED
	var lines := FileAccess.get_file_as_string("res://tests/_look/old_builds_in.txt").split("\n", false)
	var go := false
	for l in lines:
		go = go or l.strip_edges() == "go"
	var log := PackedStringArray(["MOVING TO THE RECYCLE BIN" if go else "DRY RUN"])
	for l in lines:
		var n := l.strip_edges()
		if n == "go" or n == "":
			continue
		if n.contains("/") and not n.get_slice("/", 0).begins_with("dev-") or n.contains("\\") or n.contains(".."):
			log.append("REFUSED %s" % n)
			continue
		var path := DIR + "/" + n
		if not (FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path)):
			log.append("not there: %s" % n)
			continue
		var ok := OS.move_to_trash(path) if go else OK
		log.append("%s  %s  still there: %s" % [n, "ok" if ok == OK else error_string(ok),
			FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path)])
	var f := FileAccess.open("res://tests/_look/old_builds.txt", FileAccess.WRITE)
	f.store_string("\n".join(log))
	f.close()
	get_tree().quit()
