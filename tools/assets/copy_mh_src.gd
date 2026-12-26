# CopyMhSrc - D-210: copies MakeHuman install files (relative paths in tests/_look/copy_mh_src.txt; a path ending
# in / lists that folder) into tests/_look/mhsrc/ so their code can be read. Log: tests/_look/copy_mh_src_out.txt.
# Depends on: nothing.
extends Node

const ROOT := "C:/Users/Fishb/AppData/Local/makehuman-community/makehuman/"
const OUT := "res://tests/_look/mhsrc/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var log := PackedStringArray()
	for rel in FileAccess.get_file_as_string("res://tests/_look/copy_mh_src.txt").split("\n", false):
		rel = rel.strip_edges()
		if rel.ends_with("/"):
			var d := DirAccess.open(ROOT + rel)
			log.append(rel + " -> " + ("missing" if d == null else ", ".join(d.get_files()) + " | " + ", ".join(d.get_directories())))
			continue
		var b := FileAccess.get_file_as_bytes(ROOT + rel)
		var w := FileAccess.open(OUT + rel.replace("/", "__"), FileAccess.WRITE)
		w.store_buffer(b)
		w.close()
		log.append("%s %d bytes" % [rel, b.size()])
	var f := FileAccess.open("res://tests/_look/copy_mh_src_out.txt", FileAccess.WRITE)
	f.store_string("\n".join(log))
	f.close()
	get_tree().quit()
