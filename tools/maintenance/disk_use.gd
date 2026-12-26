# DiskUse - lists what takes space in the project and its builds folder (every folder over 5 MB, four levels deep, and
# the biggest files). Reads only. Extra folders: one per line in tests/_look/disk_use_in.txt.
# Output tests/_look/disk_use.txt. Depends on: nothing.
extends Node

const MIN_MB := 5.0
var _out := PackedStringArray()
var _files: Array = []


func _ready() -> void:
	get_window().mode = Window.MODE_MINIMIZED
	var roots := PackedStringArray([ProjectSettings.globalize_path("res://")])
	roots.append_array(FileAccess.get_file_as_string("res://tests/_look/disk_use_in.txt").split("\n", false))
	for r in roots:
		r = r.strip_edges().trim_suffix("/")
		_out.append("== %s" % r)
		_out.append("total %.0f MB" % (_size(r, 0) / 1048576.0))
	_files.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	_out.append("== biggest files")
	for f: Array in _files.slice(0, 60):
		_out.append("%8.1f MB  %s" % [f[0] / 1048576.0, f[1]])
	var w := FileAccess.open("res://tests/_look/disk_use.txt", FileAccess.WRITE)
	w.store_string("\n".join(_out))
	w.close()
	get_tree().quit()


func _size(path: String, depth: int) -> int:
	var d := DirAccess.open(path)
	if d == null:
		return 0
	d.include_hidden = true
	var sum := 0
	for n in d.get_files():
		var f := FileAccess.open(path + "/" + n, FileAccess.READ)
		if f:
			sum += f.get_length()
			if f.get_length() > 20 * 1048576:
				_files.append([f.get_length(), path + "/" + n])
	for n in d.get_directories():
		if not d.is_link(n):
			sum += _size(path + "/" + n, depth + 1)
	if depth > 0 and depth <= 4 and sum > MIN_MB * 1048576.0:
		_out.append("%s%8.1f MB  %s  (%d files here)" % ["  ".repeat(depth), sum / 1048576.0, path, d.get_files().size()])
	return sum
