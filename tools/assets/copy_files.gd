# CopyFiles - D-210: copies files on this PC, "src|dst" per line of tests/_look/copy_files.txt (dst folders are
# made). Log: tests/_look/copy_files_out.txt. Depends on: nothing.
extends Node


func _ready() -> void:
	var log := PackedStringArray()
	for line in FileAccess.get_file_as_string("res://tests/_look/copy_files.txt").split("\n", false):
		var p := line.strip_edges().split("|")
		if p.size() != 2:
			continue
		var dst := ProjectSettings.globalize_path(p[1])
		DirAccess.make_dir_recursive_absolute(dst.get_base_dir())
		var err := DirAccess.copy_absolute(p[0], dst)
		log.append("%s -> %s : %s" % [p[0].get_file(), p[1], error_string(err)])
	var f := FileAccess.open("res://tests/_look/copy_files_out.txt", FileAccess.WRITE)
	f.store_string("\n".join(log))
	f.close()
	get_tree().quit()
