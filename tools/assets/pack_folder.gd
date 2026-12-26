# PackFolder - D-219: zips the folder named in tests/_look/pack_in.txt (res:// path) to tests/_look/pack_out.zip, to carry sources off this PC.
# Files over 40 MB are left out. Log: tests/_look/pack_out.txt. Depends on: nothing.
extends Node

var _zip := ZIPPacker.new()
var _root := ""
var _n := 0


func _ready() -> void:
	_root = FileAccess.get_file_as_string("res://tests/_look/pack_in.txt").strip_edges()
	_zip.open("res://tests/_look/pack_out.zip")
	_add(_root)
	_zip.close()
	var f := FileAccess.open("res://tests/_look/pack_out.txt", FileAccess.WRITE)
	f.store_string("DONE %d files\n" % _n)
	f.close()
	get_tree().quit()


func _add(dir: String) -> void:
	for d in DirAccess.get_directories_at(dir):
		_add(dir + "/" + d)
	for n in DirAccess.get_files_at(dir):
		var b := FileAccess.get_file_as_bytes(dir + "/" + n)
		if b.size() > 40 * 1048576:
			continue
		_zip.start_file((dir + "/" + n).trim_prefix(_root + "/"))
		_zip.write_file(b)
		_zip.close_file()
		_n += 1
