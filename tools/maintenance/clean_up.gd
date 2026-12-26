# CleanUp - frees space in the project folder. Job lines in tests/_look/clean_up_in.txt, one per line:
#   delete <res path>         a file or folder, gone for good
#   trash <res path>          the same into the Windows recycle bin
#   test_output               tests/_look: everything but its .gdignore and *.txt notes
#   stale_imports             files in .godot/imported that no .import file names any more (Godot can rebuild any of them)
#   go                        really do it; without this line it only lists (dry run)
# Paths outside the project are refused. Log: tests/_look/clean_up.txt. Depends on: nothing.
extends Node

var _go := false
var _log := PackedStringArray()
var _total := 0
var _root := ""


func _ready() -> void:
	get_window().mode = Window.MODE_MINIMIZED
	_root = ProjectSettings.globalize_path("res://")
	var jobs := FileAccess.get_file_as_string("res://tests/_look/clean_up_in.txt").split("\n", false)
	for j in jobs:
		_go = _go or j.strip_edges() == "go"
	_log.append("REALLY DELETING" if _go else "DRY RUN")
	for j in jobs:
		var line := j.strip_edges()
		var verb := line.get_slice(" ", 0)
		var arg := line.substr(verb.length()).strip_edges()
		match verb:
			"delete", "trash":
				if not arg.begins_with("res://") or arg.length() < 12 or arg.contains(".."):
					_log.append("REFUSED %s" % line)
					continue
				_remove(ProjectSettings.globalize_path(arg), verb == "trash")
			"test_output":
				_test_output()
			"stale_imports":
				_stale_imports()
	_log.append("total %.1f MB" % (_total / 1048576.0))
	_save()
	get_tree().quit()


func _remove(path: String, trash: bool) -> void:
	var is_dir := DirAccess.dir_exists_absolute(path)
	if not is_dir and not FileAccess.file_exists(path):
		_log.append("missing %s" % path)
		return
	var b := _size(path) if is_dir else _file_size(path)
	_total += b
	var err := OK
	if _go:
		err = OS.move_to_trash(path) if trash else (_wipe(path) if is_dir else DirAccess.remove_absolute(path))
	_log.append("%s %.1f MB %s %s" % ["trash" if trash else "delete", b / 1048576.0, path, error_string(err)])
	_save()


func _test_output() -> void:
	var dir := _root + "tests/_look"
	var n := 0
	var sum := 0
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".txt") or f == ".gdignore":
			continue
		sum += _file_size(dir + "/" + f)
		n += 1
		if _go:
			DirAccess.remove_absolute(dir + "/" + f)
	_total += sum
	_log.append("test output: %d files, %.1f MB" % [n, sum / 1048576.0])
	for d in DirAccess.get_directories_at(dir):
		_remove(dir + "/" + d, false)


func _stale_imports() -> void:
	var used := {}
	_collect(_root.trim_suffix("/"), used)
	var dir := _root + ".godot/imported"
	var n := 0
	var sum := 0
	var kinds := {}
	if used.size() < 1000:
		_log.append("stale imports: only %d imports found, leaving them alone" % used.size())
		return
	for f in DirAccess.get_files_at(dir):
		if used.has(_stem(f)):
			continue
		var b := _file_size(dir + "/" + f)
		n += 1
		sum += b
		kinds[f.get_extension()] = int(kinds.get(f.get_extension(), 0)) + b
		if b > 8 * 1048576:
			_log.append("  stale %.1f MB %s" % [b / 1048576.0, f])
		if _go:
			DirAccess.remove_absolute(dir + "/" + f)
	_total += sum
	_log.append("stale imports: %d files, %.1f MB (%d sources in use) %s" % [n, sum / 1048576.0, used.size(), kinds])


# "<name>-<32 hex>" of an imported file, whatever its endings.
func _stem(f: String) -> String:
	var i := f.rfind("-")
	return f.substr(0, i + 33)


func _collect(path: String, used: Dictionary) -> void:
	if path != _root.trim_suffix("/") and (FileAccess.file_exists(path + "/.gdignore") or path.ends_with("/.git") or path.ends_with("/.godot")):
		return
	for f in DirAccess.get_files_at(path):
		if f.ends_with(".import"):
			var c := ConfigFile.new()
			if c.load(path + "/" + f) == OK:
				for d: String in c.get_value("deps", "dest_files", []):
					used[_stem(d.get_file())] = true
	for d in DirAccess.get_directories_at(path):
		_collect(path + "/" + d, used)


func _wipe(path: String) -> Error:
	var d := DirAccess.open(path)
	d.include_hidden = true
	for f in d.get_files():
		DirAccess.remove_absolute(path + "/" + f)
	for s in d.get_directories():
		if d.is_link(s):
			continue
		_wipe(path + "/" + s)
	return DirAccess.remove_absolute(path)


func _size(path: String) -> int:
	var d := DirAccess.open(path)
	if d == null:
		return 0
	d.include_hidden = true
	var sum := 0
	for f in d.get_files():
		sum += _file_size(path + "/" + f)
	for s in d.get_directories():
		if not d.is_link(s):
			sum += _size(path + "/" + s)
	return sum


func _file_size(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f else 0


func _save() -> void:
	var f := FileAccess.open("res://tests/_look/clean_up.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
