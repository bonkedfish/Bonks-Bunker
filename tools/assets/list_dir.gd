# ListDir - D-210: lists the files (name, size, modified) in each absolute folder of tests/_look/list_dir.txt.
# Log: tests/_look/list_dir_out.txt. Depends on: nothing.
extends Node


func _ready() -> void:
	var log := PackedStringArray()
	for dir_path in FileAccess.get_file_as_string("res://tests/_look/list_dir.txt").split("\n", false):
		dir_path = dir_path.strip_edges()
		var d := DirAccess.open(dir_path)
		if d == null:
			log.append("missing " + dir_path)
			continue
		log.append("== " + dir_path)
		for f in d.get_files():
			var p := dir_path + "/" + f
			log.append("%s\t%d\t%d" % [f, FileAccess.get_size(p), FileAccess.get_modified_time(p)])
	var out := FileAccess.open("res://tests/_look/list_dir_out.txt", FileAccess.WRITE)
	out.store_string("\n".join(log))
	out.close()
	get_tree().quit()
