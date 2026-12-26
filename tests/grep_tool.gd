# GrepTool — dev helper: searches res:// text files (.gd / .tscn / .tres / .json / .gdshader) for the patterns in
# tests/_look/grep_in.txt (one regex per line) and writes matching lines to tests/_look/grep_out.txt.
extends Node


func _ready() -> void:
	var pats: Array[RegEx] = []
	for l in FileAccess.get_file_as_string("res://tests/_look/grep_in.txt").split("\n"):
		if l.strip_edges() != "":
			pats.append(RegEx.create_from_string(l.strip_edges()))
	var out := PackedStringArray()
	_walk("res://", pats, out)
	var f := FileAccess.open("res://tests/_look/grep_out.txt", FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	get_tree().quit()


func _walk(dir: String, pats: Array[RegEx], out: PackedStringArray) -> void:
	for d in DirAccess.get_directories_at(dir):
		if d.begins_with(".") or d == "assets" or d == "world" or d.begins_with("_"):
			continue
		_walk(dir.path_join(d), pats, out)
	for fn in DirAccess.get_files_at(dir):
		if not (fn.ends_with(".gd") or fn.ends_with(".tscn") or fn.ends_with(".tres") or fn.ends_with(".json") or fn.ends_with(".gdshader")):
			continue
		var p := dir.path_join(fn)
		var i := 0
		for line in FileAccess.get_file_as_string(p).split("\n"):
			i += 1
			for r in pats:
				if r.search(line):
					out.append("%s:%d: %s" % [p, i, line.strip_edges().left(200)])
					break
