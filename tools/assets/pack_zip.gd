# PackZip - D-212: zips project files for work away from this PC. Jobs in tests/_look/pack_zip.txt, one per line:
# "<out name>;<folder or file, ...>;<regex to leave out>". Output tests/_look/<out name>.zip, log pack_zip_out.txt.
# Depends on: nothing (ZIPPacker).
extends Node

var _n := 0
var _bytes := 0


func _ready() -> void:
	var report := PackedStringArray()
	for line in FileAccess.get_file_as_string("res://tests/_look/pack_zip.txt").split("\n", false):
		var p := line.strip_edges().split(";")
		var z := ZIPPacker.new()
		z.open(ProjectSettings.globalize_path("res://tests/_look/%s.zip" % p[0]))
		z.compression_level = 1
		_n = 0
		_bytes = 0
		var skip := RegEx.create_from_string(p[2]) if p.size() > 2 and p[2] != "" else null
		for src in p[1].split(","):
			_add(z, src.strip_edges(), skip)
		z.close()
		report.append("%s: %d files, %.1f MB" % [p[0], _n, _bytes / 1048576.0])
	var f := FileAccess.open("res://tests/_look/pack_zip_out.txt", FileAccess.WRITE)
	f.store_string("\n".join(report))
	f.close()
	get_tree().quit()


func _add(z: ZIPPacker, rel: String, skip: RegEx) -> void:
	if skip and skip.search(rel):
		return
	var full := ProjectSettings.globalize_path("res://" + rel)
	if DirAccess.dir_exists_absolute(full):
		for d in DirAccess.get_directories_at(full):
			_add(z, rel + "/" + d, skip)
		for fn in DirAccess.get_files_at(full):
			_add(z, rel + "/" + fn, skip)
		return
	if not FileAccess.file_exists(full):
		return
	var b := FileAccess.get_file_as_bytes(full)
	z.start_file(rel)
	z.write_file(b)
	z.close_file()
	_n += 1
	_bytes += b.size()
