# Unzip - D-211: unpacks tests/_look/unzip.zip and unzip_b.zip (if there) into the project (paths inside the zips are
# project-relative). Log: tests/_look/unzip_out.txt. Depends on: nothing.
extends Node


func _ready() -> void:
	var log := ""
	for zip_name in ["unzip.zip", "unzip_b.zip"]:
		var z := ZIPReader.new()
		var err := z.open(ProjectSettings.globalize_path("res://tests/_look/" + zip_name))
		var n := 0
		if err == OK:
			for p in z.get_files():
				if p.ends_with("/") or p.contains(".."):
					continue
				var out := ProjectSettings.globalize_path("res://" + p)
				DirAccess.make_dir_recursive_absolute(out.get_base_dir())
				var w := FileAccess.open(out, FileAccess.WRITE)
				w.store_buffer(z.read_file(p))
				w.close()
				n += 1
			z.close()
		log += "%s %s, %d files\n" % [zip_name, error_string(err), n]
	var f := FileAccess.open("res://tests/_look/unzip_out.txt", FileAccess.WRITE)
	f.store_string(log)
	f.close()
	get_tree().quit()
